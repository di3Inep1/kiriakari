$ErrorActionPreference = "Stop"
Add-Type -TypeDefinition (Get-Content "$PSScriptRoot\PixelLabTownRoomsBuilder.cs" -Raw -Encoding UTF8) -ReferencedAssemblies System.Drawing

$content = "e:\jrpg\godot\content"
$roomDir = "e:\jrpg\art-src\pixellab\phase1-expansion\shed-room"
$meta    = Get-Content "$roomDir\meta.json" -Raw -Encoding UTF8 | ConvertFrom-Json

# Use pure all-upper wet stone cobblestone tile (0,96) from pl-town-tileset for seamless platform doorstep stoop fade!
$stAtlas = [System.Drawing.Bitmap]::new("$content\pl-town-tileset.png")
$stone = [System.Drawing.Bitmap]::new(32, 32, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$sg = [System.Drawing.Graphics]::FromImage($stone)
$sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$sg.DrawImage($stAtlas, (New-Object System.Drawing.Rectangle 0,0,32,32), (New-Object System.Drawing.Rectangle 0,96,32,32), [System.Drawing.GraphicsUnit]::Pixel)
$sg.Dispose(); $stAtlas.Dispose()

$shList = New-Object 'System.Collections.Generic.List[int[]]'
foreach ($sp in $meta.sprites) {
  if ($null -ne $sp.shadow) {
    $shList.Add([int[]]@([int]$sp.i, [int]$sp.shadow.x, [int]$sp.shadow.y))
  }
}
[int[][]]$shArr = $shList.ToArray()
[PixelLabTownRoomsBuilder]::BuildRoom($roomDir, $content, "pl-room-shed-tileset", "pl-rshed-", $shArr, $meta.sprites.Count, $stone, $false)
$stone.Dispose()
Write-Output "DONE_BUILD_STATION_SHED_ROOM"
