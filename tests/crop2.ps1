Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::new("assets/tilesets/ground_seamless.png")
$out = New-Object System.Drawing.Bitmap 768,768
$g = [System.Drawing.Graphics]::FromImage($out)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$g.DrawImage($src,0,0,768,768)
$g.Dispose(); $out.Save("tests/_seamless_2x.png",[System.Drawing.Imaging.ImageFormat]::Png); $out.Dispose(); $src.Dispose()
