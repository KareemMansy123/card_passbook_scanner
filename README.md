# Card & Passbook Scanner

A Flutter app that scans credit/debit cards and bank passbooks, then extracts
structured data (PAN, expiry, holder, account number, IFSC, bank name) using
on-device OCR plus **manually-written parsing algorithms** — no parsing
libraries, no cloud calls.

Built for the Mid-Level Flutter Developer assignment.

---

## Run

```bash
flutter pub get
flutter run          # Android device or emulator (mandatory target)
```

Minimum: Flutter 3.35, Dart 3.9, Android `minSdk 21` (ML Kit constraint).
iOS works too — `Podfile` is platform `15.5`, `Profile.xcconfig` is wired,
camera + photos permission strings are present.

### Run tests

```bash
flutter test
# 64 tests, all passing
```

### Lint

```bash
flutter analyze
# No issues found!
```

---

## Architecture

Strict **Clean Architecture** per feature (`data` / `domain` / `presentation`):

```
lib/
├── core/
│   ├── di/                       # get_it service locator
│   ├── error_handler/            # App-wide error sink (see "Error handling")
│   ├── errors/                   # Failure types (Either<Failure, T>)
│   ├── services/
│   │   ├── ocr_service.dart                # ML Kit wrapper behind interface
│   │   ├── image_cropper_service.dart      # ScannerFrame → photo-pixel crop (isolate)
│   │   └── image_preprocessor_service.dart # Grayscale + contrast + sharpen (isolate)
│   ├── storage/                  # Encrypted Hive scan history + key provider
│   ├── theme/                    # Single source of truth: colors, type, spacing, durations
│   └── utils/                    # TextNormalizer (OCR digit-glyph repair)
├── features/
│   ├── card_scanner/
│   │   ├── data/
│   │   │   ├── datasources/      # CardOcrDataSource (preprocess → OCR → fallback)
│   │   │   └── repositories/     # CardScannerRepositoryImpl
│   │   ├── domain/
│   │   │   ├── entities/         # CardDetails (immutable, equatable, no rawText)
│   │   │   ├── parsers/          # CardParser (manual)
│   │   │   ├── repositories/     # abstract CardScannerRepository
│   │   │   ├── usecases/         # ScanCardUseCase
│   │   │   └── validators/       # LuhnValidator (manual)
│   │   └── presentation/
│   │       ├── bloc/             # CardScannerBloc + events + state
│   │       ├── pages/            # camera + result
│   │       └── widgets/          # CardPreview hero with sheen sweep
│   ├── passbook_scanner/         # mirror structure
│   └── home/                     # landing page + history list
├── shared/widgets/               # reusable PrimaryButton, InfoRow, ScannerFrame
└── main.dart
```

**Layering** is enforced top-down:
- `domain` — pure Dart, no Flutter / no plugins. Fully unit-testable.
- `data` — implements `domain` contracts, wraps SDKs (`OcrService`, Hive).
- `presentation` — depends on `domain` via `get_it`; BLoCs call use-cases.

**SOLID** in practice:
- **S**RP — `LuhnValidator`, `CardParser`, `PassbookParser`,
  `ImageCropperService`, `ImagePreprocessorService`, `OcrService`,
  `ScanHistoryRepository`, `EncryptionKeyProvider` each do one thing.
- **O**pen/closed — parsers take an injected `LuhnValidator`; OCR engine is
  pluggable through `OcrService`; preprocessing is its own abstract service.
- **L**SP — every interface has consistent contracts.
- **I**SP — small focused contracts (e.g. `OcrService` has just two methods).
- **D**IP — BLoCs depend on **use-cases**, not repositories; repositories
  depend on **abstract data sources**, not ML Kit / Hive directly.

---

## State management & DI

- **`flutter_bloc`** for state — `CardScannerBloc`, `PassbookScannerBloc`.
  States are explicit (`idle / processing / success / failure`) and
  Equatable-driven so rebuild churn is minimal.
