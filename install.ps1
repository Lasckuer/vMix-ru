<#
.SYNOPSIS
    Safe, zero-dependency Russian localization installer for vMix 28 (vMix RU).
    Supports 1-command online install (with SHA-256 verification from GitHub Releases),
    offline local install, automatic UAC elevation, factory backup, status check, and clean rollback.

.EXAMPLE
    irm https://github.com/Lasckuer/vMix-ru/releases/latest/download/install.ps1 | iex

.EXAMPLE
    .\install.ps1

.EXAMPLE
    .\install.ps1 -Status

.EXAMPLE
    .\install.ps1 -Uninstall

.EXAMPLE
    .\install.ps1 -VmixDir "D:\Programs\vMix" -Tag v1.0.1
#>

[CmdletBinding()]
param(
    [string]$Tag = "latest",
    [string]$VmixDir = "",
    [switch]$Local,
    [switch]$Uninstall,
    [switch]$Status,
    [string]$ApplyStagedFile = "",
    [string]$ApplyVersion = ""
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo = "Lasckuer/vMix-ru"
$Headers = @{ "User-Agent" = "vMix-ru-installer" }

function Write-Banner {
    Write-Host ""
    Write-Host "  ======================================================" -ForegroundColor DarkRed
    Write-Host "   vMix RU - Russian Localization for vMix 28" -ForegroundColor White
    Write-Host "   https://github.com/$Repo" -ForegroundColor DarkGray
    Write-Host "  ======================================================" -ForegroundColor DarkRed
    Write-Host ""
}

function Write-Info([string]$Msg) { Write-Host "[vMix-ru] $Msg" -ForegroundColor Cyan }
function Write-Ok([string]$Msg)   { Write-Host "[vMix-ru] $Msg" -ForegroundColor Green }
function Write-Warn([string]$Msg) { Write-Host "[vMix-ru] $Msg" -ForegroundColor Yellow }
function Write-Err([string]$Msg)  { Write-Host "[vMix-ru] $Msg" -ForegroundColor Red }

function Find-VmixDirectory([string]$ExplicitDir) {
    $candidates = New-Object System.Collections.Generic.List[string]
    if (-not [string]::IsNullOrWhiteSpace($ExplicitDir)) {
        $candidates.Add($ExplicitDir.Trim('"'))
    }

    # 1. Standard installation directories
    $candidates.Add("C:\Program Files (x86)\vMix")
    $candidates.Add("C:\Program Files\vMix")

    # 2. Registry lookup (32-bit & 64-bit Uninstall keys)
    $regPaths = @(
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($rp in $regPaths) {
        try {
            Get-ItemProperty -Path $rp -ErrorAction SilentlyContinue |
                Where-Object { $_.DisplayName -match '^vMix(\s|$)' } |
                ForEach-Object {
                    if ($_.InstallLocation) { $candidates.Add($_.InstallLocation.TrimEnd('\')) }
                    if ($_.DisplayIcon) {
                        $iconPath = ($_.DisplayIcon -split ',')[0].Trim('"')
                        if ($iconPath -and (Test-Path -LiteralPath $iconPath)) {
                            $candidates.Add((Split-Path -Parent $iconPath))
                        }
                    }
                }
        } catch {}
    }

    foreach ($dir in ($candidates | Select-Object -Unique)) {
        if (-not $dir) { continue }
        $langDir = Join-Path $dir "languages"
        if (Test-Path -LiteralPath $langDir -PathType Container) {
            return $dir
        }
    }

    return $null
}

function Get-VmixVersion([string]$Dir) {
    foreach ($exe in @("vMix64.exe", "vMix.exe")) {
        $exePath = Join-Path $Dir $exe
        if (Test-Path -LiteralPath $exePath) {
            try {
                $ver = (Get-Item -LiteralPath $exePath).VersionInfo.ProductVersion
                if ($ver) { return $ver.Trim() }
            } catch {}
        }
    }
    return "unknown"
}

function Get-Sha256([string]$FilePath) {
    return (Get-FileHash -LiteralPath $FilePath -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Test-DirectoryWritable([string]$DirPath) {
    $probe = Join-Path $DirPath (".vmix-ru-write-test-" + [Guid]::NewGuid().ToString("N"))
    try {
        [System.IO.File]::WriteAllText($probe, "ok")
        Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
        return $true
    } catch {
        return $false
    }
}

function Invoke-ElevatedAction([string]$ActionCode) {
    $tempScript = Join-Path $env:TEMP ("vmix-ru-elevated-" + [Guid]::NewGuid().ToString("N") + ".ps1")
    [System.IO.File]::WriteAllText($tempScript, $ActionCode, (New-Object System.Text.UTF8Encoding($false)))
    try {
        Write-Info "Requesting Administrator privileges (UAC) to write to vMix languages folder..."
        $proc = Start-Process -FilePath "powershell.exe" `
            -ArgumentList @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$tempScript`"") `
            -Verb RunAs -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            throw "Elevated process exited with code $($proc.ExitCode)."
        }
    } finally {
        Remove-Item -LiteralPath $tempScript -Force -ErrorAction SilentlyContinue
    }
}

function Show-InstallStatus([string]$Dir) {
    $langDir  = Join-Path $Dir "languages"
    $ruPath   = Join-Path $langDir "ru.txt"
    $bakPath  = Join-Path $langDir "ru.original.bak"
    $metaPath = Join-Path $langDir ".vmix-ru.json"
    $vmixVer  = Get-VmixVersion $Dir

    Write-Host "  vMix directory:    $Dir" -ForegroundColor White
    Write-Host "  vMix version:      $vmixVer" -ForegroundColor White
    Write-Host "  ru.txt present:    $(if (Test-Path -LiteralPath $ruPath) { 'yes' } else { 'no' })" -ForegroundColor White
    Write-Host "  Factory backup:    $(if (Test-Path -LiteralPath $bakPath) { 'saved (ru.original.bak)' } else { 'none' })" -ForegroundColor White

    if (Test-Path -LiteralPath $metaPath) {
        try {
            $meta = Get-Content -LiteralPath $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $liveHash = if (Test-Path -LiteralPath $ruPath) { Get-Sha256 $ruPath } else { "" }
            if ($liveHash -eq $meta.installedSha256) {
                Write-Ok "Status: vMix RU $($meta.version) is installed and verified (SHA-256 match)."
            } else {
                Write-Warn "Status: ru.txt was modified (e.g. after a vMix update). Re-run installer to re-apply."
            }
            Write-Host "  Installed at:      $($meta.installedAt)" -ForegroundColor DarkGray
            Write-Host "  SHA-256 ru.txt:    $liveHash" -ForegroundColor DarkGray
        } catch {
            Write-Warn "Could not read .vmix-ru.json metadata."
        }
    } else {
        Write-Warn "Status: vMix RU is not installed yet (stock vMix language file active)."
    }
    Write-Host ""
}

function Apply-Localization([string]$Dir, [string]$SourceRuFile, [string]$VersionLabel) {
    $langDir  = Join-Path $Dir "languages"
    $ruPath   = Join-Path $langDir "ru.txt"
    $bakPath  = Join-Path $langDir "ru.original.bak"
    $metaPath = Join-Path $langDir ".vmix-ru.json"

    if (-not (Test-DirectoryWritable $langDir)) {
        $escapedDir = $Dir.Replace("'", "''")
        $escapedSrc = $SourceRuFile.Replace("'", "''")
        $escapedVer = $VersionLabel.Replace("'", "''")
        $code = @"
`$ErrorActionPreference = 'Stop'
`$langDir  = Join-Path '$escapedDir' 'languages'
`$ruPath   = Join-Path `$langDir 'ru.txt'
`$bakPath  = Join-Path `$langDir 'ru.original.bak'
`$metaPath = Join-Path `$langDir '.vmix-ru.json'

if ((Test-Path -LiteralPath `$ruPath) -and (-not (Test-Path -LiteralPath `$bakPath))) {
    Copy-Item -LiteralPath `$ruPath -Destination `$bakPath -Force
}

`$origHash = if (Test-Path -LiteralPath `$bakPath) { (Get-FileHash -LiteralPath `$bakPath -Algorithm SHA256).Hash.ToLowerInvariant() } else { '' }
Copy-Item -LiteralPath '$escapedSrc' -Destination `$ruPath -Force
`$newHash  = (Get-FileHash -LiteralPath `$ruPath -Algorithm SHA256).Hash.ToLowerInvariant()

`$meta = [ordered]@{
    project         = 'vMix-ru'
    version         = '$escapedVer'
    installedAt     = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    installedSha256 = `$newHash
    originalSha256  = `$origHash
} | ConvertTo-Json -Depth 3
[System.IO.File]::WriteAllText(`$metaPath, `$meta, (New-Object System.Text.UTF8Encoding(`$false)))
"@
        Invoke-ElevatedAction $code
        return
    }

    if ((Test-Path -LiteralPath $ruPath) -and (-not (Test-Path -LiteralPath $bakPath))) {
        Write-Info "Saving factory backup -> ru.original.bak"
        Copy-Item -LiteralPath $ruPath -Destination $bakPath -Force
    }

    $origHash = if (Test-Path -LiteralPath $bakPath) { Get-Sha256 $bakPath } else { "" }
    Copy-Item -LiteralPath $SourceRuFile -Destination $ruPath -Force
    $newHash = Get-Sha256 $ruPath

    $meta = [ordered]@{
        project         = "vMix-ru"
        version         = $VersionLabel
        installedAt     = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        installedSha256 = $newHash
        originalSha256  = $origHash
    } | ConvertTo-Json -Depth 3
    [System.IO.File]::WriteAllText($metaPath, $meta, (New-Object System.Text.UTF8Encoding($false)))
}

function Restore-Original([string]$Dir) {
    $langDir  = Join-Path $Dir "languages"
    $ruPath   = Join-Path $langDir "ru.txt"
    $bakPath  = Join-Path $langDir "ru.original.bak"
    $metaPath = Join-Path $langDir ".vmix-ru.json"

    if (-not (Test-Path -LiteralPath $bakPath)) {
        Write-Warn "Factory backup ru.original.bak not found in $langDir. Nothing to restore."
        return
    }

    if (-not (Test-DirectoryWritable $langDir)) {
        $escapedDir = $Dir.Replace("'", "''")
        $code = @"
`$ErrorActionPreference = 'Stop'
`$langDir  = Join-Path '$escapedDir' 'languages'
`$ruPath   = Join-Path `$langDir 'ru.txt'
`$bakPath  = Join-Path `$langDir 'ru.original.bak'
`$metaPath = Join-Path `$langDir '.vmix-ru.json'
Copy-Item -LiteralPath `$bakPath -Destination `$ruPath -Force
Remove-Item -LiteralPath `$bakPath -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath `$metaPath -Force -ErrorAction SilentlyContinue
"@
        Invoke-ElevatedAction $code
    } else {
        Copy-Item -LiteralPath $bakPath -Destination $ruPath -Force
        Remove-Item -LiteralPath $bakPath -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $metaPath -Force -ErrorAction SilentlyContinue
    }

    Write-Ok "Original vMix ru.txt restored from backup!"
}

# ======================== MAIN ========================

Write-Banner

$DetectedDir = Find-VmixDirectory $VmixDir
if (-not $DetectedDir) {
    Write-Err "Could not locate vMix installation automatically."
    Write-Host "  Specify path manually: .\install.ps1 -VmixDir `"D:\Path\to\vMix`"" -ForegroundColor Yellow
    exit 1
}

$VmixVer = Get-VmixVersion $DetectedDir
Write-Info "Found vMix: $DetectedDir (version: $VmixVer)"

if ($Status) {
    Show-InstallStatus $DetectedDir
    exit 0
}

if ($Uninstall) {
    Restore-Original $DetectedDir
    $running = Get-Process -Name "vMix64", "vMix" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Warn "vMix is currently running - restart vMix to apply the restored file."
    }
    exit 0
}

# Determine source of ru.txt: local repo file or immutable GitHub Release with SHA-256 verification
$StageDir = Join-Path $env:TEMP ("vmix-ru-stage-" + $PID + "-" + [DateTimeOffset]::UtcNow.ToUnixTimeSeconds())
New-Item -ItemType Directory -Path $StageDir -Force | Out-Null

try {
    $LocalCandidate = $null
    if ($PSScriptRoot) {
        $p1 = Join-Path $PSScriptRoot "languages\ru.txt"
        $p2 = Join-Path $PSScriptRoot "ru.txt"
        if (Test-Path -LiteralPath $p1) { $LocalCandidate = $p1 }
        elseif (Test-Path -LiteralPath $p2) { $LocalCandidate = $p2 }
    }

    $SourceRuFile = $null
    $VersionLabel = "local"

    if ($ApplyStagedFile -and (Test-Path -LiteralPath $ApplyStagedFile)) {
        $SourceRuFile = $ApplyStagedFile
        $VersionLabel = if ($ApplyVersion) { $ApplyVersion } else { "local" }
    } elseif ($Local -or ($LocalCandidate -and $Tag -eq "latest")) {
        if (-not $LocalCandidate) {
            throw "Local file languages\ru.txt not found next to install.ps1."
        }
        Write-Info "Using local localization file: $LocalCandidate"
        $SourceRuFile = $LocalCandidate
        $VersionLabel = "local"
    } else {
        # Remote immutable GitHub Release + SHA256SUMS.txt verification
        if ($Tag -eq "latest" -or [string]::IsNullOrWhiteSpace($Tag)) {
            Write-Info "Resolving latest release for $Repo..."
            $releaseMeta = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $Headers
            $ReleaseTag = [string]$releaseMeta.tag_name
        } else {
            $ReleaseTag = $Tag.Trim()
        }

        if ($ReleaseTag -notmatch '^v\d+\.\d+\.\d+([.-][0-9A-Za-z.-]+)?$') {
            throw "Invalid release tag format: '$ReleaseTag'"
        }

        Write-Info "Selected release: $ReleaseTag"
        $ReleaseBase = "https://github.com/$Repo/releases/download/$ReleaseTag"
        $SumsPath    = Join-Path $StageDir "SHA256SUMS.txt"
        $RuStagePath = Join-Path $StageDir "ru.txt"

        Write-Info "Downloading ru.txt and SHA256SUMS.txt..."
        Invoke-WebRequest -Uri "$ReleaseBase/SHA256SUMS.txt" -OutFile $SumsPath -Headers $Headers -UseBasicParsing
        Invoke-WebRequest -Uri "$ReleaseBase/ru.txt" -OutFile $RuStagePath -Headers $Headers -UseBasicParsing

        # Verify SHA-256 BEFORE copying to vMix
        $ExpectedHashes = @{}
        foreach ($line in (Get-Content -Path $SumsPath -Encoding UTF8)) {
            $trimmed = $line.Trim()
            if (-not $trimmed) { continue }
            if ($trimmed -match '^([a-fA-F0-9]{64})\s+\*?(.+)$') {
                $ExpectedHashes[$Matches[2].Trim()] = $Matches[1].ToLowerInvariant()
            }
        }
        if (-not $ExpectedHashes.ContainsKey("ru.txt")) {
            throw "Missing checksum for ru.txt in SHA256SUMS.txt - installation aborted."
        }

        $actualHash = Get-Sha256 $RuStagePath
        $expectedHash = $ExpectedHashes["ru.txt"]
        if ($actualHash -ne $expectedHash) {
            throw "SHA-256 MISMATCH for ru.txt! Expected: $expectedHash, actual: $actualHash"
        }
        Write-Ok "SHA-256 OK: $actualHash"

        $SourceRuFile = $RuStagePath
        $VersionLabel = $ReleaseTag
    }

    # Quick sanity check before writing (UTF-8 BOM + size)
    $bytes = [System.IO.File]::ReadAllBytes($SourceRuFile)
    if ($bytes.Length -lt 50000 -or $bytes[0] -ne 0xEF -or $bytes[1] -ne 0xBB -or $bytes[2] -ne 0xBF) {
        throw "Integrity check failed for ru.txt (expected UTF-8 with BOM)."
    }

    Write-Info "Installing localization to $DetectedDir\languages\ru.txt..."
    Apply-Localization -Dir $DetectedDir -SourceRuFile $SourceRuFile -VersionLabel $VersionLabel

    Write-Ok "vMix RU ($VersionLabel) installed successfully!"
    Write-Host ""
    Write-Host "  Next steps:" -ForegroundColor White
    Write-Host "    1. Restart vMix (if it is currently open)." -ForegroundColor Gray
    Write-Host "    2. Ensure Russian is selected: Settings -> Options -> Language -> Russian." -ForegroundColor Gray
    Write-Host "    3. To restore stock vMix ru.txt: .\install.ps1 -Uninstall" -ForegroundColor DarkGray
    Write-Host ""

    $running = Get-Process -Name "vMix64", "vMix" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Warn "vMix is currently running - restart it to apply the new translation."
    }
} finally {
    if (Test-Path -LiteralPath $StageDir) {
        Remove-Item -LiteralPath $StageDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
