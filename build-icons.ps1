param([Parameter(Mandatory)][string]$Icons)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$catalog=Get-Content "$PSScriptRoot/build/catalog.json" -Raw | ConvertFrom-Json -AsHashtable
$keys=[System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
foreach ($row in ($catalog.recipes + $catalog.combinations)) {
    [void]$keys.Add($row.item)
    foreach ($part in $row.input) { [void]$keys.Add($part.item) }
}
# Downsample only the recipe and ingredient frames. Leave a transparent gutter on every edge.
$width=1024
$bitmap=[Drawing.Bitmap]::new($width,$width)
$graphics=[Drawing.Graphics]::FromImage($bitmap)
$graphics.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$frames=[ordered]@{}
try {
    foreach ($file in Get-ChildItem -LiteralPath $Icons -Filter 'atlas_*.json' | Sort-Object Name) {
        $sheet=[IO.Path]::ChangeExtension($file.FullName,'.png')
        if (!(Test-Path $sheet)) { continue }
        $data=Get-Content $file.FullName -Raw | ConvertFrom-Json -AsHashtable
        $source=[Drawing.Image]::FromFile($sheet)
        try {
            foreach ($key in $data.frames.Keys) {
                if ($key -cnotmatch '^item_(.+)\.png$') { continue }
                $id=$Matches[1]
                if (!$keys.Contains($id) -or $frames.Contains($id)) { continue }
                $frame=$data.frames[$key]
                if ($frame.atlas_w -ne $source.Width -or $frame.atlas_h -ne $source.Height) { throw "Sheet size mismatch $key" }
                $i=$frames.Count
                if ($i -ge 484) { throw "Atlas full" }
                $x=($i%22)*46+1
                $y=[Math]::Floor($i/22)*46+1
                $graphics.DrawImage($source,[Drawing.Rectangle]::new($x,$y,44,44),[int]$frame.x,[int]$frame.y,[int]$frame.w,[int]$frame.h,[Drawing.GraphicsUnit]::Pixel)
                $frames[$id]=$i
            }
        } finally { $source.Dispose() }
    }
    if (!$frames.Count) { throw 'No matching art found' }
    $bitmap.Save("$PSScriptRoot/build/craft-icons.png",[Drawing.Imaging.ImageFormat]::Png)
    $frames | ConvertTo-Json -Compress | Set-Content "$PSScriptRoot/build/craft-icons.json" -Encoding utf8
    Write-Output "$($frames.Count) native frames for $($keys.Count) catalog keys"
} finally { $graphics.Dispose(); $bitmap.Dispose() }
