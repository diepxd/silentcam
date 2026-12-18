import AVFoundation
import Photos
import SwiftUI
import UIKit

struct CameraView: View {

    @StateObject private var camera = CameraController()
    @Environment(\.scenePhase) private var scenePhase

    @State private var mode: CameraMode = .photo
    @State private var baseZoom: CGFloat = 1.0
    @State private var currentZoom: CGFloat = 1.0
    @State private var focusPoint: CGPoint?
    @State private var showPermissionAlert = false

    enum CameraMode { case photo, video }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()

                if camera.cameraReady {
                    CameraPreview(session: camera.session)
                        .ignoresSafeArea()
                        .gesture(tapGesture(in: geo.size))
                        .simultaneousGesture(zoomGesture)
                }

                if let point = focusPoint {
                    Circle()
                        .stroke(Color.yellow, lineWidth: 1.5)
                        .frame(width: 64, height: 64)
                        .position(point)
                        .allowsHitTesting(false)
                }

                VStack {
                    topBar
                    Spacer()
                    bottomBar
                }
            }
        }
        .onAppear(perform: requestPermissions)
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active:
                camera.startSession()
            case .background, .inactive:
                camera.stopSession()
            @unknown default:
                break
            }
        }
        .alert("카메라 권한이 필요합니다", isPresented: $showPermissionAlert) {
            Button("설정 열기") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("무음 촬영을 위해 설정에서 카메라 권한을 허용해 주세요.")
        }
        .alert("안내", isPresented: errorAlertBinding) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(camera.errorMessage ?? "")
        }
    }

    // MARK: - Bars

    private var topBar: some View {
        HStack {
            Button(action: camera.cycleFlashMode) {
                Image(systemName: flashIcon)
                    .font(.title2)
                    .frame(width: 44, height: 44)
            }
            Spacer()
            Button(action: camera.switchCamera) {
                Image(systemName: "arrow.triangle.2.circlepath.camera")
                    .font(.title2)
                    .frame(width: 44, height: 44)
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, 20)
    }

    private var bottomBar: some View {
        VStack(spacing: 20) {
            if camera.isRecording {
                HStack(spacing: 8) {
                    Circle().fill(Color.red).frame(width: 10, height: 10)
                    Text(timeString(camera.recordDuration))
                        .monospacedDigit()
                        .foregroundColor(.white)
                }
            }

            HStack {
                Button(action: toggleMode) {
                    Image(systemName: mode == .photo ? "video.fill" : "camera.fill")
                        .font(.title3)
                        .frame(width: 44, height: 44)
                }
                .foregroundColor(.white)
                .disabled(camera.isRecording)

                Spacer()

                Button(action: shutterAction) {
                    ZStack {
                        Circle()
                            .stroke(Color.white, lineWidth: 4)
                            .frame(width: 74, height: 74)
                        if camera.isRecording {
                            RoundedRectangle(cornerRadius: 7)
                                .fill(Color.red)
                                .frame(width: 32, height: 32)
                        } else {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 60, height: 60)
                        }
                    }
                }

                Spacer()

                Color.clear
                    .frame(width: 44, height: 44)
            }
            .padding(.horizontal, 32)
        }
        .padding(.bottom, 16)
    }

    // MARK: - Gestures

    private func tapGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onEnded { value in
                let location = value.location
                camera.focus(at: CGPoint(x: location.x / size.width, y: location.y / size.height))
                withAnimation(.easeOut(duration: 0.15)) { focusPoint = location }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    withAnimation(.easeIn(duration: 0.2)) { focusPoint = nil }
                }
            }
    }

    private var zoomGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                currentZoom = min(max(baseZoom * value, 1.0), 8.0)
                camera.setZoom(currentZoom)
            }
            .onEnded { _ in
                baseZoom = currentZoom
            }
    }

    // MARK: - Helpers

    private func toggleMode() {
        mode = (mode == .photo) ? .video : .photo
    }

    private func shutterAction() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if mode == .photo {
            camera.capturePhoto()
        } else {
            camera.toggleRecording()
        }
    }

    private var flashIcon: String {
        switch camera.flashMode {
        case .off: return "bolt.slash"
        case .on: return "bolt.fill"
        case .auto: return "bolt.badge.a.fill"
        @unknown default: return "bolt.slash"
        }
    }

    private func timeString(_ interval: TimeInterval) -> String {
        let seconds = Int(interval)
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { camera.errorMessage != nil },
            set: { if !$0 { camera.errorMessage = nil } }
        )
    }

    // MARK: - Permissions

    private func requestPermissions() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        camera.restartSession()
                    } else {
                        showPermissionAlert = true
                    }
                }
            }
        case .denied, .restricted:
            showPermissionAlert = true
        case .authorized:
            camera.restartSession()
        @unknown default:
            break
        }

        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            AVCaptureDevice.requestAccess(for: .audio) { _ in }
        }
        if PHPhotoLibrary.authorizationStatus(for: .addOnly) == .notDetermined {
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { _ in }
        }
    }
}
