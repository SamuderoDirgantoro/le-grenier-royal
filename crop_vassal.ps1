Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::new("assets/sprites/vassal_sheet.png")
$boxes = @(
  @{n='v_r0c0'; x=469; y=122; w=802; h=841},
  @{n='v_r1c0'; x=473; y=1160; w=787; h=854},
  @{n='v_r2c0'; x=468; y=2169; w=709; h=844},
  @{n='v_r3c0'; x=595; y=3227; w=669; h=886}
)
foreach ($b in $boxes) {
  $rect = New-Object System.Drawing.Rectangle $b.x,$b.y,$b.w,$b.h
  $crop = $src.Clone($rect, $src.PixelFormat)
  $out = New-Object System.Drawing.Bitmap 300, ([int](300*$b.h/$b.w))
  $g = [System.Drawing.Graphics]::FromImage($out)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.DrawImage($crop, 0, 0, $out.Width, $out.Height)
  $g.Dispose()
  $out.Save("_crop_$($b.n).png", [System.Drawing.Imaging.ImageFormat]::Png)
  $out.Dispose(); $crop.Dispose()
}
$src.Dispose()
