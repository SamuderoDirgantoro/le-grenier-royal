Add-Type -AssemblyName System.Drawing
$img=[System.Drawing.Bitmap]::new("assets/tilesets/ground_seamless.png")
$h=$img.Height
function ColAvg($x){ $s=0; for($y=0;$y -lt $h;$y++){$c=$img.GetPixel($x,$y);$s+=($c.R+$c.G+$c.B)}; return [math]::Round($s/$h,1) }
function RowAvg($y){ $w=$img.Width; $s=0; for($x=0;$x -lt $w;$x++){$c=$img.GetPixel($x,$y);$s+=($c.R+$c.G+$c.B)}; return [math]::Round($s/$w,1) }
foreach($x in 0,1,94,95,96,190,191,192,193,194,286,287,288,382,383){ Write-Output "col $x : $(ColAvg $x)" }
foreach($y in 0,1,94,95,96,190,191,192,193,194,286,287,288,382,383){ Write-Output "row $y : $(RowAvg $y)" }
$img.Dispose()
