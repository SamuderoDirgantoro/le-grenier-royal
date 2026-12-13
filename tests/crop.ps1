Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::new("tests/shot_game.png")
$rect = New-Object System.Drawing.Rectangle 180,470,360,240
$crop = $src.Clone($rect, $src.PixelFormat)
$out = New-Object System.Drawing.Bitmap 1080,720
$g = [System.Drawing.Graphics]::FromImage($out)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$g.DrawImage($crop,0,0,1080,720)
$g.Dispose(); $out.Save("tests/_ground_zoom.png",[System.Drawing.Imaging.ImageFormat]::Png); $out.Dispose(); $crop.Dispose(); $src.Dispose()
