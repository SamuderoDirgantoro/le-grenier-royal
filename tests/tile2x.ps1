Add-Type -AssemblyName System.Drawing
$src=[System.Drawing.Bitmap]::new("assets/sprites/ground_tileset.png")
$rect=New-Object System.Drawing.Rectangle 48,25,272,278
$crop=$src.Clone($rect,$src.PixelFormat)
$out=New-Object System.Drawing.Bitmap 544,556
$g=[System.Drawing.Graphics]::FromImage($out)
$g.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode=[System.Drawing.Drawing2D.PixelOffsetMode]::Half
$g.DrawImage($crop,0,0,544,556)
$g.Dispose();$out.Save("tests/_tile_2x.png",[System.Drawing.Imaging.ImageFormat]::Png);$out.Dispose();$crop.Dispose();$src.Dispose()
