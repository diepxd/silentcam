Add-Type -AssemblyName System.Drawing
$path = 'F:\Projects\silentcam\SilentCam\Assets.xcassets\AppIcon.appiconset\icon.png'
$img = [System.Drawing.Image]::FromFile($path)
Write-Output ("PNG OK: {0}x{1}  format={2}" -f $img.Width, $img.Height, $img.PixelFormat)
$img.Dispose()
$bytes = [System.IO.File]::ReadAllBytes($path)
$sig = '{0:X2} {1:X2} {2:X2} {3:X2}' -f $bytes[0], $bytes[1], $bytes[2], $bytes[3]
Write-Output ("Header: {0}  size={1} bytes" -f $sig, $bytes.Length)
