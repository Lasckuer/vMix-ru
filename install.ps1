<#
.SYNOPSIS
    Safe, zero-dependency Russian localization installer for vMix 28 (vMix RU).
    Supports both 1-command online install (with SHA-256 verification from GitHub Releases)
    and offline local installation, automatic UAC elevation, factory backup, status check, and clean rollback.

.EXAMPLE
    irm https://github.com/Lasckuer/vMix-ru/releases/latest/download/install.ps1 | iex

.EXAMPLE
    .\install.ps1

.EXAMPLE
    .\install.ps1 -Status

.EXAMPLE
    .\install.ps1 -Uninstall

.EXAMPLE
    .\install.ps1 -VmixDir "D:\Programs\vMix" -Tag v1.0.0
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
    Write-Host "   vMix RU — Русская локализация для vMix 28" -ForegroundColor White
    Write-Host "   https://github.com/$Repo" -ForegroundColor DarkGray
    Write-Host "  ======================================================" -ForegroundColor DarkRed
    Write-Host ""
}

function Write-Info([string]$Msg) { Write-Host "[vMix-ru] $Msg" -ForegroundColor Cyan }
function Write-Ok([string]$Msg)   { Write-Host "[vMix-ru] $Msg" -ForegroundColor Green }
function Write-Warn([string]$Msg) { Write-Host "[vMix-ru] $Msg" -ForegroundColor Yellow }
function Write-Err([string]$Msg)  { Write-Host "[vMix-ru] $Msg" -ForegroundColor Red }

function Test-IsAdmin {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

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
    return "не определена"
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
    [System.IO.File]::WriteAllText($tempScript, $ActionCode, (New-Object System.Text.UTF8Encoding($true)))
    try {
        Write-Info "Запрашиваем права администратора (UAC) для записи в папку vMix..."
        $proc = Start-Process -FilePath "powershell.exe" `
            -ArgumentList @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$tempScript`"") `
            -Verb RunAs -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            throw "Повышенный процесс завершился с кодом $($proc.ExitCode)."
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

    Write-Host "  Папка vMix:        $Dir" -ForegroundColor White
    Write-Host "  Версия vMix:       $vmixVer" -ForegroundColor White
    Write-Host "  Файл ru.txt:       $(if (Test-Path -LiteralPath $ruPath) { 'найден' } else { 'отсутствует' })" -ForegroundColor White
    Write-Host "  Заводской бэкап:   $(if (Test-Path -LiteralPath $bakPath) { 'сохранён (ru.original.bak)' } else { 'нет' })" -ForegroundColor White

    if (Test-Path -LiteralPath $metaPath) {
        try {
            $meta = Get-Content -LiteralPath $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $liveHash = if (Test-Path -LiteralPath $ruPath) { Get-Sha256 $ruPath } else { "" }
            if ($liveHash -eq $meta.installedSha256) {
                Write-Ok "Статус: vMix RU $($meta.version) установлен и активен (SHA-256 совпадает)."
            } else {
                Write-Warn "Статус: файл ru.txt был изменён (возможно, после обновления vMix). Запустите установщик повторно."
            }
            Write-Host "  Установлен:        $($meta.installedAt)" -ForegroundColor DarkGray
            Write-Host "  SHA-256 ru.txt:    $liveHash" -ForegroundColor DarkGray
        } catch {
            Write-Warn "Не удалось прочитать метаданные .vmix-ru.json."
        }
    } else {
        Write-Warn "Статус: vMix RU ещё не установлен (используется стандартный файл vMix)."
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
        Write-Info "Сохраняем заводской бэкап оригинала → ru.original.bak"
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
        Write-Warn "Заводской бэкап ru.original.bak не найден в $langDir. Откатывать нечего."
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

    Write-Ok "Оригинальный файл ru.txt успешно восстановлен из бэкапа!"
}

# ======================== MAIN ========================

Write-Banner

$DetectedDir = Find-VmixDirectory $VmixDir
if (-not $DetectedDir) {
    Write-Err "Не удалось автоматически найти установленный vMix."
    Write-Host "  Укажите путь вручную: .\install.ps1 -VmixDir `"D:\Путь\к\vMix`"" -ForegroundColor Yellow
    exit 1
}

