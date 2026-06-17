# AltComms — Product Requirements Document
**Version**: 1.0.0 | **Date**: 2026-06-12 | **Status**: Active Development

---

## Executive Summary

AltComms is a cross-platform, offline-first Augmentative and Alternative Communication (AAC) application targeting iOS, Android, iPadOS, Windows, macOS, Linux, and web. It is designed to compete with and exceed Proloquo2Go, TD Snap, TouchChat, Grid 3, and Avaz by combining best-in-class AAC functionality with a modern, accessible, extensible Flutter architecture.

The primary users are individuals with autism spectrum disorder (ASD), cerebral palsy (CP), acquired brain injuries (ABI), intellectual disabilities (ID), speech and language impairments, ADHD, and motor impairments. Secondary users include speech-language pathologists (SLPs), occupational therapists, caregivers, teachers, and parents.

---

## User Personas

### Persona 1 — Liam, 8 (Autism Spectrum Disorder, Level 2)
- Minimally verbal; uses symbols to communicate wants and needs
- High sensory sensitivity — easily overwhelmed by visual noise
- Fine motor challenges — needs large tap targets (≥60×60px)
- Uses an iPad with a protective case
- Goals: Request food/drink, express emotions, indicate yes/no, build 3-5 word phrases
- Pain points: Complex boards confuse him; sounds/animations cause meltdowns

### Persona 2 — Maya, 34 (Cerebral Palsy, quadriplegic)
- Has functional hand movement but unreliable; uses head tracking + switch scanning
- Non-speaking; uses AAC full-time for work and social communication
- Highly literate; uses keyboard + word prediction for fast message construction
- Goals: Real-time conversation, work emails, social interaction
- Pain points: Slow scan speed in competitors; tiny touch targets; no keyboard fallback

### Persona 3 — James, 52 (Acquired Brain Injury — post-stroke)
- Was verbal; regaining communication after CVA
- Can read and write with support; fatigue is a major factor
- Uses tablet with direct touch; hand tremor present
- Goals: Express basic needs, communicate with family, reduce communication frustration
- Pain points: Boards too cluttered; vocabulary too childish; needs adult-appropriate content

### Persona 4 — Sarah, 6 (Global Developmental Delay + Down Syndrome)
- Pre-symbolic communication level; working toward symbol use
- Responds to familiar photos and simple icons
- Requires routine boards and visual schedules
- Goals: Request preferred items, communicate comfort/discomfort, follow routines
- Pain points: Too many symbols per board; needs routine-based navigation

### Persona 5 — Dr. Priya Nair (Speech-Language Pathologist)
- Manages 25+ AAC users across school and clinic settings
- Needs to create, export, and share vocabulary profiles
- Tracks communication progress for IEP reporting
- Goals: Fast board creation, analytics dashboard, backup/restore, cross-device sync
- Pain points: AAC tools are hard to customise; no progress data; vendor lock-in

### Persona 6 — Marcus, 16 (ADHD + Expressive Language Disorder)
- Verbal but words fail him when anxious or overwhelmed
- Smart, tech-savvy, embarrassed by "childish" AAC apps
- Needs quick-access phrases for school and social situations
- Goals: Discreet communication support, quick phrase access, personalised vocabulary
- Pain points: Slow navigation; app looks designed for young children

---

## Competitive Analysis

| Feature                    | AltComms | Proloquo2Go | TD Snap | TouchChat | Grid 3 | Avaz |
|---------------------------|----------|-------------|---------|-----------|--------|------|
| Offline-first              | ✓        | ✓           | ✓       | ✓         | ✓      | ✗    |
| Cross-platform (Flutter)   | ✓        | ✗ (iOS/Mac) | ✗ (iOS) | ✗ (iOS)   | ✗ (Win/iOS) | ✗ (iOS/Android) |
| Open symbol libraries      | ✓        | ✗           | ✗       | ✓(partial)| ✓      | ✗    |
| Neural TTS voices          | ✓        | ✓           | ✗       | ✓(partial)| ✓      | ✗    |
| Voice cloning              | ✓*       | ✗           | ✗       | ✗         | ✗      | ✗    |
| Eye tracking support       | ✓        | ✗           | ✓       | ✗         | ✓      | ✗    |
| Switch scanning            | ✓        | ✗           | ✓       | ✓         | ✓      | ✓    |
| AI phrase prediction       | ✓        | ✗           | ✗       | ✗         | ✗      | ✓(basic) |
| Multi-language boards      | ✓        | ✓(partial)  | ✗       | ✓(partial)| ✓      | ✓    |
| Free base vocabulary       | ✓        | ✗           | ✗       | ✗         | ✗      | ✗    |
| Analytics / SLP portal     | ✓        | ✗           | ✓       | ✗         | ✗      | ✓(basic) |
| GDPR / Privacy compliant   | ✓        | ✓           | ✗       | ✗         | ✓      | ✗    |
| Open backup format (JSON)  | ✓        | ✗           | ✗       | ✗         | ✗      | ✗    |
| Cloud sync (opt-in only)   | ✓        | ✗           | ✓       | ✗         | ✓      | ✓    |
| Calm / low-stimulation mode| ✓        | ✗           | ✗       | ✗         | ✗      | ✗    |
| Visual schedules           | ✓        | ✗           | ✓       | ✗         | ✗      | ✓    |
| Social stories             | ✓        | ✗           | ✗       | ✗         | ✗      | ✗    |
| Routine boards             | ✓        | ✗           | ✓       | ✗         | ✗      | ✓    |
| Emotion communication      | ✓        | ✓(basic)    | ✗       | ✗         | ✗      | ✓    |
| Price (entry)              | Free*    | $249        | $149    | $149      | $399   | $99  |

