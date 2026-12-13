Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::new("assets/sprites/player_sheet.png")
$boxes = @(
  @{n='p_r0c0'; x=30; y=34; w=113; h=141},
  @{n='p_r0c1'; x=195; y=34; w=121; h=141},
  @{n='p_r0c2'; x=370; y=34; w=108; h=141},
  @{n='p_r0c3'; x=538; y=34; w=118; h=141},
  @{n='p_r1c0'; x=30; y=220; w=113; h=127},
  @{n='p_r1c1'; x=195; y=220; w=121; h=127},
  @{n='p_r1c2'; x=370; y=220; w=108; h=127},
  @{n='p_r1c3'; x=538; y=220; w=118; h=127}
)
foreach ($b in $boxes) {
  $rect = New-Object System.Drawing.Rectangle $b.x,$b.y,$b.w,$b.h
  $crop = $src.Clone($rect, $src.PixelFormat)
  $out = New-Object System.Drawing.Bitmap ($b.w*3), ($b.h*3)
  $g = [System.Drawing.Graphics]::FromImage($out)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
  $g.DrawImage($crop, 0, 0, $out.Width, $out.Height)
  $g.Dispose()
  $out.Save("_crop_$($b.n).png", [System.Drawing.Imaging.ImageFormat]::Png)
  $out.Dispose(); $crop.Dispose()
}
$src.Dispose()
Get-ChildItem _crop_p_*.png | Select-Object Name,Length
