$ErrorActionPreference = 'Stop'
$scratch = $PSScriptRoot
Add-Type -TypeDefinition (Get-Content "$scratch\PixelLabChapter1Builder.cs" -Raw -Encoding UTF8) -ReferencedAssemblies System.Drawing -IgnoreWarnings
function Get-WangArray([string]$jsonPath) {
  $j = Get-Content $jsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
  $list = @()
  foreach ($t in $j.tileset_data.tiles) {
    $mask = 0
    if ($t.corners.NW -eq 'upper') { $mask += 8 }
    if ($t.corners.NE -eq 'upper') { $mask += 4 }
    if ($t.corners.SW -eq 'upper') { $mask += 2 }
    if ($t.corners.SE -eq 'upper') { $mask += 1 }
    $list += ,([int[]]@($mask, [int]$t.bounding_box.x, [int]$t.bounding_box.y))
  }
  return ,[int[][]]$list
}
$d = 'e:\jrpg\art-src\pixellab\station-exterior\wild-v2'
[PixelLabChapter1Builder]::BuildChapter1('e:\jrpg\godot\content', $scratch,
  (Get-WangArray "$d\wild_stone-meta.json"), (Get-WangArray "$d\wild_ballast-meta.json"), (Get-WangArray "$d\wild_forest-meta.json"))
Write-Host 'PixelLabChapter1Builder completed!'