*Voice cloning and premium neural voices planned for Phase 2 / subscription tier

---

## Functional Requirements

### FR-COMM — Communication Engine
- FR-COMM-01: Single-tap symbol adds label to message bar and optionally speaks immediately
- FR-COMM-02: Message bar holds up to 50 items; auto-scrolls; can be spoken as phrase
- FR-COMM-03: Backspace removes last item; long-press backspace clears all
- FR-COMM-04: Navigate into folder boards without losing message bar state
- FR-COMM-05: Breadcrumb shows current board path; tap to navigate back
- FR-COMM-06: Quick phrase panel accessible via swipe-up or dedicated button
- FR-COMM-07: Emergency phrases (configurable) always visible; never navigated away from
- FR-COMM-08: Speak button sends full message bar to TTS; visual + haptic feedback
- FR-COMM-09: Conversation history: last 50 utterances stored per session
- FR-COMM-10: Auto-speak mode: each symbol spoken immediately on tap (toggle)
- FR-COMM-11: Symbol highlighting during speech playback
- FR-COMM-12: Partner-assisted scanning support

### FR-BOARD — Board System
- FR-BOARD-01: Create unlimited boards per profile
- FR-BOARD-02: Board grid sizes: 1×1, 2×2, 3×3, 4×4, 5×5, 6×6, 8×8, custom N×M
- FR-BOARD-03: Symbols can span multiple cells (rowSpan, colSpan)
- FR-BOARD-04: Drag-and-drop symbol repositioning in editor
- FR-BOARD-05: Copy/paste symbols between boards
- FR-BOARD-06: Board types: static, folder (navigates to sub-board), dynamic (auto-updates)
- FR-BOARD-07: Home board designation per profile
- FR-BOARD-08: Board background color and per-symbol color customisation
- FR-BOARD-09: Import/export individual boards as JSON
- FR-BOARD-10: Board preview thumbnail generation

### FR-SYM — Symbol System
- FR-SYM-01: Symbols support: photos, SVG icons, PNG images, system emojis
- FR-SYM-02: Built-in symbol library (Material icons + curated AAC set)
- FR-SYM-03: Symbol search across installed library
- FR-SYM-04: Import photos from camera or gallery
- FR-SYM-05: Symbol packs: installable themed vocabulary sets
- FR-SYM-06: Per-symbol voice override (different voice from profile default)
- FR-SYM-07: Symbol label position: below image, above image, hidden
- FR-SYM-08: Symbol border styles: rounded, square, circle
- FR-SYM-09: Usage frequency indicator (optional display)

### FR-TTS — Text-to-Speech
- FR-TTS-01: Native offline TTS via platform TTS engine (flutter_tts)
- FR-TTS-02: Voice selection from all installed system voices
- FR-TTS-03: Speech rate, pitch, and volume control per profile
- FR-TTS-04: Preview voice in settings before applying
- FR-TTS-05: Per-symbol voice text override
- FR-TTS-06: TTS queue management; interrupt previous speech on new symbol
- FR-TTS-07: Support 50+ languages via platform TTS
- FR-TTS-08: Online neural TTS (Phase 2 — ElevenLabs / Azure Cognitive)
- FR-TTS-09: Voice cloning from recorded samples (Phase 2)

