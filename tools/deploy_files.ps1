param([Parameter(Mandatory=$true)][string]$Source,
      [Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference = 'Stop'
try {
    $Source = [IO.Path]::GetFullPath($Source).TrimEnd('\')
    $Destination = [IO.Path]::GetFullPath($Destination).TrimEnd('\')
    if ($Destination -notmatch '\\garrysmod\\addons\\geminibots$' -or $Source -eq $Destination) {
        throw 'Destination must be garrysmod\addons\geminibots and differ from source.'
    }
    $gameRoot = Split-Path (Split-Path $Destination)
    if (-not (Test-Path -LiteralPath (Join-Path $gameRoot 'gameinfo.txt'))) {
        throw "Garry's Mod gameinfo.txt not found in $gameRoot"
    }
    # Refuse junctions/symlinks that could redirect writes outside the addon.
    $ancestor = $Destination
    while ($ancestor) {
        if ((Test-Path -LiteralPath $ancestor) -and
            ((Get-Item -LiteralPath $ancestor).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Destination contains a reparse point: $ancestor"
        }
        $ancestor = Split-Path $ancestor
    }
    if (Test-Path -LiteralPath $Destination) {
        if (Get-ChildItem -LiteralPath $Destination -Recurse -Force | Where-Object {
            $_.Attributes -band [IO.FileAttributes]::ReparsePoint
        }) { throw 'Destination contains a reparse point.' }
    }
    $files = @()
    foreach ($dir in @('lua', 'materials', 'data', 'thirdparty')) {
        $path = Join-Path $Source $dir
        if (Test-Path -LiteralPath $path) {
            $files += Get-ChildItem -LiteralPath $path -Recurse -File
        }
    }
    foreach ($name in @('addon.json', 'LICENSE', 'names.txt', 'weapons.txt')) {
        $path = Join-Path $Source $name
        if (Test-Path -LiteralPath $path) { $files += Get-Item -LiteralPath $path }
    }
    if (-not $files.Count) { throw 'No addon files found.' }
    foreach ($item in $files) {
        $relative = $item.FullName.Substring($Source.Length + 1)
        $target = Join-Path $Destination $relative
        New-Item -ItemType Directory -Path (Split-Path $target) -Force | Out-Null
        Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        if ((Get-FileHash -LiteralPath $item.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
            throw "Hash mismatch: $relative"
        }
    }
    Write-Output "[GeminiBots] Deployed and verified $($files.Count) files: $Destination"
    exit 0
} catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
}