- **`get_it`** as service locator. Wired in `core/di/injector.dart` in
  strict layer order: core services → domain pure logic → data sources →
  repositories → use-cases. Bootstrapped once from `main()`.
- **Memory-safe** — BLoCs are scoped to their pages via `BlocProvider`; OCR
  recogniser is closed on teardown.

---

## Image pipeline — capture → crop → preprocess → OCR

The OCR is only as good as the pixels you feed it. The pipeline:

1. **Camera capture** (`camera` plugin, `ResolutionPreset.high`).
2. **Crop to ScannerFrame** — `ImageCropperService` maps the on-screen frame
   rect to photo pixels using a *BoxFit.cover-aware* projection, bakes EXIF
   orientation, and crops. Runs on a background isolate via `compute` so a
   12 MP decode doesn't jank the UI. The crop math lives in
   `computeFrameRect(previewSize, aspectRatio)` and the page passes the same
   aspect-ratio constant to `ScannerFrame` and the crop — they can never
   drift.
3. **Preprocess for OCR** — `ImagePreprocessorService` runs (also on an
   isolate):
   - resize so the longer edge sits in a Goldilocks 1600px zone (upscale
     tiny crops, downscale huge ones)
   - grayscale (chroma is noise on embossed PANs)
   - **2nd/98th percentile contrast stretch** — robust to specular highlights
     and shadows that flat min/max stretching would distort
   - light unsharp mask for digit-edge clarity
4. **ML Kit Latin OCR** on the enhanced image. If it returns nothing, retry
   on the raw crop as a safety net — preprocessing is never strictly worse.
5. **Parse** via the manual `CardParser` / `PassbookParser`.

The cropper and preprocessor both **fall back to the original file** on any
internal failure, so OCR always gets *some* input.

---

## Design system — one source of truth

No widget inlines a hex value, magic spacing number, hardcoded duration, or
hardcoded radius. Everything lives in `core/theme/`:

| File | What it owns |
|------|-------------|
| `app_colors.dart` | All brand, neutral, status, gradient, scanner, glass, shimmer, sheen, decorative-blob, history-dot, stats-chip, empty-pulse colors |
| `app_typography.dart` | Inter for UI, JetBrains Mono for card / mono labels |
| `app_spacing.dart` | xxs/xs/sm/md/lg/xl/xxl/huge, radii, elevations, hero geometry, scanner geometry |
| `app_durations.dart` | Motion timings + curves: short/medium/long, scanLineCycle, cornerPulse, captureFlash, sheenSweep, heroSheenCycle, tileFloatCycle, emptyPulseCycle, waveWiggle, staggerStep |
| `app_theme.dart` | Material 3 theme assembled from the above |

A brand refresh is a one-file change.

---

## UI / animations

Multiple passes by a UI/UX agent. The end result aims for fintech-app polish
(Apple Wallet / Revolut feel) rather than generic Material.

### Home page
- **Cinematic hero** (300 px expanded → 64 px pinned) inside a
  `SliverPersistentHeader`.
- Three **decorative blurred blobs** behind the gradient, each with its own
  scroll-parallax multiplier — slight drift gives depth.
- **Waving 👋 emoji** (rotation animation, repeats 4× then stops).
- Staggered fade + slide reveals on title and tiles.
- **Live "N saved" glass chip** that cross-fades from the expanded hero into
  the pinned compact bar as you scroll.
- **`ScannerTile`** — gradient action card with press-scale, arrow-slide on
  press, ambient sheen sweep every 3.6 s, idle 3 s icon bob, and decorative
  concentric circles behind the icon.
- **Recent scans** — staggered 60 ms entrance, type-colored dot indicator
  (purple = card, accent = passbook), **swipe-to-delete** via `Dismissible`,
  "View all" link only when `history.length > 8`.
- **Empty state** — pulse ring around the icon, breathing scale + fade.

