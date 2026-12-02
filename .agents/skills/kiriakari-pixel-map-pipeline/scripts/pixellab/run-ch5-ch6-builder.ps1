$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force "e:\jrpg\art-src\pixellab\ch5-tower" | Out-Null
New-Item -ItemType Directory -Force "e:\jrpg\art-src\pixellab\ch6-river" | Out-Null

$stepsDir = "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\.system_generated\steps"
Copy-Item -Force "$stepsDir\3826\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-clockwork-stopped.png"
Copy-Item -Force "$stepsDir\3842\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-clockwork-lit.png"
Copy-Item -Force "$stepsDir\3827\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-rose-window.png"
Copy-Item -Force "$stepsDir\3828\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-tool-cubby.png"
Copy-Item -Force "$stepsDir\3829\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-service-bench.png"
Copy-Item -Force "$stepsDir\3830\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-notes-podium.png"
Copy-Item -Force "$stepsDir\3831\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-weights-rack.png"
Copy-Item -Force "$stepsDir\3832\media_0.png" "e:\jrpg\art-src\pixellab\ch5-tower\tower-chain-column.png"

Copy-Item -Force "$stepsDir\3836\media_0.png" "e:\jrpg\art-src\pixellab\ch6-river\river-name-stele.png"
Copy-Item -Force "$stepsDir\3837\media_0.png" "e:\jrpg\art-src\pixellab\ch6-river\river-bridge-lamp.png"
Copy-Item -Force "$stepsDir\3838\media_0.png" "e:\jrpg\art-src\pixellab\ch6-river\river-bridge-post.png"
Copy-Item -Force "$stepsDir\3839\media_0.png" "e:\jrpg\art-src\pixellab\ch6-river\river-floating-lantern.png"
Copy-Item -Force "$stepsDir\3840\media_0.png" "e:\jrpg\art-src\pixellab\ch6-river\river-willow.png"

$src = Get-Content "e:\jrpg\.agents\skills\kiriakari-pixel-map-pipeline\scripts\pixellab\PixelLabCh5Ch6Builder.cs" -Raw -Encoding UTF8
Add-Type -TypeDefinition $src -ReferencedAssemblies System.Drawing
[PixelLabCh5Ch6Builder]::BuildAll(
    "e:\jrpg\art-src\pixellab\ch5-tower",
    "e:\jrpg\art-src\pixellab\ch6-river",
    "e:\jrpg\godot\content"
)