### FR-PROFILE — Profile Management
- FR-PROFILE-01: Unlimited profiles per device
- FR-PROFILE-02: Profile types: child, adult, therapist, parent, teacher
- FR-PROFILE-03: Per-profile: vocabulary set, language, voice, layout, colour scheme
- FR-PROFILE-04: Quick profile switch via long-press home button
- FR-PROFILE-05: Profile PIN lock (child-safe mode)
- FR-PROFILE-06: Profile export / import as ZIP
- FR-PROFILE-07: Profile photo / avatar
- FR-PROFILE-08: Active profile persists across app restarts

### FR-ACCESS — Accessibility Input Methods
- FR-ACCESS-01: Touch input (primary; direct selection)
- FR-ACCESS-02: Switch scanning (single-switch, dual-switch, iOS switch control)
- FR-ACCESS-03: Keyboard navigation (full tab/arrow key support)
- FR-ACCESS-04: Voice control (platform-native: Voice Control iOS, Voice Access Android)
- FR-ACCESS-05: Screen reader support (VoiceOver, TalkBack) — all elements labelled
- FR-ACCESS-06: Dwell selection (hover-to-activate for eye/head tracking)
- FR-ACCESS-07: Touch target minimum size configurable (48px–120px)
- FR-ACCESS-08: Auditory scanning (beep + voice on highlight)
- FR-ACCESS-09: Visual scan highlight with configurable colour

### FR-VIS — Visual Accessibility
- FR-VIS-01: Light, dark, high-contrast, calm themes
- FR-VIS-02: Font scale 0.8×–2.0× (on top of system scale)
- FR-VIS-03: OpenDyslexic font option
- FR-VIS-04: Reduced motion mode (disable animations)
- FR-VIS-05: Colour-blind safe palettes (Deuteranopia, Protanopia, Tritanopia)
- FR-VIS-06: Custom button colour schemes
- FR-VIS-07: Large cursor mode for pointer devices

### FR-AUTISM — Autism Support
- FR-AUTISM-01: Visual schedule viewer
- FR-AUTISM-02: Routine boards (time-linked board switching)
- FR-AUTISM-03: Social stories viewer (image + text pages)
- FR-AUTISM-04: Emotion wheel board (feelings communication)
- FR-AUTISM-05: Calm mode (reduced colours, no animations, soft sounds)
- FR-AUTISM-06: Now/Next board (two-item schedule view)
- FR-AUTISM-07: First-Then board

### FR-ANALYTICS — Analytics & Reporting
- FR-ANALYTICS-01: Per-symbol usage frequency tracking
- FR-ANALYTICS-02: Session logging (start/end, symbols used, phrases spoken)
- FR-ANALYTICS-03: Communication trends over time (charts)
- FR-ANALYTICS-04: Most/least used vocabulary reports
- FR-ANALYTICS-05: Export reports as CSV or PDF
- FR-ANALYTICS-06: Goal tracking (SLP can define communication goals)
- FR-ANALYTICS-07: All analytics stored locally; opt-in cloud only

### FR-DATA — Data Management
- FR-DATA-01: SQLite via sqflite for structured data
- FR-DATA-02: SharedPreferences for settings and active profile
- FR-DATA-03: Full backup to ZIP (boards, symbols, profiles, settings)
- FR-DATA-04: Restore from ZIP backup
- FR-DATA-05: Export to OBF (Open Board Format) standard
- FR-DATA-06: Import from OBF
- FR-DATA-07: Optional cloud sync: Google Drive, iCloud, OneDrive (Phase 2)
- FR-DATA-08: Data encrypted at rest (AES-256)

---

## Non-Functional Requirements

### Performance
- NFR-PERF-01: Board loads in <100ms from tap to render
- NFR-PERF-02: TTS begins within 200ms of Speak tap
- NFR-PERF-03: App cold-start < 3 seconds on mid-range devices
- NFR-PERF-04: Smooth 60fps scrolling on symbol grids
- NFR-PERF-05: Supports boards with 200+ symbols without jank

### Reliability
- NFR-REL-01: Works fully offline (zero cloud dependency for core AAC function)
- NFR-REL-02: Crashes result in message bar state recovery
- NFR-REL-03: Database migrations handle version upgrades gracefully
- NFR-REL-04: Auto-save all edits (no explicit save button)

### Security & Privacy
- NFR-SEC-01: No analytics, telemetry, or third-party SDKs by default
- NFR-SEC-02: Data stored locally; no account required
- NFR-SEC-03: PIN and biometric lock
- NFR-SEC-04: GDPR Article 17 (right to erasure) supported via profile delete
- NFR-SEC-05: COPPA compliant (no data collection from users under 13)
- NFR-SEC-06: Australian Privacy Act 1988 compliant

