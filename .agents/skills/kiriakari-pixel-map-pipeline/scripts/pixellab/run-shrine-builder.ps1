$ErrorActionPreference = "Stop"
Add-Type -TypeDefinition (Get-Content "$PSScriptRoot\PixelLabShrineBuilder.cs" -Raw -Encoding UTF8) -ReferencedAssemblies System.Drawing
[PixelLabShrineBuilder]::BuildShrine("e:\jrpg\godot\content")
Write-Output "DONE_BUILD_SHRINE"
