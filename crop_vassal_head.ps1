Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::new("assets/sprites/vassal_sheet.png")
# heads: r0c0 head approx y 122..500, x 469..1270 ; r1c0 head y 1160..1540
$jobs = @(
 @{n='vh_r0'; x=469; y=122; w=802; h=420},
 @{n='vh_r1'; x=473; y=1160; w=787; h=420}
)
foreach ($b in $jobs) {
  $rect = New-Object System.Drawing.Rectangle $b.x,$b.y,$b.w,$b.h
  $crop = $src.Clone($rect, $src.PixelFormat)
  $out = New-Object System.Drawing.Bitmap 500, ([int](500*$b.h/$b.w))
  $g = [System.Drawing.Graphics]::FromImage($out)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
  $g.DrawImage($crop, 0, 0, $out.Width, $out.Height)
  $g.Dispose()
  $out.Save("_crop_$($b.n).png", [System.Drawing.Imaging.ImageFormat]::Png)
  $out.Dispose(); $crop.Dispose()
}
$src.Dispose()
