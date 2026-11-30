# Generates content/boot-splash.png from the title key art + UI font.
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$content = Join-Path $root 'content'
$out = Join-Path $content 'boot-splash.png'

$W = 1280; $H = 720
$bmp = New-Object System.Drawing.Bitmap($W, $H)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

$rect = New-Object System.Drawing.Rectangle(0, 0, $W, $H)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
	$rect,
	[System.Drawing.Color]::FromArgb(255, 4, 12, 18),
	[System.Drawing.Color]::FromArgb(255, 14, 30, 38),
	[System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
$g.FillRectangle($bg, $rect)
$bg.Dispose()

# key art (atlas region 1060,0,612,941) placed on the right, cropped to the canvas height
$art = [System.Drawing.Image]::FromFile((Join-Path $content 'title.png'))
$srcRect = New-Object System.Drawing.Rectangle(1060, 0, 612, 941)
$artH = $H
$artW = [int](612 * ($artH / 941.0))
$artX = $W - $artW
$destRect = New-Object System.Drawing.Rectangle($artX, 0, $artW, $artH)
$g.DrawImage($art, $destRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
$art.Dispose()

# left-to-right shade so the type area stays quiet
$shadeRect = New-Object System.Drawing.Rectangle(0, 0, [int]($artX + 220), $H)
$shade = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
	$shadeRect,
	[System.Drawing.Color]::FromArgb(255, 5, 13, 19),
	[System.Drawing.Color]::FromArgb(0, 5, 13, 19),
	[System.Drawing.Drawing2D.LinearGradientMode]::Horizontal)
$g.FillRectangle($shade, $shadeRect)
$shade.Dispose()

# bottom fade into the loading colour
$bottomRect = New-Object System.Drawing.Rectangle(0, [int]($H * 0.62), $W, [int]($H * 0.38))
$bottom = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
	$bottomRect,
	[System.Drawing.Color]::FromArgb(0, 4, 11, 16),
	[System.Drawing.Color]::FromArgb(190, 4, 11, 16),
	[System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
$g.FillRectangle($bottom, $bottomRect)
$bottom.Dispose()

# warm lantern bloom behind the title
for ($i = 26; $i -ge 1; $i--) {
	$r = 40 + $i * 12
	$alpha = [int](1 + (26 - $i) * 0.42)
	$brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($alpha, 214, 164, 96))
	$g.FillEllipse($brush, 150 - $r * 0.35, 300 - $r * 0.35, $r, $r)
	$brush.Dispose()
}

$fonts = New-Object System.Drawing.Text.PrivateFontCollection
$fonts.AddFontFile((Join-Path $content 'KiriakariUI.ttf'))
$family = $fonts.Families[0]

function New-Gold([int]$a) { return [System.Drawing.Color]::FromArgb($a, 214, 182, 129) }

$title = '雾灯町'
$size = 104
$font = New-Object System.Drawing.Font($family, $size, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$x = 108; $y = 206
foreach ($ch in $title.ToCharArray()) {
	$s = [string]$ch
	# soft dark halo then the glyph
	$halo = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(150, 3, 9, 13))
	$g.DrawString($s, $font, $halo, ($x - 2), ($y + 2))
	$g.DrawString($s, $font, $halo, ($x + 2), ($y + 2))
	$halo.Dispose()
	$brush = New-Object System.Drawing.SolidBrush((New-Gold 255))
	$g.DrawString($s, $font, $brush, $x, $y)
	$brush.Dispose()
	$x += 118
}
$font.Dispose()

$sub = New-Object System.Drawing.Font($family, 30, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$subBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(235, 239, 229, 204))
$g.DrawString('第 十 三 次 钟 声', $sub, $subBrush, 112, 344)
$subBrush.Dispose()

$pen = New-Object System.Drawing.Pen((New-Gold 120), 1.0)
$g.DrawLine($pen, 114, 404, 474, 404)
$pen.Dispose()

$tag = New-Object System.Drawing.Font($family, 19, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$tagBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(180, 214, 205, 184))
$g.DrawString('用引灯照见回忆的像素解谜 RPG', $tag, $tagBrush, 114, 424)
$tagBrush.Dispose()

$ver = New-Object System.Drawing.Font($family, 16, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$verBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(130, 214, 182, 129))
$g.DrawString('v0.5.0  ·  KIRIAKARI', $ver, $verBrush, 114, 646)
$verBrush.Dispose()

$g.Dispose()
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "splash: $out"
