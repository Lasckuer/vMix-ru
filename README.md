<div align="center">

<img src="./assets/logo.svg" width="96" height="96" alt="vMix RU Logo" />

# vMix RU

**Профессиональная русская локализация для vMix 28**

**🇷🇺 Русский** · [**🇬🇧 English**](./README_EN.md)

Эфирная терминология без машинного бреда · 1 254 проверенные строки · 897 исправлений · Установка в 1 команду · Автобэкап и чистый откат

<p>
  <a href="https://github.com/Lasckuer/vMix-ru/releases"><img src="https://img.shields.io/github/v/release/Lasckuer/vMix-ru?label=release&style=flat-square&color=EF4444&labelColor=0B0E14" alt="Release" /></a>
  <a href="https://github.com/Lasckuer/vMix-ru/stargazers"><img src="https://img.shields.io/github/stars/Lasckuer/vMix-ru?style=flat-square&color=F59E0B&labelColor=0B0E14" alt="GitHub Stars" /></a>
  <a href="https://github.com/Lasckuer/vMix-ru/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Lasckuer/vMix-ru/ci.yml?style=flat-square&label=validate&labelColor=0B0E14" alt="CI Validation" /></a>
  <img src="https://img.shields.io/badge/vMix-28-10B981?style=flat-square&labelColor=0B0E14" alt="vMix 28" />
  <img src="https://img.shields.io/badge/dependencies-0-38BDF8?style=flat-square&labelColor=0B0E14" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-64748B?style=flat-square&labelColor=0B0E14" alt="Windows 10 / 11" />
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-10B981?style=flat-square&labelColor=0B0E14" alt="MIT License" /></a>
</p>