### Scanner pages (card + passbook)
- **CustomPaint vignette** instead of a flat scrim — true rounded-rect cutout.
- **Layered scan line** — 5-stop gradient core with ambient glow trails above
  and below, double box-shadow (brand accent + purple penumbra), animated
  top-to-bottom.
- **Pulsing corner ticks** — rounded caps, breathing 0.5 → 1.0 opacity.
- **Frosted-glass hint chip** with info icon and slide-in entrance.
- **Premium capture button** — gradient ring + white inner disc, press-scale
  micro-interaction.
- **Capture feedback** — `HapticFeedback.mediumImpact()` + white flash overlay
  that fades out.
- **Processing overlay** — pulsing card-shaped skeleton with `.shimmer()`
  sweep instead of just a spinner.
- Glass action buttons for flash / gallery with active-state colour shift.

### Result pages
- **Sheen sweep** across the card / passbook preview on entry.
- **EMV chip** drawn with `CustomPaint` contact lines for a realistic look.
- Staggered fade + slide on Luhn badge, info rows, image preview, Done button.
- **Soft Luhn-failed badge** using `AppColors.errorSoft` (no inline hex).

---

## Error handling — app-wide, never crashes to white

`core/error_handler/app_error_handler.dart` is a centralised sink that catches
**every** class of error a Flutter app can produce:

| Source | How it's caught |
|--------|----------------|
| Build / layout / paint | `FlutterError.onError` |
| Uncaught async / isolate work | `runZonedGuarded` (wraps `runApp`) |
| Platform channel / native | `PlatformDispatcher.instance.onError` |
| Bootstrap (Hive init, DI, orientation lock) | `try/catch` in `main()` → `_BootstrapFailureApp` |
| Widget that throws during build | `ErrorWidget.builder` → `_FriendlyErrorScreen` |

Important detail: `install()` (binding-free) is called *before*
`ensureInitialized()`, then `installBindingHandlers()` is called *after*.
This avoids a "Binding has not yet been initialized" race that would
otherwise white-screen the app on iOS.

Errors are recorded in a bounded in-memory ring (last 50) keyed by
`{timestamp, source, summary}` for a future in-app diagnostics screen.
Exception messages are **truncated** before logging to keep raw OCR text /
PAN fragments out of logs.

---

## Encrypted local storage

Scan history is stored in an **AES-256 encrypted Hive box**
(`scan_history_v1`). The 32-byte master key is generated on first launch
with `Random.secure()` and persisted in the OS keystore via
`flutter_secure_storage`.

**We do *not* persist the raw PAN** — only the masked form
(`XXXX XXXX XXXX 1234`). Same for account numbers. So even with the box
unlocked, no full payment-card data is on disk. The `CardDetails` entity
itself was reviewed for PAN leakage and the `rawText` field was deliberately
removed before the BLoC layer ever sees it.

---

## Core algorithms (all manual — no parsing libraries)

### 1. `LuhnValidator.isValid(String) → bool`

Pure Dart, hand-rolled. Strips spaces/dashes, rejects non-digit input,
enforces ISO/IEC 7812 length bounds (12–19), then walks the digits right
to left doubling every other digit.

### 2. `CardParser.parse(String) → CardDetails`

Pipeline:
1. Split raw OCR text into trimmed lines.
2. Collect digit-ish runs of 12–19 chars; normalize per-run letter→digit
   confusions (`O→0`, `I→1`, `B→8`, `S→5`, `G→6`, …) **without** touching
   the rest of the line so names stay intact. Handles upper *and* lower
   case OCR misreads.
3. Pick the first **Luhn-valid** candidate. **Conservative fallback** when
   no candidate passes Luhn: require *both* a known BIN prefix *and* a
   canonical length (13, 15, 16 or 19), then rank by proximity to 16
   digits. If nothing matches → return `null`, **not** a guess. A
   confidently wrong number is worse than a missing one.