### Accessibility (WCAG 2.2 AAA target)
- NFR-A11Y-01: All interactive elements meet 4.5:1 contrast ratio (AA); target 7:1 (AAA)
- NFR-A11Y-02: All interactive elements have semantic labels
- NFR-A11Y-03: Focus management is logical and predictable
- NFR-A11Y-04: No time limits on any interaction
- NFR-A11Y-05: All functionality available without gestures (swipes have alternatives)
- NFR-A11Y-06: Text resizable to 200% without loss of content

---

## Technical Architecture

### Stack Decision Matrix

| Concern              | Choice                     | Rationale                                               |
|---------------------|----------------------------|---------------------------------------------------------|
| Framework            | Flutter 3.41 / Dart 3.11   | Single codebase for 7 platforms; excellent performance  |
| State Management     | Riverpod 2.x (manual)      | Type-safe; testable; no build_runner for providers      |
| Navigation           | GoRouter 14.x              | Declarative; deep linking; web URL support              |
| Local DB             | sqflite 2.x                | Mature SQLite wrapper; no code generation needed        |
| Preferences          | shared_preferences 2.x     | Simple KV store for settings; no encryption overhead    |
| Secure Storage       | flutter_secure_storage 9.x | Keychain/KeyStore-backed; for PINs and sensitive data   |
| TTS                  | flutter_tts 4.x            | Platform-native TTS; offline; no API keys               |
| HTTP Client          | dio 5.x                    | Interceptors; retry; for optional cloud features        |
| Images               | cached_network_image 3.x   | Memory + disk cache; APNG support                       |
| SVG                  | flutter_svg 2.x            | Inline SVG rendering; accessibility support             |
| Charts               | fl_chart 0.69.x            | Beautiful animated charts for analytics                 |
| File Picker          | file_picker 8.x            | Cross-platform file selection                           |
| Image Picker         | image_picker 1.x           | Camera + gallery access                                 |
| Archive              | archive 4.x                | ZIP creation/extraction for backup                      |

### Architecture Pattern: Feature-First Clean Architecture

```
lib/
├── core/                          # Framework-agnostic infrastructure
│   ├── constants/                 # App-wide constants and route names
│   ├── database/                  # SQLite schema, migrations, DAOs
│   ├── storage/                   # Preferences, secure storage wrappers
│   ├── theme/                     # Design system: colours, typography, spacing
│   ├── router/                    # GoRouter configuration
│   ├── errors/                    # Failure types, exception classes
│   └── utils/                     # Haptics, logger, platform utils
├── features/                      # Vertical feature slices
│   ├── communication/             # Message bar, board display, phrase building
│   ├── boards/                    # Board CRUD, symbol grid, board editor
│   ├── profiles/                  # User profiles, active profile switching
│   ├── tts/                       # Speech synthesis, voice selection
│   ├── settings/                  # All settings (accessibility, display, TTS)
│   ├── analytics/                 # Usage tracking, reporting
│   ├── schedules/                 # Visual schedules, routines
│   └── onboarding/                # First-run wizard
└── shared/                        # Cross-feature components
    ├── domain/entities/           # Shared value objects
    └── presentation/widgets/      # Reusable AAC UI primitives
```

### Data Flow

```
UI Layer (Pages / Widgets)
    ↕ watch/read/notifier
State Layer (Riverpod Providers / Notifiers)
    ↕ async calls
Repository Layer (abstract interfaces + impls)
    ↕ DAO calls
Data Layer (SQLite DAOs, SharedPreferences, SecureStorage)
```

### Database Schema (SQLite v1)

**profiles** — User profiles
- id INTEGER PK, uuid TEXT UNIQUE, name TEXT, type TEXT, language TEXT,
  voice_id TEXT, avatar_path TEXT, color_scheme INTEGER, font_scale REAL,
  access_method TEXT, is_active INTEGER, settings_json TEXT,
  created_at INTEGER, updated_at INTEGER

**boards** — Communication boards
- id INTEGER PK, uuid TEXT UNIQUE, profile_id INTEGER FK→profiles,
  name TEXT, description TEXT, icon_path TEXT, columns INTEGER, rows INTEGER,
  type TEXT (static|folder|dynamic), parent_board_id INTEGER FK→boards,
  background_color TEXT, is_home INTEGER, is_system INTEGER, sort_order INTEGER,
  created_at INTEGER, updated_at INTEGER

