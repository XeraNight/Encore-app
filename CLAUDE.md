# Encore (iOS first, Android later)

Premium SwiftUI app for competitive ballroom dancers, couples, coaches and studios. Backend: Supabase (Postgres + RLS, Realtime, Auth, Edge Functions). Local data: SwiftData. UI strings are Slovak; keep them in one place.

## Scope
- Work on `Encore/` (iOS), `EncoreWigdet*` (widget, the typo is real, don't rename), `supabase/`.
- `web/` is reworked elsewhere (Antigravity). Do not read or edit it unless asked.
- `.archive/` is dead code. Never read or edit.

## Where code lives (`Encore/`, one folder per part of the app)
App (start, tabs, routing, logging) · DesignSystem (colors, `.pressable`, glass cards, `HomeRow`) · Account (sign-in, Face ID lock, owner and block) · Profile (profile, settings, card, Wallet, privacy, data export) · Home (Home, capture, Denník, notes) · Routines (routines, canvas) · Figures (figures, library, video compare) · Camera (camera, level, QR scanner, mirror) · Media (videos, Fotky, trim, vault) · Voice · Tools (Nástroje, metronome, AirPlay, lesson split) · Planner (Kalendár, reflection, Top 3, trends) · Competitions (KSIS, results, season) · Connections · Coach · Owner · Sync (Supabase, sync, SwiftData models, backup) · LiveActivities.
At the `Encore/` root only what the project or `.gitignore` names by path: `Info.plist`, `Encore.entitlements`, `Secrets.xcconfig`, `SupabaseConfig.swift` (git-ignored, holds a key), `PrivacyInfo.xcprivacy`, `Assets.xcassets`.

## Commands
Xcode is not the active developer dir, so prefix with `DEVELOPER_DIR`:
- Build: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Encore.xcodeproj -scheme Encore -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build`
- Test: same command with `-scheme EncoreTests`, `-testLanguage sk -testRegion SK` and `test` (the Encore scheme has no test action; the tests expect Slovak texts and a decimal comma).

## How to work
- Touching more than 2 files, or any structural change: write an outline first and wait for approval (Apple docs as the reference).
- Small steps. Build after each change. Don't say "done" without a build.
- Never change DB schema, RLS or migrations without showing the SQL first.
- A new file goes into the folder of its part of the app. Rename or move files only with approval, and never the root files above or targets (moving `SupabaseConfig.swift` would take it out of `.gitignore`). Files in `Encore/` (any folder) and `EncoreTests/` appear in Xcode and build automatically (synchronized folders), so just create them. Don't hand-edit `project.pbxproj` (targets, build settings).
- One change per commit. Never force-push.

## Code rules
- Native Apple frameworks first; no new packages without asking.
- SwiftUI small views, typed models, async/await, `@MainActor` for UI state, no force-unwraps on user or network data.
- Nothing heavy on the main thread (I/O, Keychain, Supabase, audio). No Keychain or LAContext calls inside view bodies.
- Reuse existing components. No duplicated code, no dead code.
- Keep iOS and backend contracts aligned; Android may come later.
- Use `Logger` (Logger+Encore.swift), never `print`. Never log tokens or personal data.

## Engineering principles
- KISS: the simplest code that works. No abstraction or framework for a single use.
- YAGNI: build what v1 needs now. No stubs, hooks or settings "for later"; delete what nothing calls.
- DRY: one place for each rule and value (tokens, helpers, components). Extract on the second real copy, not before.
- Local-first: a change is saved on the iPhone first and must survive no network, a killed app, airplane mode and hotel Wi-Fi. Unsent changes are kept and retried; a download never overwrites them.
- Every network call needs a reason: no polling, no Realtime when nobody else listens, batch writes, cache reads. The Supabase free plan is the budget (Realtime: 200 connections, 100 msg/s, 20 presence msg/s).
- Never trust the client: RLS and server checks are the only security. Realtime messages and QR payloads are hints, never truth.
- Before "done", think through: offline mid-save, two devices editing the same thing, a partner versus a stranger, 10× the users.
- Current findings and open items: `docs/ENGINEERING_REVIEW.md`.

## Security (non-negotiable)
- No secrets in client code or git. Service-role key only in Edge Functions. Anon key is public, so RLS on every table.
- Never store passwords. Auth session lives in the Supabase SDK Keychain storage.
- Invite/QR tokens: random, short-lived, revocable, no personal data.

## Design
- Encore Crimson/Gold on Obsidian, Art Deco feel on brand screens, calmer flat variant on tool screens. Tokens in `Colors.swift`. Avoid a generic "AI look".
- Brand details: `BRAND_GUIDELINES.md`. Every screen follows §1A (the Home style: velvet background, glass cards, gold caps headers, micro-interactions, Slovak text styles). Reuse the components it lists.

## Domain
- Competition data comes from KSIS. Never invent competition rules or class-promotion numbers.
- Dancer identity is the personal KSIS number; the pair number belongs to the pair.
- The app is free for everyone (decided 7. 12. 2026) and the payment code is deleted (8. 12. 2026): no plans, paywall or StoreKit in the app. Say only "zadarmo" in any text, never "navždy zadarmo". The code as it was is in the git tag `payments-before-free-2026-12-07`; the server keeps its plan tables and functions. Bringing payments back (always personal, no group or studio plans) is new work and a new version through App Review. Status and what is left: `docs/ZADARMO_NAVRH_2026-12-07.md`.
- "Trainer" is a role, not an account type, and never follows from the plan.

## Token-saving habits (Pro plan)
- Don't read the big docs by default. Open only the one that matches the task:
  - `app.md`: current app state and screens
  - `SECURITY.md`: RLS, owner and ban, Wallet certs (plans are deleted: the app is free)
  - `docs/SUPABASE_LIBRARY_AND_REALTIME_SPEC.md`, `docs/CANVAS_*`: canvas and realtime
  - `docs/VIDEO_STORAGE_AND_SHARING.md`: where videos live (Fotky, Cloudflare R2), sharing, limits, costs, keys
  - `docs/KSIS_*`: competitions
  - `docs/HOME_RADIAL_HUB_AND_RIVE_SPECIFICATION.md`: Home hub
  - `docs/AUTH_AUDIT.md` + `MOZNE_CHYBY.md` (kategória VII): login, registration and account edge cases, score and fix order
  - `docs/LAUNCH_PLAN.md`: current launch plan (Home, Plán, library, gating)
  - `docs/V1_REMAINING_WORK.md`: one overview of what is left for v1 (start here when planning work)
  - `docs/V1_LAUNCH_CHECKLIST.md`: everything before the v1 release (accounts, keys, code audit, legal, App Store Connect, tests)
  - `docs/WATCHOS_V1_1_PLAN.md`: Apple Watch, planned for 1.1 (not in v1)
  - `docs/V1_UI_FEATURE_REVIEW.md`: which screens still need the §1A redesign, feature value per screen, work order
  - `docs/V1_PAYWALL_FEATURES_PLAN.md`: paywall features to build, what each does, dependencies, order (the app is free and the payment code is deleted; open it only when payments return)
  - `MOZNE_CHYBY.md`: edge cases
  - `docs/ENGINEERING_REVIEW.md`: how sync, Realtime and the cloud really work; offline, scale, cost and security findings with checklists
  - `docs/V1_RELEASE_READINESS.md`: App Review checklist (its subscription part is held back: the app is free), App Store and web screenshots, feature audit by dancer type
  - `docs/ZADARMO_NAVRH_2026-12-07.md`: the app is free for everyone: what was switched off, what stays, what the web and App Store still say
- Use `rg` and read file ranges, not whole files. Use an Explore subagent for wide searches.
- One task per session; `/clear` between unrelated tasks. Default to Sonnet; use plan mode only for multi-file work.
