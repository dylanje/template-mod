<#
.SYNOPSIS
  Create a new sleepydylon mod (Fabric + NeoForge) from template-mod.

.EXAMPLE
  .\template-mod\new-mod.ps1 -Id betterbeds -Name "Better Beds"
  .\template-mod\new-mod.ps1 -Id betterbeds -Name "Better Beds" -Description "Beds, but better." -NoBuild
#>
param(
    # Mod id: lowercase letters and digits, no separators (also the Java package and folder name).
    [Parameter(Mandatory)][ValidatePattern('^[a-z][a-z0-9]{1,63}$')][string]$Id,
    # Display name shown in the mod list, e.g. "Better Beds".
    [Parameter(Mandatory)][string]$Name,
    [string]$Description = "",
    # Skip the first build and VS Code launch-config generation.
    [switch]$NoBuild
)
$ErrorActionPreference = 'Stop'

$template = $PSScriptRoot                 # this script lives in template-mod
$root     = Split-Path $PSScriptRoot -Parent # new mods go next to it
$target   = Join-Path $root $Id
if (-not (Test-Path $template)) { throw "Template not found: $template" }
if (Test-Path $target)          { throw "Folder already exists: $target" }

# "Better Beds" -> "BetterBeds" (main class name)
$className = -join ($Name -split '[^A-Za-z0-9]+' | Where-Object { $_ } | ForEach-Object { $_.Substring(0,1).ToUpper() + $_.Substring(1) })
if ($className -notmatch '^[A-Za-z][A-Za-z0-9]*$') { throw "Can't make a Java class name from '$Name'." }
if (-not $Description) { $Description = "$Name, a sleepydylon mod." }

Write-Host "Creating $Name ($Id) in $target, main class $className"

# 1. Copy, skipping build output, caches, game run folders and VS Code's compiled output.
robocopy $template $target /E /NFL /NDL /NJH /NJS /NP /XD build .gradle runs bin .git /XF new-mod.ps1 | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Copy failed (robocopy exit $LASTEXITCODE)" }

# 2. Rename package folders, the main class files and resource files.
foreach ($m in 'common', 'fabric', 'neoforge') {
    $pkg = Join-Path $target "$m\src\main\java\com\sleepydylon\templatemod"
    if (Test-Path $pkg) { Rename-Item $pkg $Id }
    $res = Join-Path $target "$m\src\main\resources"
    if (Test-Path $res) {
        Get-ChildItem $res -Recurse -File | Where-Object Name -like '*templatemod*' |
            ForEach-Object { Rename-Item $_.FullName ($_.Name -replace 'templatemod', $Id) }
    }
}
Get-ChildItem $target -Recurse -File -Filter 'TemplateMod.java' |
    ForEach-Object { Rename-Item $_.FullName "$className.java" }

# 3. Replace names inside text files. Order matters: longest/most specific first.
# (A list of pairs, not a hashtable: hashtable keys ignore case. String.Replace is case-sensitive.)
$replacements = @(
    @('A starting point for sleepydylon mods.', $Description),
    @('Template Mod', $Name),
    @('TemplateMod',  $className),
    @('templatemod',  $Id),
    @('template-mod', $Id)
)
$textExt = '.java', '.json', '.toml', '.mcmeta', '.gradle', '.properties', '.md', '.cfg', ''
Get-ChildItem $target -Recurse -File |
    Where-Object { ($textExt -contains $_.Extension -or $_.FullName -match '\\META-INF\\services\\') -and $_.Name -ne 'DEV-LOOP.md' -and $_.FullName -notmatch '\\gradle\\wrapper\\' } |
    ForEach-Object {
        $text = [IO.File]::ReadAllText($_.FullName)
        $new = $text
        foreach ($r in $replacements) { $new = $new.Replace($r[0], $r[1]) }
        if ($new -ne $text) { [IO.File]::WriteAllText($_.FullName, $new) }
    }

# Launch configs hold absolute paths: drop the template's. Fabric's are regenerated below;
# NeoForge's are written by its Gradle plugin when VS Code first imports the project.
Remove-Item (Join-Path $target '.vscode\launch.json') -ErrorAction SilentlyContinue

# 4. First build + Fabric launch configs (also proves the copy compiles).
if (-not $NoBuild) {
    Push-Location $target
    try {
        & .\gradlew.bat build :fabric:vscode --console=plain
        if ($LASTEXITCODE -ne 0) { throw "Build failed; see output above." }
    } finally { Pop-Location }
}

Write-Host ""
Write-Host "Done: $target"
Write-Host "  Package : com.sleepydylon.$Id"
Write-Host "  Homepage: https://sleepydylon.com/mcmods/$Id"
Write-Host "  Open it : code `"$target`"  then F5 -> Fabric Client or NeoForge Client"