**symbols** — Buttons/cells within boards
- id INTEGER PK, uuid TEXT UNIQUE, board_id INTEGER FK→boards,
  label TEXT, image_path TEXT, image_url TEXT, voice_text TEXT, voice_id TEXT,
  background_color TEXT, text_color TEXT, border_color TEXT,
  action TEXT (speak|navigate|script|external_link),
  target_board_id INTEGER FK→boards, script_action TEXT,
  grid_row INTEGER, grid_col INTEGER, row_span INTEGER, col_span INTEGER,
  is_visible INTEGER, usage_count INTEGER, sort_order INTEGER,
  created_at INTEGER, updated_at INTEGER

**quick_phrases** — Rapid-access phrases
- id INTEGER PK, uuid TEXT UNIQUE, profile_id INTEGER FK→profiles,
  text TEXT, category TEXT, sort_order INTEGER, usage_count INTEGER,
  background_color TEXT, is_emergency INTEGER, created_at INTEGER

**usage_events** — Analytics log
- id INTEGER PK, profile_id INTEGER FK→profiles, symbol_id INTEGER,
  event_type TEXT, event_data TEXT (JSON), session_id TEXT, timestamp INTEGER

**visual_schedules** — Daily schedules
- id INTEGER PK, uuid TEXT UNIQUE, profile_id INTEGER FK→profiles,
  name TEXT, items_json TEXT, scheduled_for INTEGER,
  is_repeating INTEGER, repeat_days TEXT, created_at INTEGER, updated_at INTEGER

---

## Risk Register

| Risk                                      | Probability | Impact | Mitigation                                              |
|-------------------------------------------|-------------|--------|---------------------------------------------------------|
| TTS quality varies by OS version          | High        | Medium | Test on Android 10+, iOS 16+; fall back to espeak-ng   |
| Large image libraries cause memory issues | Medium      | High   | Cache eviction policy; lazy loading; thumbnail resize   |
| Platform-specific switch scanning gaps    | Medium      | High   | Semantic traversal order; Flutter FocusTraversalGroup   |
| SQLite migration errors on upgrade        | Low         | High   | Versioned migrations; backup before upgrade             |
| Screen reader announces incorrect labels  | Medium      | High   | Audit with VoiceOver + TalkBack every release           |
| COPPA / privacy compliance drift          | Low         | High   | No-analytics default; privacy review each major release |

---

## Feature Prioritisation Matrix (MoSCoW)

### Must Have (v1.0)
- Symbol grid board with configurable layout
- Message bar with speak functionality
- Platform TTS integration
- Multiple profiles with persistent settings
- Folder board navigation
- Light + dark + high-contrast themes
- Switch scanning support
- Keyboard navigation
- Screen reader labels on all elements
- SQLite-backed storage with migration
- Import/export ZIP backup

### Should Have (v1.1)
- Visual schedule viewer
- Quick phrases panel
- Usage analytics dashboard
- Board editor (drag-and-drop reorder)
- Symbol library search
- Emotion wheel board
- Calm mode

### Could Have (v1.2)
- Social stories viewer
- Routine boards
- AI-assisted phrase prediction (on-device)
- Partner mode (large-print display facing partner)
- Goal tracking for SLPs

### Won't Have (v1.0)
- Voice cloning
- Cloud sync
- Online neural TTS
- OBF import/export (Phase 2)
- Web app deployment

---

## Accessibility Audit Checklist

- [ ] All symbols have Semantics label = "${label}, button"
- [ ] Folder symbols have Semantics hint = "Opens ${board} board"
- [ ] Message bar items are announced on addition
- [ ] Speak button announces "Speak: [message]"
- [ ] Backspace announces "Removed [last word]"
- [ ] Board navigation announces breadcrumb change
- [ ] All settings controls have semantic labels
- [ ] Contrast ratio verified: ≥4.5:1 normal text, ≥3:1 large text
- [ ] Focus never trapped (except in modals with escape route)
- [ ] Tab order matches visual reading order
- [ ] All images with meaningful content have alt text
- [ ] All decorative images marked excludeSemantics

---

## Roadmap

### v1.0 — Foundation (Current)
Core AAC communication, profiles, TTS, boards, settings

### v1.1 — Enrichment
Analytics, visual schedules, quick phrases, emotion boards, calm mode

### v1.2 — Intelligence
On-device phrase prediction, SLP portal, goal tracking, social stories

### v2.0 — Platform
Cloud sync, neural TTS, voice cloning, OBF support, web PWA, subscription tier
