Add-Type -AssemblyName System.Drawing
$img=[System.Drawing.Bitmap]::new("tests/_ground_zoom.png")
$w=$img.Width;$h=$img.Height
$cols=@()
for($x=0;$x -lt $w;$x++){ $sum=0; for($y=0;$y -lt $h;$y++){ $c=$img.GetPixel($x,$y); $sum += ($c.R+$c.G+$c.B) }; $cols += [int]($sum/$h) }
$max=($cols | Measure-Object -Maximum).Maximum
$peaks=@(); for($x=1;$x -lt $w-1;$x++){ if($cols[$x] -ge $max-4 -and $cols[$x] -ge $cols[$x-1] -and $cols[$x] -ge $cols[$x+1]){ $peaks += $x } }
$diff=@(); for($i=1;$i -lt $peaks.Count;$i++){ $diff += ($peaks[$i]-$peaks[$i-1]) }
Write-Output "max=$max peaks=$($peaks -join ',')"
Write-Output "diffs=$($diff -join ',')"
$img.Dispose()
