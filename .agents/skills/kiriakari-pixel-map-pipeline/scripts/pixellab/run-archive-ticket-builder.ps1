$ErrorActionPreference = "Stop"
Add-Type -TypeDefinition (Get-Content "$PSScriptRoot\PixelLabArchiveAndTicketBuilder.cs" -Raw -Encoding UTF8) -ReferencedAssemblies System.Drawing
[PixelLabArchiveAndTicketBuilder]::BuildAll("e:\jrpg\art-src\pixellab\ch4-archive", "e:\jrpg\godot\content")
Write-Output "DONE_BUILD_ARCHIVE_AND_TICKET"
