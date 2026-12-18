Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'

$size = 1024
$bmp = New-Object System.Drawing.Bitmap($size, $size)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

$rect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
$brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $rect,
    [System.Drawing.Color]::FromArgb(255, 44, 44, 50),
    [System.Drawing.Color]::FromArgb(255, 10, 10, 12),
    [System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
$g.FillRectangle($brush, $rect)

$pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 92)
$g.DrawEllipse($pen, 222, 222, 580, 580)

$white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$g.FillEllipse($white, 372, 372, 280, 280)
$g.FillEllipse($white, 700, 290, 96, 96)

$outPath = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\SilentCam\Assets.xcassets\AppIcon.appiconset\icon.png'))
New-Item -ItemType Directory -Force -Path (Split-Path $outPath) | Out-Null
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)

$g.Dispose()
$brush.Dispose()
$pen.Dispose()
$white.Dispose()
$bmp.Dispose()
Write-Output "icon saved: $outPath"
