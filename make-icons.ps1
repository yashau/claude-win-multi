# Builds numbered Claude icons (claude-1.ico, claude-2.ico, ...) from the installed app's logo.
param([int[]]$Numbers = @(1, 2, 3), [string]$OutDir = "$PSScriptRoot\icons")

Add-Type -AssemblyName System.Drawing
$pkg  = Get-AppxPackage Claude | Select-Object -First 1
$base = [System.Drawing.Image]::FromFile("$($pkg.InstallLocation)\assets\Square44x44Logo.targetsize-256.png")
New-Item -ItemType Directory -Force $OutDir | Out-Null
$sizes = 16, 20, 24, 32, 40, 48, 64, 256

function New-BadgedPng([int]$size, [string]$text) {
    $bmp = New-Object System.Drawing.Bitmap $size, $size
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'
    $g.DrawImage($base, 0, 0, $size, $size)

    $d = [Math]::Round($size * 0.56)               # badge diameter
    $x = $size - $d; $y = $size - $d
    $ring = [Math]::Max(1, [Math]::Round($size * 0.04))
    $g.FillEllipse([System.Drawing.Brushes]::White, $x, $y, $d, $d)
    $g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 31, 31, 31))),
                   $x + $ring, $y + $ring, $d - 2 * $ring, $d - 2 * $ring)

    $font = New-Object System.Drawing.Font 'Segoe UI', ([single]($d * $(if ($text.Length -gt 1) { 0.46 } else { 0.62 }))), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
    $fmt = New-Object System.Drawing.StringFormat
    $fmt.Alignment = 'Center'; $fmt.LineAlignment = 'Center'
    $rect = New-Object System.Drawing.RectangleF ([single]$x), ([single]($y + $d * 0.03)), ([single]$d), ([single]$d)
    $g.DrawString($text, $font, [System.Drawing.Brushes]::White, $rect, $fmt)
    $g.Dispose()

    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
    , $ms.ToArray()
}

foreach ($n in $Numbers) {
    $pngs = foreach ($s in $sizes) { , (New-BadgedPng $s "$n") }
    $out = "$OutDir\claude-$n.ico"
    $fs = [System.IO.File]::Create($out); $w = New-Object System.IO.BinaryWriter $fs
    $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        $s = $sizes[$i]; $px = if ($s -ge 256) { 0 } else { $s }
        $w.Write([byte]$px); $w.Write([byte]$px); $w.Write([byte]0); $w.Write([byte]0)
        $w.Write([uint16]1); $w.Write([uint16]32); $w.Write([uint32]$pngs[$i].Length); $w.Write([uint32]$offset)
        $offset += $pngs[$i].Length
    }
    foreach ($p in $pngs) { $w.Write($p) }
    $w.Close()
    Write-Host "Wrote $out"
}
$base.Dispose()