[**Быстрая установка**](#-быстрая-установка) · [**Было → Стало**](#-было--стало-примеры-исправлений) · [**Эфирный глоссарий**](./GLOSSARY.md) · [**Безопасность**](#-безопасность-и-принцип-работы) · [**Обновление vMix**](#-обновление-и-откат) · [**Changelog**](./CHANGELOG.md) · [**Предложить правку**](https://github.com/Lasckuer/vMix-ru/issues)

<br />

<img src="./assets/banner.svg" width="100%" alt="vMix RU для vMix 28 — сравнение официального машинного перевода и вычитанной эфирной локализации" />

<sub><i>Официальный <code>ru.txt</code> в vMix изначально переведён Google Translate — от «Автобусного миксера» и «Тавровой стали» до «Укуса ключевых». <b>vMix RU</b> полностью перерабатывает перевод с сохранением профессиональной эфирной терминологии.</i></sub>

</div>

<br />

| Покрытие vMix 28 | Исправления и чистота | Установка | Надёжность и откат |
| :---: | :---: | :---: | :---: |
| **1 254 строки**<br><sub>Весь штатный словарь `ru.txt`</sub> | **897 строк исправлено**<br><sub>+40 переносов `{newline}`, 0 опечаток</sub> | **0 зависимостей**<br><sub>1 команда PowerShell или `install.bat`</sub> | **SHA-256 + автобэкап**<br><sub>Штатный файл · откат в 1 клик</sub> |

---

> [!TIP]
> **Удобно работать с нормальным переводом?** Поставьте ⭐ **Star** репозиторию — это помогает другим видеоинженерам и режиссёрам трансляций найти проект!  
> Нашли неточный термин или опечатку? Создайте [Issue с правкой перевода](https://github.com/Lasckuer/vMix-ru/issues/new?template=translation-fix.md) — поправим и выпустим обновление.

---

## ⚡ Быстрая установка

> **Требования:** Windows 10 / 11 и установленный **vMix 28**. Никаких Node.js, Python или сторонних утилит не требуется.  
> Установщик сам находит папку vMix, запрашивает права администратора (UAC), проверяет **`SHA256SUMS.txt`** релиза и сохраняет заводской бэкап `ru.original.bak`.

### Способ 1 · В 1 команду (Windows PowerShell)

```powershell
irm https://github.com/Lasckuer/vMix-ru/releases/latest/download/install.ps1 | iex
```

### Способ 2 · Интерактивный установщик (двойной клик)

1. Скачайте архив репозитория или файлы `install.bat`, `install.ps1` и `ru.txt` со страницы [**Releases**](https://github.com/Lasckuer/vMix-ru/releases/latest).
2. Запустите **`install.bat`** и выберите пункт **`[1] Установить / обновить русификатор vMix RU`**.

### Способ 3 · Вручную

1. Откройте папку установки vMix (по умолчанию `C:\Program Files (x86)\vMix\languages\`).
2. Сделайте резервную копию исходного файла `ru.txt` (например, переименуйте в `ru.original.bak`).
3. Скопируйте файл [`languages/ru.txt`](./languages/ru.txt) в папку `languages\`.

### После установки

1. Перезапустите **vMix** (если программа была открыта).
2. Откройте **Настройки (Settings) → Опции (Options) → Язык (Language)** и выберите **Russian**.

---

## 🔍 Было → Стало (примеры исправлений)

В официальном `ru.txt` из vMix 28 мы оставили **357** корректных строк и переработали **897** (71,5% всего словаря), вернув понятный русский язык и профессиональные термины видеопроизводства:

| Раздел / Ключ | Оригинал (EN) | Официальный `ru.txt` | **vMix RU** |
| :--- | :--- | :--- | :--- |
| Главный пульт | `Cut` / `Fade` / `Wipe` / `Slide` | Вырезать / Выцветать / Вытирать / Скользить | **Склейка / Наплыв / Шторка / Сдвиг** |
| Главный пульт | `Quick Play` / `Add Input` | Быстрая игра / Добавить входного | **QuickPlay / Добавить вход** |
| Аудиомикшер | `Bus Mixer` | Автобусный миксер | **Микшер шин** |
| Аудиомикшер | `Gain` / `Gain 2` / `Device Volume` | Получать / Прибыль 2 / Объем устройства | **Усиление (Gain) / Усиление 2 / Громкость устройства** |
| Аудиомикшер | `Close` / `SOLO` | Близко / ТОЛЬКО | **Закрыть / SOLO** |
| Выбор входа | `Stream / SRT` / `Zoom` / `Title` | Стрим / СТО / Увеличить / Заголовок | **Стрим / SRT / Zoom / Титры** |
| Короткие вкладки | `Cap` / `Desk` / `Virt` / `Strm` / `Del` | Крышка / Стол / Уважаемый / Крутой / *(пусто)* | **Кам / Экр / Вирт / Стрм / Зад** |
| Настройки входа | `Luma Key` / `Sat` / `Effects` | Укус ключевых / Сидел / Последствия | **Люмакей (Luma Key) / Насыщ. / Эффекты** |
| Настройки vMix | `T-Bar` / `Activators` / `Shortcuts` | Тавровая сталь / Возбудители / Ярлыки | **T-Bar / Активаторы / Шорткаты** |
| Настройки vMix | `MIDI` / `NDI OFF` / `Live` | ДЕНЬ / С Off / Жить | **MIDI / NDI ВЫКЛ / Эфир (Live)** |
| Диалоги ошибок | `Width must be a number.` | Ширина должна быть рядом. | **Ширина должна быть числом.** |
| Диалоги ошибок | `{newline}` в 23 сообщениях | *Все 40 переносов были удалены* | **Все 40 `{newline}` полностью восстановлены** |

> Полная таблица принятых терминов и правил перевода доступна в [**GLOSSARY.md**](./GLOSSARY.md).

---

## 🔒 Безопасность и принцип работы

| Критерий | Как работает **vMix RU** |
| :--- | :--- |
| **Модификация `.exe` / `.dll`** | ✅ **Не выполняется** — используется только официальный текстовый файл `languages\ru.txt` |
| **Цифровая подпись и лицензия vMix** | ✅ **Полностью нетронуты** — никакой реакции антивирусов и конфликтов с активацией |
| **Зависимости и фоновые процессы** | ✅ **0 зависимостей, 0 фоновых служб** — чистый PowerShell + текстовый словарь |
| **Целостность релиза** | ✅ **Проверка `SHA256SUMS.txt`** перед копированием в папку vMix |
| **Резервная копия и откат** | ✅ Оригинал сохраняется в `languages\ru.original.bak` и восстанавливается одной командой |

> [!NOTE]
> **О границах локализации vMix:** файл `languages\ru.txt` переводит все строки, которые сами разработчики vMix вынесли в систему локализации (~90% интерфейса, окна настроек, ошибки и подсказки). Отдельные системные элементы, зашитые прямо в код vMix, остаются на английском — мы намеренно не патчим бинарники программы ради 100% стабильности в эфире.

---

## 🔄 Обновление и откат

Установщик vMix при официальном обновлении программы перезаписывает стандартный `ru.txt`. Восстановить **vMix RU** можно за пару секунд:

<details>
<summary><b>📌 Все команды <code>install.ps1</code> (статус, откат, нестандартный путь, конкретный релиз)</b></summary>

| Задача | Команда |
| :--- | :--- |
| Проверить статус и целостность `ru.txt` | `.\install.ps1 -Status` |
| Установить / повторно накатить после обновления vMix | `.\install.ps1` |
| Указать нестандартную папку установки vMix | `.\install.ps1 -VmixDir "D:\Programs\vMix"` |
| Установить конкретную версию релиза | `.\install.ps1 -Tag v1.0.0` |
| Офлайн-установка из локальной папки репозитория | `.\install.ps1 -Local` |
| Полный откат к заводскому `ru.txt` vMix | `.\install.ps1 -Uninstall` |

</details>

---

<details>
<summary><b>🛠️ Структура проекта и инструменты для контрибьюторов</b></summary>

```text
vMix-ru/
├── .github/workflows/
│   ├── ci.yml                # Валидация languages/ru.txt и синтаксиса install.ps1
│   └── release.yml           # Автосборка GitHub Release с SHA256SUMS.txt
├── assets/
│   ├── logo.svg              # Фирменный логотип vMix RU (PGM/PRV Tally стиль)
│   └── banner.svg            # Превью-карточка «Было → Стало»
├── languages/
│   └── ru.txt                # Готовый файл локализации vMix 28 (UTF-8 BOM + CRLF, 1 254 строки)
├── scripts/
│   ├── validate.mjs          # Строгий линтер/валидатор (BOM, CRLF, табы, {newline}, URL, стоп-слова)
│   └── sync-update.mjs       # Утилита переноса перевода на будущие версии vMix (vMix 29+)
├── install.ps1               # PowerShell-установщик (SHA-256, автопоиск vMix, UAC, бэкап, откат)
├── install.bat               # Интерактивное меню установки в 1 клик для Windows
├── GLOSSARY.md               # Эфирный глоссарий и правила перевода
├── CHANGELOG.md              # История версий
├── CONTRIBUTING.md           # Руководство по правкам и обновлению под новые версии vMix
├── SECURITY.md               # Модель безопасности и целостности
└── LICENSE                   # MIT License
```

### Команды для разработки (требуется Node.js 18+)

```bash
# Проверить целостность languages/ru.txt (UTF-8 BOM, CRLF, {newline}, URL, стоп-слова)
node scripts/validate.mjs

# Подготовить слияние с новым файлом из будущей версии vMix (dry-run)
node scripts/sync-update.mjs path/to/new/en.txt

# Записать объединённый файл в languages/ru.txt
node scripts/sync-update.mjs path/to/new/en.txt --write
```

</details>

---

## 💬 Поддержка и благодарности

- ⭐ **Если vMix RU сделал работу за пультом комфортнее — поставьте звёздочку проекту!**
- 🛠️ **Нашли неточность или хотите улучшить перевод?** Пишите в [**GitHub Issues**](https://github.com/Lasckuer/vMix-ru/issues) или присылайте Pull Request (см. [`CONTRIBUTING.md`](./CONTRIBUTING.md)).
- ⚖️ *Независимый open-source проект (MIT), не аффилирован со StudioCoast Pty Ltd. Упоминания vMix используются исключительно для обозначения совместимости.*
- 📄 История релизов: [**CHANGELOG.md**](./CHANGELOG.md) · Глоссарий: [**GLOSSARY.md**](./GLOSSARY.md) · Лицензия: [**MIT**](./LICENSE)
