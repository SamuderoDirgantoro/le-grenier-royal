Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Bitmap]::new("assets/tilesets/ground_seamless.png")
$w=$img.Width; $h=$img.Height
Write-Output "size ${w}x${h}"
for ($y=0; $y -lt $h; $y+=16) {
  $line = ""
  for ($x=0; $x -lt $w; $x+=16) {
    $c = $img.GetPixel($x,$y)
    $line += ("{0:X2}{1:X2}{2:X2} " -f $c.R,$c.G,$c.B)
  }
  Write-Output ("y={0,3}: {1}" -f $y, $line)
}
$img.Dispose()
