$ErrorActionPreference = 'Stop'
$dir = $PSScriptRoot
Add-Type -TypeDefinition (Get-Content "$dir\PixelLabTownRoomsBuilder.cs" -Raw -Encoding UTF8) -ReferencedAssemblies System.Drawing -IgnoreWarnings

$cbMeta = Get-Content 'e:\jrpg\art-src\pixellab\ch2\town_cobble-meta.json' -Raw -Encoding UTF8 | ConvertFrom-Json
$allUp = $cbMeta.tileset_data.tiles | Where-Object { $_.corners.NW -eq 'upper' -and $_.corners.NE -eq 'upper' -and $_.corners.SW -eq 'upper' -and $_.corners.SE -eq 'upper' } | Select-Object -First 1

function Get-RoomShadows([string]$slug) {
  $m = Get-Content "e:\jrpg\art-src\pixellab\ch2\rooms\$slug\meta.json" -Raw -Encoding UTF8 | ConvertFrom-Json
  $rows = New-Object 'System.Collections.Generic.List[int[]]'
  foreach ($s in $m.sprites) {
    if ($null -ne $s.shadow) {
      $rows.Add([int[]]@([int]$s.idx, [int]$s.shadow.x, [int]$s.shadow.y))
    }
  }
  return @{ Shadows = $rows.ToArray(); Count = [int]$m.sprites.Count }
}

$e = Get-RoomShadows 'town-east-home'
$sw = Get-RoomShadows 'town-sw-home'
$se = Get-RoomShadows 'town-se-shop'

[PixelLabTownRoomsBuilder]::BuildAll('e:\jrpg\godot\content',
  [int]$allUp.bounding_box.x, [int]$allUp.bounding_box.y,
  ([int[][]]$e.Shadows), $e.Count,
  ([int[][]]$sw.Shadows), $sw.Count,
  ([int[][]]$se.Shadows), $se.Count)
Write-Host 'PixelLabTownRoomsBuilder completed!'