$VmixVer = Get-VmixVersion $DetectedDir
Write-Info "Найден vMix: $DetectedDir (версия: $VmixVer)"

if ($Status) {
    Show-InstallStatus $DetectedDir
    exit 0
}

if ($Uninstall) {
    Restore-Original $DetectedDir
    $running = Get-Process -Name "vMix64", "vMix" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Warn "vMix сейчас запущен — перезапустите программу, чтобы вернуть стандартный перевод."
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
            throw "Локальный файл languages\ru.txt не найден рядом со скриптом."
        }
        Write-Info "Используем локальный файл локализации: $LocalCandidate"
        $SourceRuFile = $LocalCandidate
        $VersionLabel = "local"
    } else {
        # Remote immutable GitHub Release + SHA256SUMS.txt verification
        if ($Tag -eq "latest" -or [string]::IsNullOrWhiteSpace($Tag)) {
            Write-Info "Получаем последний релиз $Repo..."
            $releaseMeta = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $Headers
            $ReleaseTag = [string]$releaseMeta.tag_name
        } else {
            $ReleaseTag = $Tag.Trim()
        }

        if ($ReleaseTag -notmatch '^v\d+\.\d+\.\d+([.-][0-9A-Za-z.-]+)?$') {
            throw "Некорректный формат тега релиза: '$ReleaseTag'"
        }

        Write-Info "Выбран релиз: $ReleaseTag"
        $ReleaseBase = "https://github.com/$Repo/releases/download/$ReleaseTag"
        $SumsPath    = Join-Path $StageDir "SHA256SUMS.txt"
        $RuStagePath = Join-Path $StageDir "ru.txt"

        Write-Info "Скачиваем ru.txt и SHA256SUMS.txt..."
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
            throw "В SHA256SUMS.txt отсутствует контрольная сумма для ru.txt — установка прервана."
        }

        $actualHash = Get-Sha256 $RuStagePath
        $expectedHash = $ExpectedHashes["ru.txt"]
        if ($actualHash -ne $expectedHash) {
            throw "Ошибка SHA-256 для ru.txt! Ожидалось: $expectedHash, получено: $actualHash"
        }
        Write-Ok "Контрольная сумма SHA-256 подтверждена: $actualHash"

        $SourceRuFile = $RuStagePath
        $VersionLabel = $ReleaseTag
    }

    # Quick sanity check before writing (UTF-8 BOM + tabs)
    $bytes = [System.IO.File]::ReadAllBytes($SourceRuFile)
    if ($bytes.Length -lt 50000 -or $bytes[0] -ne 0xEF -or $bytes[1] -ne 0xBB -or $bytes[2] -ne 0xBF) {
        throw "Проверка целостности ru.txt не пройдена (ожидается UTF-8 с BOM)."
    }

    Write-Info "Устанавливаем русскую локализацию в $DetectedDir\languages\ru.txt..."
    Apply-Localization -Dir $DetectedDir -SourceRuFile $SourceRuFile -VersionLabel $VersionLabel

    Write-Ok "Готово! Локализация vMix RU ($VersionLabel) успешно установлена."
    Write-Host ""
    Write-Host "  Дальнейшие шаги:" -ForegroundColor White
    Write-Host "    1. Перезапустите vMix (если программа сейчас открыта)." -ForegroundColor Gray
    Write-Host "    2. Убедитесь, что выбран русский язык: Настройки (Settings) -> Опции (Options) -> Язык -> Russian." -ForegroundColor Gray
    Write-Host "    3. Для отката к заводскому переводу: .\install.ps1 -Uninstall" -ForegroundColor DarkGray
    Write-Host ""

    $running = Get-Process -Name "vMix64", "vMix" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Warn "Обнаружен запущенный процесс vMix — перезапустите его для применения нового перевода."
    }
} finally {
    if (Test-Path -LiteralPath $StageDir) {
        Remove-Item -LiteralPath $StageDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
