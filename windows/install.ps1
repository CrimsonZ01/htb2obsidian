# Instala htb2obsidian en Windows.
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1
param(
    [string]$Prefix = "$env:USERPROFILE\.local",
    [switch]$SkipPath
)
$ErrorActionPreference = 'Stop'

$share = Join-Path $Prefix 'share\htb2obsidian'
$bin   = Join-Path $Prefix 'bin'
New-Item -ItemType Directory -Force -Path $share, $bin | Out-Null

# Fixed line endings whatever git or the ZIP download did to them (UTF-8, no BOM).
function Write-Exact([string]$Path, [string]$Text, [string]$Eol) {
    $norm = $Text -replace "`r`n", "`n"
    if ($Eol -eq 'CRLF') { $norm = $norm -replace "`n", "`r`n" }
    [IO.File]::WriteAllText($Path, $norm)
}

$ps1 = Join-Path $share 'htb2obsidian.ps1'
Write-Exact $ps1 ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'htb2obsidian.ps1'))) 'CRLF'

# Launchers refer to the profile through %USERPROFILE% / $HOME when possible, so a
# non-ASCII user name never has to survive cmd.exe's OEM code page.
$underProfile = $ps1.StartsWith($env:USERPROFILE + '\', [StringComparison]::OrdinalIgnoreCase)
if ($underProfile) {
    $rel      = $ps1.Substring($env:USERPROFILE.Length)
    $cmdPath  = '%USERPROFILE%' + $rel
    $bashPath = '"$(cygpath -w "$HOME' + $rel.Replace('\', '/') + '")"'
} else {
    $cmdPath  = $ps1
    $bashPath = "'" + $ps1 + "'"
}

Write-Exact (Join-Path $bin 'htb2obsidian.cmd') (
    "@echo off`n" +
    "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File `"$cmdPath`" %*`n"
) 'CRLF'

# Git Bash launcher (bash ignores .cmd files).
Write-Exact (Join-Path $bin 'htb2obsidian.sh') (
    "#!/usr/bin/env bash`n" +
    "exec powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File $bashPath `"`$@`"`n"
) 'LF'

Write-Output "Instalado en $share"
Write-Output "Lanzadores: $bin\htb2obsidian.cmd (PowerShell/cmd), $bin\htb2obsidian.sh (Git Bash)"

if (-not $SkipPath) {
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($null -eq $userPath) { $userPath = '' }
    $entries = $userPath -split ';' | Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\') }
    if ($entries -notcontains $bin.TrimEnd('\')) {
        [Environment]::SetEnvironmentVariable('Path', (($userPath.TrimEnd(';') + ';' + $bin).TrimStart(';')), 'User')
        Write-Output "Anadido al PATH de usuario: $bin  -> abre una terminal nueva."
    }
}