4. Match expiry with a separator-required regex `MM[/-.]YY(YY)?`, plus a
   tight `MMYY` form *only* on lines that mention `EXP`/`VALID`/`THRU`
   or that are exactly 4 digits. Picks the latest plausible year, so
   `MEMBER SINCE 03/15` never wins over `EXP 11/28`.
5. Holder name from an uppercase / title-case 2–5-word line that isn't a
   bank/brand stopword **and** isn't *entirely* a label fragment (e.g.
   `MONTH YEAR`, `VALID THRU` are now rejected; `MONT YEAR` no longer
   slips through). Stopword list includes `VISA`, `MASTERCARD`,
   `PLATINUM`, `MONT`, `MONTH`, `YEAR`, `VALID`, `THRU`, `CARDHOLDER`,
   `AUTHORIZED`, `SIGNATURE`, `QNB`, `ALAHLI`, `CIB`, `NBE`,
   `PAYWAVE`, `PAYPASS`, …
6. Brand from BIN ranges (Visa, MC including 2-series, Amex, Discover,
   RuPay, Diners, JCB).

### 3. `PassbookParser.parse(String) → BankDetails`

1. **IFSC** detection: `[A-Z]{4}0[A-Z0-9]{6}`, tolerant of the common OCR
   misread where the 5th character `0` is read as letter `O`.
2. **Account number** detection by *scoring*:
   - Token must be 9–18 digits after numeric-token-only OCR normalization.
   - `+100` if a known keyword is on the same line (`A/C`, `ACCOUNT`,
     `ACC NO`, `ACCT NO`, `CUSTOMER ID`).
   - `+60` if a keyword is on the previous line.
   - `+length` (longer wins on ties).
   - `−50` for 10-digit mobile-like numbers (starts 6-9).
   - `−80` if the candidate is a substring of the detected IFSC suffix.
   - Highest score wins.
3. Name: explicit `NAME:` / `CUSTOMER NAME:` / `A/C HOLDER:` line wins,
   else a stopword-filtered uppercase fallback.
4. Bank name: any line containing the word `BANK`, cleaned.

**Why scoring (not "first match"):** real passbook OCR contains phone
numbers, dates, pincodes, customer IDs and IFSC branch codes all mixed
together. A score-based heuristic generalises better than a fragile
"second occurrence wins" rule and remains fully deterministic +
unit-testable.

---

## Edge cases handled

| Case | Where |
|------|-------|
| Blurry / partial scan with no PAN | `CardDetails.isEmpty` → friendly snack-bar |
| OCR `O`↔`0`, `I/l`↔`1`, `B`↔`8`, `S`↔`5` confusion | `TextNormalizer.digitize` (per-token only) |
| OCR garbage forming a "fake" 15-digit Visa | Conservative PAN fallback: known BIN + canonical length only |
| Label fragments masquerading as a name (`MONT YEAR`) | Label-only-line rejection in `_findHolderName` |
| Multiple numbers in passbook (phone, IFSC, account) | Score-based picker |
| Duplicate scans | `ScanHistoryRepository.isDuplicate(summary, within: 5 min)` |
| Missing fields | All entity getters are optional (`hasNumber`, `hasIfsc`, …) |
| Invalid month (e.g. `13/27`) | Regex restricts to `0[1-9]|1[0-2]` with separator |
| Camera unavailable / permission denied | Gallery fallback page + Settings deeplink |
| Card number masked in UI | `CardDetails.maskedNumber()` with brand-aware grouping (Amex 4-6-5) |
| Bootstrap failure (Hive, DI) | `_BootstrapFailureApp` instead of white screen |
| Widget build throws | `ErrorWidget.builder` → `_FriendlyErrorScreen` |
| Image rotated by EXIF | `bakeOrientation` in both cropper and preprocessor |

---

## Tests

```
64 tests, all passing
```

Coverage focuses on the *contract* of every parser, validator, and utility:

| File | Coverage |
|------|----------|
| `test/unit/validators/luhn_validator_test.dart` | Valid Visa/MC/Amex/Disc/JCB/Diners PANs, formatting tolerance, rejections (empty, non-digit, sub/super length, bad checksum), boundary lengths (12/13/19) |
| `test/unit/parsers/card_parser_test.dart` | Happy paths across Visa/MC/Amex, inconsistent spacing, expiry formats (`MM/YY`, `MM-YY`, `MMYY`, `MM/YYYY`), OCR misread repair, noise rejection, brand keyword filtering, label-fragment rejection, single-letter middle initials, invalid month rejection, masked-number formatting incl. Amex 4-6-5 |
| `test/unit/parsers/passbook_parser_test.dart` | SBI/HDFC/ICICI styles, multi-number disambiguation (phone vs account), IFSC misread repair (O↔0 in 5th position), no-IFSC case, holder-name heuristic, masking, single-letter middle initials |
| `test/unit/parsers/text_normalizer_test.dart` | OCR letter→digit map, line splitting |

Run them with `flutter test`.

---

## Libraries used

| Package | Why |
|---------|-----|
| `flutter_bloc`, `equatable` | State management |
| `get_it` | Dependency injection |
| `dartz` | `Either<Failure, T>` functional error handling at the boundary |
| `google_mlkit_text_recognition` | On-device OCR (Latin) |
| `camera`, `image_picker`, `permission_handler` | Capture / upload / runtime perms |
| `image` | Crop, resize, grayscale, contrast stretch, unsharp mask |
| `path_provider` | Temp-dir destination for cropped + preprocessed JPEGs |
| `hive`, `hive_flutter`, `flutter_secure_storage` | Encrypted local history |
| `google_fonts` | Inter + JetBrains Mono |
| `flutter_animate` | Declarative micro-animations + shimmer |

**Zero parsing libraries** — all extraction logic is in
`lib/features/*/domain/parsers/` and
`lib/features/card_scanner/domain/validators/luhn_validator.dart`.

---

## Assumptions

- Cards in scope are international + Indian + MENA (Visa, MC, Amex,
  Discover, RuPay, Diners, JCB). Other BINs default to `CardBrand.unknown`
  but still pass through Luhn validation.
- Account numbers fall in the 9–18 digit range — covers current Indian and
  most international layouts.
- Holder names are Latin-script (ML Kit Latin model). Other scripts would
  need a different recognizer.
- IFSC follows the RBI spec `AAAA0XXXXXX` (4 letters + `0` + 6 alnum).
- Currency, balance and transaction tables in passbooks are *not*
  extracted — only the identity fields named in the brief.

---

## What was skipped and why

- **Real-time on-stream OCR** (frame-by-frame). The current design takes a
  high-quality still, crops to the frame, preprocesses, and runs OCR on it
  — faster to ship, more reliable. Real-time would need an `ImageStream`
  pipeline with frame-consensus voting and back-pressure handling.
- **Localisation.** Strings are inline. Trivial to extract to ARB but
  outside the time budget.
- **Backend services / cloud sync.** Forbidden by the brief.
- **`build_runner` codegen.** Avoided to skip a slow CI step — Hive
  adapters are hand-written.

---

## Improving accuracy in production

Notes I'd raise during the interview:

1. **Perspective correction / dewarping** — the current rectangular crop
   assumes the card is axis-aligned. A homography from detected card-edge
   corners would lift accuracy significantly.
2. **Card EMV NFC tap** as a fallback when OCR can't read the PAN.
3. **Issuer-specific layout templates** keyed by detected bank/brand to
   short-circuit the heuristic.
4. **Live-frame OCR with frame consensus** — read three frames, accept the
   PAN that appears in ≥ 2 frames and passes Luhn.
5. **Continual learning loop** — log redacted misreads → spot weak spots
   in the digit-map.

---

## Author

Built by Kareem Mansy.
