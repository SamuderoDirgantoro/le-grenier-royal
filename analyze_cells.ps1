param([string]$path, [int]$cols, [int]$rows)
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Bitmap]::new($path)
$w = $img.Width; $h = $img.Height
$cw = $w / $cols; $ch = $h / $rows
for ($r=0; $r -lt $rows; $r++) {
  for ($c=0; $c -lt $cols; $c++) {
    $x0 = [int][math]::Floor($c*$cw); $x1 = [int][math]::Floor(($c+1)*$cw)-1
    $y0 = [int][math]::Floor($r*$ch); $y1 = [int][math]::Floor(($r+1)*$ch)-1
    $minx=99999;$maxx=-1;$miny=99999;$maxy=-1
    for ($y=$y0; $y -le $y1; $y++) {
      for ($x=$x0; $x -le $x1; $x++) {
        if ($img.GetPixel($x,$y).A -gt 8) {
          if ($x -lt $minx) {$minx=$x}; if ($x -gt $maxx) {$maxx=$x}
          if ($y -lt $miny) {$miny=$y}; if ($y -gt $maxy) {$maxy=$y}
        }
      }
    }
    Write-Output "r$r c$c cell=($x0..$x1,$y0..$y1) content=($minx..$maxx,$miny..$maxy) size=$($maxx-$minx+1)x$($maxy-$miny+1)"
  }
}
$img.Dispose()
