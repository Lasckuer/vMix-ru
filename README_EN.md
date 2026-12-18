<div align="center">

<img src="./assets/logo.svg" width="96" height="96" alt="vMix RU Logo" />

# vMix RU

**Broadcast-grade Russian localization for vMix 28**

[**🇷🇺 Русский**](./README.md) · **🇬🇧 English**

Accurate live-production terminology · 1,254 verified lines · 897 machine-translation fixes · 1-command install · Safe factory backup & rollback

<p>
  <a href="https://github.com/Lasckuer/vMix-ru/releases"><img src="https://img.shields.io/github/v/release/Lasckuer/vMix-ru?label=release&style=flat-square&color=EF4444&labelColor=0B0E14" alt="Release" /></a>
  <a href="https://github.com/Lasckuer/vMix-ru/stargazers"><img src="https://img.shields.io/github/stars/Lasckuer/vMix-ru?style=flat-square&color=F59E0B&labelColor=0B0E14" alt="GitHub Stars" /></a>
  <a href="https://github.com/Lasckuer/vMix-ru/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Lasckuer/vMix-ru/ci.yml?style=flat-square&label=validate&labelColor=0B0E14" alt="CI Validation" /></a>
  <img src="https://img.shields.io/badge/vMix-28-10B981?style=flat-square&labelColor=0B0E14" alt="vMix 28" />
  <img src="https://img.shields.io/badge/dependencies-0-38BDF8?style=flat-square&labelColor=0B0E14" alt="Zero Dependencies" />
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-10B981?style=flat-square&labelColor=0B0E14" alt="MIT License" /></a>
</p>

<br />

<img src="./assets/banner.svg" width="100%" alt="vMix RU for vMix 28 — Before vs After comparison" />

</div>

---

## Why vMix RU?

The official `ru.txt` shipped with vMix was originally generated via machine translation, leading to confusing live-production UI labels (*Bus Mixer → «Автобусный миксер»*, *T-Bar → «Тавровая сталь»*, *Activators → «Возбудители»*, *Close → «Близко»*, *Luma Key → «Укус ключевых»*, and all 40 `{newline}` tokens stripped from error dialogs).

**vMix RU** replaces the stock `languages\ru.txt` using vMix's native localization system — **zero binary patching, zero dependencies, zero risk to your broadcast setup**:

- **1,254 / 1,254** vMix 28 lines audited and verified (**897** rewritten, **357** accurate lines kept).
- **Consistent broadcast terminology** — natural Russian phrasing while preserving standard live-production terms (`FTB`, `T-Bar`, `QuickPlay`, `Instant Replay`, `MultiCorder`, `MultiView`, `NDI`, `SRT`, `PTZ`, `Tally`, `Stinger`, `Zoom`, `SOLO`, `PFL`).
- **Strict CI validation** (`scripts/validate.mjs`) — guarantees UTF-8 BOM, CRLF, 3 tab columns, all 40 `{newline}` breaks, 24 URLs, and `&` accelerators.
- **Zero-dependency installer** (`install.ps1` / `install.bat`) — auto-detects vMix, elevates via UAC, verifies `SHA256SUMS.txt`, backs up `ru.original.bak`, checks live integrity (`-Status`), and rolls back cleanly (`-Uninstall`).

---

## Quick Install (Windows 10 / 11)

**1-command PowerShell install (with SHA-256 verification):**
```powershell
irm https://github.com/Lasckuer/vMix-ru/releases/latest/download/install.ps1 | iex
```

Or download `install.bat`, `install.ps1`, and `ru.txt` from [**Releases**](https://github.com/Lasckuer/vMix-ru/releases/latest) and double-click **`install.bat`**.

Then restart **vMix** and ensure **Settings → Options → Language** is set to **Russian**.

---

## CLI Options

```powershell
.\install.ps1                          # Install or re-apply after a vMix update
.\install.ps1 -Status                  # Verify installation & SHA-256 integrity
.\install.ps1 -Uninstall               # Restore factory ru.original.bak
.\install.ps1 -VmixDir "D:\vMix"       # Specify a custom vMix installation folder
.\install.ps1 -Tag v1.0.0              # Pin a specific GitHub Release tag
.\install.ps1 -Local                   # Offline install from local languages/ru.txt
```

---

## Maintainer Tools

```bash
node scripts/validate.mjs                        # Validate languages/ru.txt
node scripts/sync-update.mjs path/to/new/en.txt  # Preview merge for future vMix updates
```

---

*Independent open-source project under the [MIT License](./LICENSE), not affiliated with StudioCoast Pty Ltd.*
