param(
    [string]$Cdb = "$PSScriptRoot/metadata/data.cdb",
    [string]$Icons,
    [string]$Plugins
)
$ErrorActionPreference = 'Stop'
$previous = $env:FAREVER_CDB
Push-Location $PSScriptRoot
try {
    $env:FAREVER_CDB = (Resolve-Path -LiteralPath $Cdb).Path
    python catalog.py
    if ($LASTEXITCODE) { throw 'Catalog generation failed' }
    haxe -cp src -main Check --interp
    if ($LASTEXITCODE) { throw 'Planner or collection tests failed' }
    $resources = @()
    if ($Icons) {
        ./build-icons.ps1 -Icons $Icons
        $resources = @('-resource','build/craft-icons.png@craft-icons','-resource','build/craft-icons.json@craft-frames')
    }
    haxe compile.hxml @resources
    if ($LASTEXITCODE) { throw 'Compilation failed' }
    if ($Plugins) {
        python package_mod.py $Plugins
        if ($LASTEXITCODE) { throw 'Packaging failed' }
    }
} finally {
    $env:FAREVER_CDB = $previous
    Pop-Location
}
