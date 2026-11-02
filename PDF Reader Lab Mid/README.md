# PDF Reader 057 — Emerald Atelier Editorial PDF Studio

**Student:** Samiya (`FA24-BCS-057`, Section B)  
**Course:** CSC303 — Mobile Application Development (Lab Mid-Term Project)  
**Instructor:** Muhammad Abrar Saddique  
**Package ID:** `com.samiya057.pdf_reader_057`  
**State Management:** Provider (`ChangeNotifierProvider` + `MultiProvider`)  
**Persistence Engine:** Relational SQLite (`sqflite` + `sqflite_common_ffi` unit-test engine + Web JSON fallback)

---

## Visual Identity & Design System

**PDF Reader 057** is crafted with an **Elegant Light Editorial & Academic Productivity** aesthetic inspired by modern research folios and botanical stationery:

| Token | Hex | Role |
| :--- | :--- | :--- |
| **Primary Botanical** | `#047857` | Rich Emerald Green primary buttons, active indicators, and editorial accents |
| **Secondary Accent** | `#0F766E` | Deep Teal action chips, habit ring progress, and secondary badges |
| **Paper Canvas** | `#F8FAFC` | Soft Alabaster-White distraction-free background |
| **Folio Surface** | `#FFFFFF` | Pure White elevated manuscript cards with `#E2E8F0` borders |
| **Mint Highlight** | `#D1FAE5` | Light Mint pill highlights, active navigation pills, and callout ribbons |
| **Ink Typography** | `#1E293B` / `#64748B` | Deep Slate editorial headings with muted cool-slate captions |

---

## Live Application Screenshots

| Editorial Greeting & Stats Dashboard | My Files Shelf & Category Pills | Clean Light Manuscript Reader |
| :---: | :---: | :---: |
| ![Editorial Dashboard](Screenshots/01_editorial_dashboard.png) | ![My Files Shelf](Screenshots/02_my_files_shelf.png) | ![Light Editorial Reader](Screenshots/03_light_editorial_reader.png) |

| Mint Markup Ribbon & Margin Notes | Manuscript Text Search & Stepper | Collections Folio & Page Pins |
| :---: | :---: | :---: |
| ![Mint Markup Ribbon](Screenshots/04_mint_markup_ribbon.png) | ![Manuscript Search](Screenshots/05_manuscript_search.png) | ![Collections & Pins](Screenshots/06_collections_and_pins.png) |

| Emerald Lens Document Scanner | PageSnap PNG/JPG Image Studio | Profile, Reading Habit & Exports |
| :---: | :---: | :---: |
| ![Emerald Lens Scanner](Screenshots/07_emerald_lens_scanner.png) | ![PageSnap Studio](Screenshots/08_pagesnap_png_jpg_studio.png) | ![Profile & Exports](Screenshots/09_profile_chimes_exports.png) |

---

## Core Capabilities & Functionalities

### 1. Manuscript Import & Curated Organization
- Native single and multi-PDF import (`FilePicker.pickFiles`) from local storage or Downloads with PDF signature validation (`%PDF-`) and friendly error recovery.
- Pre-populated on first run with **4 multi-page searchable academic folios** (`Mobile UI Typography`, `Distributed Cloud Notes`, `Botanical Field Guide`, `Algorithm Complexity Cheat-Sheet`) built via `syncfusion_flutter_pdf`.
- Complete document actions: **Rename & Abstract Edit**, **Duplicate Copy**, **Assign to Collection**, **Favorite Star**, **Delete with Confirmation**, **Detailed Folio Inspector**, and **Native Share** (`share_plus`).
- **Shelf List & Folio Grid** layouts, **Category Filter Pills**, **4 Sort Criteria** (`Recent`, `Title A–Z`, `Modified Date`, `File Size`), and instant search bar.

