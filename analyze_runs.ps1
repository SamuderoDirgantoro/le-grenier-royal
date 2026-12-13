param([string]$path)
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Bitmap]::new($path)
$w = $img.Width; $h = $img.Height
$col = New-Object int[] $w
$row = New-Object int[] $h
for ($y=0; $y -lt $h; $y++) {
  for ($x=0; $x -lt $w; $x++) {
    $a = $img.GetPixel($x,$y).A
    if ($a -gt 8) { $col[$x]++; $row[$y]++ }
  }
}
function Runs($arr) {
  $runs = @(); $start = -1
  for ($i=0; $i -lt $arr.Length; $i++) {
    if ($arr[$i] -gt 0) { if ($start -lt 0) { $start = $i } }
    else { if ($start -ge 0) { $runs += "$start-$($i-1)"; $start = -1 } }
  }
  if ($start -ge 0) { $runs += "$start-$($arr.Length-1)" }
  return $runs
}
Write-Output "COLS: $((Runs $col) -join ' | ')"
Write-Output "ROWS: $((Runs $row) -join ' | ')"
$img.Dispose()
