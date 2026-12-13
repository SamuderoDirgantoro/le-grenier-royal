Add-Type -AssemblyName System.Drawing
$img=[System.Drawing.Bitmap]::new("assets/tilesets/ground_seamless.png")
$w=$img.Width;$h=$img.Height
function AvgRegion($x0,$x1,$y0,$y1){ $s=0;$n=0; for($y=$y0;$y -le $y1;$y++){for($x=$x0;$x -le $x1;$x++){$c=$img.GetPixel($x,$y);$s+=($c.R+$c.G+$c.B);$n++}}; return [math]::Round($s/$n,2) }
Write-Output "all: $(AvgRegion 0 ($w-1) 0 ($h-1))"
Write-Output "left 0-2: $(AvgRegion 0 2 0 ($h-1))"
Write-Output "left 3-8: $(AvgRegion 3 8 0 ($h-1))"
Write-Output "right -3: $(AvgRegion ($w-3) ($w-1) 0 ($h-1))"
Write-Output "top 0-2: $(AvgRegion 0 ($w-1) 0 2)"
Write-Output "top 3-8: $(AvgRegion 0 ($w-1) 3 8)"
Write-Output "bottom -3: $(AvgRegion 0 ($w-1) ($h-3) ($h-1))"
$img.Dispose()
