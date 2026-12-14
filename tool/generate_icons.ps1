Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$res = Join-Path $root 'android/app/src/main/res'

function New-RoundedRect([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $p.AddArc($x, $y, $d, $d, 180, 90)
  $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
  $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure()
  return $p
}

function Draw-Glyph($g, [float]$cx, [float]$cy, [float]$gs, [System.Drawing.Color]$color) {
  $pen = New-Object System.Drawing.Pen($color, [Math]::Max(1, $gs * 0.085))
  $pen.StartCap = 'Round'; $pen.EndCap = 'Round'; $pen.LineJoin = 'Round'
  $frame = New-RoundedRect ($cx - $gs * 0.5) ($cy - $gs * 0.52) $gs ($gs * 1.04) ($gs * 0.16)
  $g.DrawPath($pen, $frame)
  $brush = New-Object System.Drawing.SolidBrush $color
  $g.FillEllipse($brush, ($cx - $gs * 0.29), ($cy - $gs * 0.33), ($gs * 0.22), ($gs * 0.22))
  $pts = @(
    (New-Object System.Drawing.PointF(($cx - $gs * 0.32), ($cy + $gs * 0.34))),
    (New-Object System.Drawing.PointF(($cx - $gs * 0.02), ($cy + $gs * 0.04))),
    (New-Object System.Drawing.PointF(($cx + $gs * 0.30), ($cy + $gs * 0.34)))
  )
  $g.FillPolygon($brush, $pts)
  $pen.Dispose(); $brush.Dispose(); $frame.Dispose()
}

function New-Icon([int]$size, [string]$mode) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.PixelOffsetMode = 'HighQuality'
  if ($mode -ne 'foreground' -and $mode -ne 'mono' -and $mode -ne 'splash-light' -and $mode -ne 'splash-dark') {
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
      (New-Object System.Drawing.Rectangle(0, 0, $size, $size)),
      ([System.Drawing.Color]::FromArgb(99, 102, 241)),
      ([System.Drawing.Color]::FromArgb(139, 92, 246)), 45)
    $g.FillRectangle($brush, 0, 0, $size, $size)
    $brush.Dispose()
  } else {
    $g.Clear([System.Drawing.Color]::Transparent)
  }
  $color = switch ($mode) {
    'splash-light' { [System.Drawing.Color]::FromArgb(99, 102, 241) }
    'splash-dark'  { [System.Drawing.Color]::FromArgb(248, 250, 252) }
    default        { [System.Drawing.Color]::White }
  }
  $gs = switch ($mode) {
    'foreground'   { $size * 0.56 }
    'mono'         { $size * 0.58 }
    'splash-light' { $size * 0.56 }
    'splash-dark'  { $size * 0.56 }
    default        { $size * 0.52 }
  }
  Draw-Glyph $g ($size / 2) ($size / 2) $gs $color
  $g.Dispose()
  return $bmp
}

function Save-Png($bmp, [string]$path) {
  $dir = Split-Path -Parent $path
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}

$legacy = @{ 'mipmap-mdpi' = 48; 'mipmap-hdpi' = 72; 'mipmap-xhdpi' = 96; 'mipmap-xxhdpi' = 144; 'mipmap-xxxhdpi' = 192 }
$fore = @{ 'mipmap-mdpi' = 108; 'mipmap-hdpi' = 162; 'mipmap-xhdpi' = 216; 'mipmap-xxhdpi' = 324; 'mipmap-xxxhdpi' = 432 }
foreach ($d in $legacy.Keys) {
  Save-Png (New-Icon $legacy[$d] 'full') (Join-Path $res "$d/ic_launcher.png")
}
foreach ($d in $fore.Keys) {
  Save-Png (New-Icon $fore[$d] 'foreground') (Join-Path $res "$d/ic_launcher_foreground.png")
}
Save-Png (New-Icon 432 'mono') (Join-Path $res 'drawable-nodpi/ic_launcher_monochrome.png')
Save-Png (New-Icon 512 'splash-light') (Join-Path $res 'drawable/splash_logo.png')
Save-Png (New-Icon 512 'splash-dark') (Join-Path $res 'drawable-night/splash_logo.png')
Save-Png (New-Icon 1024 'full') (Join-Path $root 'assets/app_icon.png')

# Windows .ico (32-bit BMP DIB entries)
$icoSizes = @(16, 24, 32, 48, 64, 128, 256)
$images = @()
foreach ($s in $icoSizes) {
  $bmp = New-Icon $s 'full'
  $rect = New-Object System.Drawing.Rectangle(0, 0, $s, $s)
  $locked = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $stride = $locked.Stride
  $raw = New-Object byte[] ($stride * $s)
  [System.Runtime.InteropServices.Marshal]::Copy($locked.Scan0, $raw, 0, $raw.Length)
  $bmp.UnlockBits($locked)
  $bmp.Dispose()

  $row = $s * 4
  $dib = New-Object byte[] ($row * $s)
  for ($y = 0; $y -lt $s; $y++) {
    [Array]::Copy($raw, ($s - 1 - $y) * $stride, $dib, $y * $row, $row)
  }

  $maskRow = [Math]::Ceiling($s / 32) * 4
  $mask = New-Object byte[] ($maskRow * $s)

  $hms = New-Object System.IO.MemoryStream
  $hbw = New-Object System.IO.BinaryWriter($hms)
  $hbw.Write([uint32]40); $hbw.Write([int32]$s); $hbw.Write([int32]($s * 2))
  $hbw.Write([uint16]1); $hbw.Write([uint16]32)
  $hbw.Write([uint32]0); $hbw.Write([uint32]0); $hbw.Write([uint32]0)
  $hbw.Write([uint32]0); $hbw.Write([uint32]0); $hbw.Write([uint32]0)
  $hbw.Flush()
  $header = $hms.ToArray()
  $hbw.Close(); $hms.Close()

  $image = New-Object 'System.Collections.Generic.List[byte]'
  $image.AddRange([byte[]]$header); $image.AddRange([byte[]]$dib); $image.AddRange([byte[]]$mask)
  $images += ,@($s, $image.ToArray())
}

$out = Join-Path $root 'windows/runner/resources/app_icon.ico'
$fs = [System.IO.File]::Create($out)
$bw = New-Object System.IO.BinaryWriter($fs)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$icoSizes.Count)
$offset = 6 + 16 * $icoSizes.Count
foreach ($entry in $images) {
  $s = $entry[0]; $data = $entry[1]
  $w = if ($s -eq 256) { 0 } else { $s }
  $bw.Write([byte]$w); $bw.Write([byte]$w)
  $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([uint16]1); $bw.Write([uint16]32)
  $bw.Write([uint32]$data.Length); $bw.Write([uint32]$offset)
  $offset += $data.Length
}
foreach ($entry in $images) { $bw.Write($entry[1]) }
$bw.Close(); $fs.Close()
Write-Host "Icons generated."