### 2. Clean Light PDF Reading & Search Experience
- Crisp multi-page vector PDF rendering via `pdfrx` (`PdfViewer.data`) supporting continuous vertical scroll and side-by-side horizontal page turns.
- **Paper Tone Modes** (`Daylight Paper`, `Warm Sepia`, `Evening Slate`), **Comfort Brightness Slider**, Pinch-to-Zoom, **Fit Width / Fit Page**, ** Distraction-Free Full-Screen**, **Thumbnail Strip Sheet**, **Scrubber Slider**, and **Jump-to-Page Modal**.
- Persists reading progress (`resume_page`) in SQLite to seamlessly resume where the reader left off, while updating the **Daily Reading Activity Ring**.
- **In-Manuscript Text Search** (`PdfTextSearcher`) with live match badges, Prev/Next navigation, clear button, and automatic scanned-PDF (no extractable text) notice.

### 3. Editorial Markup & Non-Destructive Save-As-Copy
- **Mint Markup Ribbon**: **Highlighter**, **Underline**, **Strike-through**, **Freehand Ink Pen**, **Margin Sticky Notes**, **5 Botanical Ink Colors**, and **Stroke Eraser**.
- **Export Annotated Copy**: Embeds all highlights, ink paths, and margin notes into a new standalone `.pdf` file via `syncfusion_flutter_pdf` without altering the original manuscript.

### 4. Studio Utilities (CSC303 Lab-Mid Rubric)
- **Emerald Lens Scanner**: Capture physical pages via Camera/Gallery (`image_picker`) or load sample seminar handouts, apply **4 Trim Presets** and **4 Document Filters** (`Natural`, ` crisp Ink`, `Monochrome Scan`, `Archival Contrast`), rotate 90°, and save directly as a multi-page `.pdf` in the shelf.
- **PageSnap PNG/JPG Converter**: Render single pages or full manuscripts into **PNG** or **JPG** image cards (`page.render` + `image`) with resolution/size badges and one-tap sharing.
- **Portfolio CSV, PDF & Email Dispatcher**: Export reading logs, collections, and pinned pages to `.csv`, a formatted `.pdf` Reading Portfolio report, or `mailto:` email summary.
- **Profile & Gentle Chimes**: Configure daily reading minute goals, notification chimes (`Emerald Bell`, `Morning Dew`, `Paper Flip`, `Muted`), Roman Urdu / English labels, default zoom, orientation lock, cache cleanup, and full preference reset.

---

## Architecture & Relational SQLite Design

```text
lib/
├── constants/      # Emerald/Teal/Mint color tokens, categories, chime definitions
├── models/         # ManuscriptEntity, FolioPin057, SheetMarkup057, CollectionFolio057
├── providers/      # Provider ChangeNotifiers (AtelierCatalogController, AtelierPrefsController)
├── repositories/   # ManuscriptRepository coordinating SQLite & PDF processing
├── screens/        # 8 distinct screens (Dashboard, My Files, Reader, Collections, Scanner, PageSnap, Profile)
├── services/       # AtelierDbEngine (6 SQLite tables), DocumentProcessor057, AtelierExportDispatcher
├── theme/          # Material 3 Light Editorial ThemeData
├── utils/          # Date/size formatters & conditional IO/Web file bridge
└── widgets/        # EditorialManuscriptTile, SheetMarkupLayer, AtelierModals057
```

**Relational SQLite Database (`atelier_folio_057.db` — 6 Tables):**
1. `manuscript_catalog` — Title, file URI, byte length, total sheets, collection ID, star status, resume sheet, abstract note.
2. `folio_collections` — Curated thematic collections with icon code and color hex.
3. `folio_page_pins` — Bookmarked page pins with custom reader labels (`ON DELETE CASCADE`).
4. `sheet_markups` — Vector ink coordinates, markup style, color value, and margin note text.
5. `reading_activity_log` — Session timestamps and minutes read for the Dashboard Activity Ring.
6. `studio_settings` — Persisted paper theme, zoom factor, chime tone, language, and daily reading goal.

---

## Setup, Testing & Build Guide

### Prerequisites
- Flutter SDK `>=3.24.0` (Dart `>=3.5.0`)
- Android Studio / Android SDK (for APK builds) or Chrome (for Web builds)

### Run & Test Locally
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Build Release APK (Android)
```bash
flutter build apk --release
```
*(Output APK: `build/app/outputs/flutter-apk/app-release.apk`)*
