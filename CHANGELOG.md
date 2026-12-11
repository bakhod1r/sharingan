# Changelog

All notable changes to Sharingan are documented here.
Format loosely follows [Keep a Changelog](https://keepachangelog.com/); versions follow [SemVer](https://semver.org/).

## [Unreleased]

## [1.18.0] - 2026-12-11

### Added
- **Allowed sites per task.** Next to allowed apps, a task can list sites
  (e.g. `github.com`, subdomains included). During that task's focus session a
  browser is allowed only while its current tab is on one of them — any other
  site brings up the focus reminder, naming the site. Works with Safari,
  Chrome, Brave, Edge, Arc and Vivaldi. The tab address is read only during a
  locked session and is never stored or sent.

### Changed
- **Auto & repeat in one place.** Settings → Timer now has a single
  "Auto & repeat" section: *Auto mode* (same as ∞ in the menu bar), the
  per-phase auto-start toggles, and *Back-to-back focus* (N focus sessions
  in a row, no break). Auto-start moved here from General.

### Fixed
- **Auto mode could not be turned off.** "Endless repeat" looped focus ↔
  break exactly like Auto mode but ignored the auto-start toggles, so
  switching ∞ or *Auto-start focus* off did nothing. Endless repeat is gone;
  saved settings that used it open with Auto mode on, which now turns off.
- **Menu bar icons next to the notch can be clicked again.** The notch panel
  is now only as wide as the island while it is closed.
- Syncing spins only the icon in the menu bar; the "Sync" label stays still.

### Known limitations
- Firefox can't report its current tab, so it is treated as a plain app
  (allowed only if listed under Allowed apps).
- The first time, macOS asks to let Sharingan control each browser — the
  reminder steps aside while you answer; if refused, that browser stays
  covered and the reminder explains how to allow it.

## [1.17.1] - 2026-11-27

### Changed
- **Habits: Pomodoro, Manual check, or both.** In the task editor the two are
  independent chips. With both on, a day is done when the pomodoro target is
  reached *or* you check it. Existing pomodoro habits keep accepting checks.
- **Habit colours follow your theme accent** instead of fixed red; the
  Sharingan eye itself stays red.
- **A habit done today shows the 3-tomoe Sharingan** in its ring.
- **Menu bar Habits tab:** a ▶ button for pomodoro habits and a green
  Check / Done button; done habits turn green.

### Fixed
- "Track as a habit" was shown twice in the task editor.

## [1.17.0] - 2026-11-27

### Fixed
- **iCloud sync now uses the Production CloudKit database.** Release builds
  were talking to the Development (Sandbox) environment, which Apple can reset
  and which isn't meant for shipped apps. On first launch of this version each
  Mac resets its local sync bookkeeping once and re-uploads its data to
  Production — nothing local is deleted. Update all your Macs together so they
  see each other again.

### Changed
- **Every Settings control is now liquid glass.** Dropdowns (including the
  iCloud retry interval), sliders and the remaining bordered buttons match the
  glass switches and segmented pickers instead of rendering as plain system
  controls.

## [1.16.1] - 2026-11-26

### Changed
- **Pomodoro habits can be checked by hand too.** A day counts as done when
  its pomodoro target is reached *or* it is checked manually — tap the ring in
  the menu bar Habits tab or in the Habits section.
- **A done habit shows its Sharingan eye** inside the ring instead of a
  checkmark, matching the habit's streak stage.

## [1.16.0] - 2026-11-26

### Added
- **Habits in the menu bar.** The menu bar popover has a new *Habits* tab:
  today's habits with their progress ring, streak and pomodoro count — check a
  manual habit or start a focus session on a pomodoro one without opening the
  main window. Habits not due today are listed below, dimmed.

## [1.15.1] - 2026-11-26

### Changed
- **Break exercises no longer use the camera.** Eye-movement detection during
  breaks wasn't reliable (left/right looks were missed), so it is turned off
  for now: steps advance on the timer, the wrong-move warning and forced break
  are paused. The focus attention guard is unaffected.

## [1.15.0] - 2026-11-26

### Added
- **Habit tracker.** Any task can be tracked as a habit (every day, chosen
  weekdays or N times a week), completed by reaching a daily pomodoro target
  or by a manual check. Each habit has a Sharingan eye that awakens as its
  streak grows (1–3 tomoe, Mangekyō, Eternal, Rinnegan). New *Habits* section
  and Dashboard tab with streaks, charts and a 12-week heatmap.
- **Attention guard (camera).** During a focus session, looking away longer
  than the grace period turns the screens red and pauses the timer; looking
  back resumes it. Typing and looking down at the keyboard don't trip it.
  Turn it on for every session or per task.
- **Wrong-move warning (camera).** When an exercise step is done wrong the
  break screen shows a red edge, an arrow toward the target and a message.
- **Forced break (opt-in, camera).** The break isn't over until the exercises
  are done; a wrong move repeats the step. Hold Esc for 3 s to leave.
- **Sync** now covers custom projects, the session log and per-Mac pomodoro
  counts.

### Changed
- **Gaze exercise eyes follow every step on all three faces.** Up and down
  move the iris to the edge of the eye (the upper lid lifts on an up look),
  left and right slide it to the side. A new direction glides back through
  the centre first; no jumps. Pattern changes crossfade instead of popping,
  the eyes match the instruction from the first frame, and the iris keeps one
  size everywhere.
- Settings switches and segmented controls use the glass style.

### Fixed
- Camera features never started in signed builds (missing camera
  entitlement).
- Count Up mode shows elapsed time everywhere; many timer, task, sync and
  board fixes from the 1.14 review.

## [1.14.0] - 2026-11-25

### Added
- **Break faces.** Settings → Sharingan → *Face and eye* now offers three
  faces for the break screen: the classic Sharingan eyes, *Looking-for*
  (brows and a squint; the break opens with a short animation and ends with
  a spark, fire and the eyes closing) and *Angry* (glowing eyes that fade in,
  look around and fade out at the end of the break). During the exercises
  the eyes follow every step, blink and close as before.
- **Eye choice for every face.** Pick *Sharingan* (your chosen pattern,
  spin and evolution) or *Original* (a black pupil with a highlight); every
  face works with both. The Sharingan pattern is always shown whole, never
  cut by the eyelid.
- **Random mode.** Choose which faces and which eyes to mix, then let each
  break draw a new combination, or change the eyes at every exercise step.
  Left and right eyes can match or differ.
  Wallpaper, menu bar and Dock icons keep the Sharingan eye.

### Known limitations
- With *Each step*, only the eyes change; the face stays for the whole
  break so its opening and closing animations are not replayed.

## [1.13.0] - 2026-11-24

### Added
- **Focus lock: allowed apps per task.** In the task editor, pick the apps a
  task needs under "Allowed apps". While that task is active and a focus
  session is running, switching to any other app covers the screen with a
  reminder of the task — with *Back to {app}*, *Allow 5 min* and
  *Stop session*. Pausing, a break, stopping or switching task lifts it.
  Sharingan itself, Finder and system UI are always allowed. An app on the
  global block list that a task allows is not hidden during that task.

### Known limitations
- A Mac still running an older Sharingan build ignores allowed apps, and
  saving a task there can clear its list after sync.
- The focus reminder covers the screen but does not capture the keyboard, so
  typing still reaches the app underneath.

### Changed
- **A running session now costs about 1.5% CPU** (was 18–38%), and an idle
  app about 0.1%. Views no longer redraw every second unless they show the
  time, and the endless glow/pulse animations are gone: the countdown ring
  and notch progress line step once a second, the menu bar icon only turns
  while a session runs, and the notch iris and wallpaper eyes move in short
  bursts instead of constantly.

## [1.12.2] - 2026-11-24

### Changed
- **The menu bar icon no longer eats CPU.** Instead of spinning
  continuously, the Sharingan rests and every few seconds *awakens* with one
  smooth turn. CPU use drops from ~17–40% to about 3%.

## [1.12.1] - 2026-10-28

### Changed
- **The spinning menu bar icon costs far less CPU.** Its frames are now drawn
  once and cached as bitmaps instead of being redrawn on every status bar
  refresh.

## [1.12.0] - 2026-10-27

### Changed
- **Task priorities now have five levels (P1–P5)** instead of four. Quick input,
  the CLI and task import accept `P1`…`P5` as well as
  critical/high/medium/low/lowest (plus the Uzbek names).

### Added
- `make selftest` runs the SelfTest executable.

### Fixed
- Launching a second copy of the app now hands off to the running one instead
  of starting a duplicate.
- Category lookups are indexed in the task database, so task management stays
  fast with many tasks.

## [1.11.1] - 2026-07-30

### Fixed
- **The mirrored break screen no longer flickers back up over and over on a
  second Mac.** When the owner Mac's break ran out, its timer record lingered
  in iCloud until the owner published what came next; the mirror kept
  re-adopting that already-expired break every sync poll, re-opening the break
  overlay (and re-hiding apps via the blocker) in a loop. An expired record is
  now recognized as a finished phase and ignored.
- **The break overlay is now driven by the timer's actual state, not a single
  sync edge.** It reconciles on every phase/isRunning change — the same trigger
  the app blocker uses — so it can no longer drift out of step: a local skip
  into a break now raises the overlay, and a break that ends always tears it
  down together with the app blocker (previously apps could be hidden with no
  overlay showing, or the overlay could strand after the break ended).

## [1.11.0] - 2026-07-30

### Changed
- **The long break now fires on the day's cumulative pomodoro count**, not a
  per-round counter that reset after every long break. If you've completed 4
  focus sessions *today* (or 8, 12, … at the default `longBreakEvery` of 4),
  the next break is the 15-minute long break — even across app restarts or a
  broken-up day. The Floating widget dots and the menu-bar `X/4` progress read
  from the same day-count-modulo-`longBreakEvery` source, so the indicator and
  the actual break cadence always agree.

## [1.10.3] - 2026-07-28

### Fixed
- **Marking a task done never stuck** — the real cause behind 1.10.2's
  symptom. A subtask id is `UNIQUE` across the whole `eav_entities` table, but
  two copies of the same task arriving from sync carry the *same* subtask ids.
  Saving the second copy hit the unique constraint, `saveTasks` reported
  failure, and the transaction rolled back — so **every** task's save was
  discarded on every write, forever, while the app's in-memory list drifted
  further from the database. Writing a subtask now claims its id from any
  stale row first, so one duplicated task can no longer wedge the whole store.
- Every SQLite failure is logged (`log show --predicate 'subsystem ==
  "com.sharingan.app"'`) instead of being swallowed, so a save that stops
  persisting says why.

## [1.10.2] - 2026-07-28

### Fixed
- **Tasks stopped saving after a busy database** — a `COMMIT` that failed
  (SQLite reporting the database busy against the sync engine's connection)
  left the connection inside a transaction while the depth counter had
  already unwound. Every later write then issued a plain `BEGIN`, hit
  "cannot start a transaction within a transaction", and returned early, so
  the app silently dropped **every** save for the rest of the session —
  completing a task, adding one, editing one — while the write-ahead log grew
  unbounded because the open transaction blocked checkpoints. Transactions now
  read SQLite's own autocommit state, take the write lock up front with
  `BEGIN IMMEDIATE`, and always roll back rather than leaving one open.
- **Board: dropping a card into Completed marks the task done again.** The
  seeded Done column lost its `.done` role whenever the column list came from
  a build (or a synced Mac) that stored no role, which turned the drop into a
  plain move. The Done column now keeps its role, and any column can be made
  the Done column from its `⋯` menu.

## [1.10.1] - 2026-07-20

### Changed
- The sidebar's **Week** entry is now **Board**, with a column-grid icon in
  place of the calendar — it opens all three boards (Weekly, Kanban,
  Timeline), not just the week. The stored section key is unchanged, so the
  last-opened section survives the rename.

### Fixed
- **Board columns scroll again.** The Kanban and Weekly boards only had a
  horizontal scroll view, and each column grew unbounded from a fixed
  `minHeight`, so once a column held more cards than fit on screen the
  overflow was clipped and unreachable. Cards now scroll vertically inside
  their own column while the column header (and the Kanban quick-add) stays
  pinned. The Timeline board was unaffected.

## [1.10.0] - 2026-07-19

### Added
- **Text size** setting (Settings › Appearance): Small / Standard / Large /
  Extra Large scales the app's reading text across the popover and main
  window. The timer digits keep their size.

### Fixed
- Running a subtask marked "default" (no pomodoro size) after a Small
  sibling step no longer inherits the leftover Small — a targeted step now
  resolves to a definite size (its own, else the task's, else Normal), so
  its break is the correct length (5′ instead of 3′).

## [1.9.0] - 2026-07-18

### Added
- **Analytics dashboard** — a unified page (replacing the standalone Progress
  page) with scrollable, icon-labelled tabs and one shared filter bar:
  - **Overview** — a hero KPI row (focus time, sessions, day streak, active
    days) with count-up numbers, a full-width focus-trend chart (gradient
    area + scrubbable tooltip + ↑/↓ % vs the window's first half), and the
    daily **Focus Score** and **Consistency Score** rings. A burnout banner
    and smart-insight cards surface here.
  - **Progress** — the previous stats summary, streak, and charts.
  - **Heatmap** — GitHub-style yearly grid of completed pomodoros (month +
    weekday labels, hover details).
  - **Focus load** — focus minutes per hour of day; Today shows the day's
    curve with a rolling average, a wider range the total hourly load.
  - **Timeline** — a day's sessions across the clock with a calendar date
    picker to replay any past day (time machine).
  - **Apps** — which apps were frontmost during focus, ranked by time.
  - **Report** — the per-task focus report.
  - **Export** — the filtered session history as CSV, real .xlsx
    (dependency-free writer), or a one-page PDF.
- **Per-session focus log** (`focus-sessions.json`): every finished session
  (completed, or abandoned after ≥1 min) records start/end, phase, task,
  planned length, per-app usage, and originating Mac. Writes never block the
  timer; a corrupt file is set aside, not fatal.
- **Filters** — a time range (Today / 1W / 1M / 3M / 1Y or a custom calendar
  from→to range), multi-select category / project / tag facets, a completed-only
  toggle, and a per-Mac device filter — all driving every tab.
- **Active app tracking** — records the frontmost app during focus (app-level
  only, no window titles, no Accessibility permission), configurable in
  Settings → Tasks & Planning → Analytics (Off / During focus only / Always).
- **Burnout detection** — an Overview banner and once-a-day notification on
  warning signs (huge days, heavy streaks, skipped breaks, late-night focus).
- **Smart insights** — best hour, best weekday, break/abandon nudges.

### Changed
- The **Big** pomodoro size is now called **Deep Work** (saved data unchanged;
  task search still matches both "deep work" and "big").

## [1.8.0] - 2026-07-18

### Added
- 13 new themes, and every theme's surfaces were reworked for legible
  contrast in both light and dark.
- The task list now loads in pages of 20 with an auto-loading "load more"
  footer (a progress ring of how far through the list you are), so even a
  few hundred tasks stay smooth to scroll.
- Double-click a task row to expand its subtasks & notes panel.

### Changed
- Large task lists scroll far more smoothly: the list is now a single flat
  lazy stack that only builds the rows near the viewport, and the grouped
  view is cached instead of being recomputed on every hover.

## [1.7.3] - 2026-07-17

### Fixed
- The app could freeze at launch — no windows, no menu bar icon — when
  writing the widget snapshot into the group container blocked forever
  (a wedged containermanagerd hangs the `open()` syscall). Snapshot
  writes now run on a background queue, so the menu bar icon always
  comes up no matter what the container daemon is doing.

## [1.7.2] - 2026-07-17

### Changed
- The menu bar icon now always appears at the end of the menu bar (the
  rightmost third-party slot, next to the system icons) on every launch,
  so a stale or notch-parked stored position can never hide it. A ⌘-drag
  still works within a session but no longer survives a relaunch.

## [1.7.1] - 2026-07-17

### Fixed
- Menu bar icon never appeared on notched MacBooks with a fresh install:
  the first-launch position seed wrote `-1.0` (past the screen's right
  edge) instead of the intended far-right slot (`6.0`), so AppKit could
  never place the status item. Now seeds `6.0`, and installs already
  stuck with a negative stored position are repaired on next launch.

## [1.7.0] — 2026-07-17

### Added
- Tasks carry a permanent issue number, shown as "T-42" everywhere a task
  is named — notch, widget, menu bar, board, task list, report. It replaces
  the UUID-derived short code that could collide; existing tasks are
  backfilled oldest-first, and numbers are never reused or renumbered.
- Trash for tasks: deleting soft-deletes with restore, permanent delete,
  Empty Trash, and automatic retention purge on launch.
- Projects: a second colour/icon-tagged axis alongside categories, managed
  from the sidebar (add/rename/recolor/delete).
- Due dates can carry an optional time of day.
- Deadlines can read as a countdown ("2d 4h left") via a new setting; a
  date-only due expires at the end of its day, matching the overdue rule.
- Settings → iCloud sync gained "Retry at most every" (1–15 min) to cap
  sync push retry backoff.

### Changed
- Board cards restyled Jira-like: flat surface, tight radius, a footer lane
  with type square, task code, priority arrow, subtask count and estimate
  pill; the deadline gets its own row. Cards size themselves instead of
  stretching, so long titles no longer spill across neighbouring columns.
- iCloud pushes go through a durable per-record outbox with tombstones that
  survive shadow resets, with exponential-backoff retry.

### Fixed
- Saving task templates wiped every template from the database on the next
  launch: the post-save prune matched template *names* against UUID keys and
  deleted all rows. Templates now prune by their UUID column.
- Sync retry backoff never actually reached its documented 5-minute
  ceiling; the cap is applied (and now configurable).
- The break overlay respects "Auto-start break", and the task picker is
  shown after a break whenever "Auto-start focus" is off.
- A menu-bar icon that AppKit parked off-screen at the bottom-left corner
  (no slot found) stayed invisible for good; that case is now detected and
  repaired alongside the behind-the-notch one.

## [1.6.1] — 2026-07-15

### Fixed
- Hovering a task row to reveal its edit/delete buttons could flicker
  on/off in a loop — inserting them shifted the Play button under the
  cursor, which toggled hover state right back off.
- The menu-bar popover's translucent tab bar and stats strip let the main
  window's sidebar bleed through when both were open at once, garbling
  the tab labels. The main window now hides itself while the popover is
  showing and comes back when it closes.
- Widened the popover from 360 to 460pt — task rows and the composer's
  filter chips needed more room than that and were clipping on both edges.

### Changed
- Replaced the flat segmented tab picker (Pomodoro/Tasks/Week/Report)
  with a custom liquid-glass pill that glides to the selected tab.
- Skip / Reset / +5m / -5m / Exit break now share the Start button's
  theme-accent capsule treatment instead of neutral glass, so the control
  stack reads as one themed family.

## [1.6.0] — 2026-07-15

### Fixed
- A break mirrored from another Mac showed a frozen "time left" — the
  overlay was presented at focus-complete against a *pending* break with no
  live deadline yet. It now comes up when the owner Mac's break record
  actually arrives, so the countdown ticks from the start.
- Settings changes (timer mode, durations, theme, anything in the synced
  blob) made on one Mac now actually reach the other Mac's running app: the
  applied value used to land only in `UserDefaults`, which the live
  `PomodoroTimer` never re-read until relaunch.
- iCloud settings sync stopped a slow ping-pong: pushing/applying identical
  values back and forth (remote change → apply → local-change observer →
  push the same bytes back) is now skipped by value comparison.

### Changed
- Local settings edits push to iCloud immediately (2 s debounced) instead of
  only at the next explicit `SettingsSync.start()`.
- The sync fallback poll dropped from 15 minutes to 60 seconds — mirrored
  timers, breaks, and settings now land in about a minute worst-case instead
  of a quarter hour.
- Sparkle updates are fully silent: checked and downloaded automatically in
  the background, then installed (with a relaunch) the moment no focus/break
  session is running — no "update available" dialog, no manual step.
- Settings' segmented controls (Timer mode, Floating widget size/position,
  import template format) and the plain action buttons (ambience Preview/
  Stop, Check Now…) now render as the app's liquid-glass capsule style
  instead of the stock AppKit controls.

## [1.5.0] — 2026-07-15

### Added
- A break synced in from another Mac now blocks this screen too: the mirrored
  Mac shows the same full-screen break overlay (eye exercises, ambience, dim,
  app blocker) instead of just counting the break down in the corner.

### Changed
- Timer mirroring no longer clobbers a session you started locally: each Mac
  can run its own independent session (different tasks, different lengths),
  and a remote session is mirrored only while this Mac's timer is idle.
- A mirrored phase completes passively: the Mac that owns the session decides
  (and publishes) what comes next, so the mirroring Mac no longer auto-starts
  a surprise pomodoro right after a synced break, and no longer double-credits
  the synced task's pomodoro count or advances the focus queue a second time.

### Fixed
- SharinganCoordinator now only reacts to its own timer's phase completions
  (the subscription was unfiltered, so preview/test timers could tear down the
  real break overlay).

## [1.4.0] — 2026-07-15

### Added
- Floating widget shows a pomodoro dot row next to the time: the active
  task's estimate when it has one (filled by its completed pomodoros),
  otherwise the user's finite Repeat ×N selection, otherwise 3 dots —
  capped at 8 so a big estimate can't stretch the pill.

## [1.3.1] — 2026-07-15

### Fixed
- iCloud sync actually connects now. CloudKit requires the app's sealed
  entitlements to carry `com.apple.application-identifier` — the provisioning
  profile alone isn't consulted — so 1.3.0 builds were denied with "Could not
  determine iCloud account status" even when everything in the portal was
  right. Verified live: the container is approved and records upload.
- Floating widget's task picker closes itself a second after the pointer
  leaves it.

## [1.3.0] — 2026-07-15

### Added
- **iCloud sync** (opt-in, off by default): tasks, categories, tags, templates,
  focus statistics and settings follow you between Macs through your private
  iCloud database. Turn it on in Settings → iCloud sync. Conflicts never lose
  data — the newest edit of a task wins, statistics from two Macs add up
  instead of overwriting each other, and a delete never swallows an edit made
  after it elsewhere.
- The active timer is mirrored read-only across Macs: start a focus session on
  one Mac and the other shows it.
- Near-instant sync via CloudKit silent push, with wake/foreground and
  periodic fetch fallbacks when push can't reach the app.

### Note
- Sync requires the app to be signed with an iCloud-capable provisioning
  profile. Builds without one (including local `make app` builds) run exactly
  as before — the Settings section simply reports sync as unavailable.

## [1.2.0] — 2026-07-15

### Added
- **Auto-updates.** Sharingan now updates itself: "Check for Updates…" in the
  menu, an Updates section in Settings (automatic checks, current version,
  check now), and a signed Sparkle appcast published alongside every release.
  Each update is verified against the app's EdDSA key on top of Apple's own
  signature check.

### Changed
- **Signed and notarized.** Releases carry a Developer ID signature, a
  hardened runtime and an Apple notarization ticket stapled to both the app
  and the DMG — the "Sharingan can't be opened / Apple could not verify" wall
  on first launch is gone, with no `xattr` incantation or Privacy & Security
  detour. The release build fails if Gatekeeper would reject the artifact, so
  an unopenable DMG can no longer ship.
- Bundle identity moved onto developer-scoped identifiers
  (`com.bakhod1r.sharingan`, app group `89LCRZKZ48.com.bakhod1r.sharingan`) as
  signing requires. Settings and data from 1.1.x migrate automatically on
  first launch. Two things the migration can't carry over automatically:
  desktop widgets placed under 1.1.x need to be re-added (the widget's bundle
  identity changed too, so macOS treats it as a new widget), and Launch at
  Login may need a one-time re-enable in Settings.

### Note
- This release must be installed by hand one last time — 1.1.x has no updater
  to offer it. Updates from 1.2.0 onward install in-app.

## [1.1.0] — 2026-07-14

### Added
- **Universal binary.** The app and its WidgetKit extension now ship both
  arm64 and x86_64 slices, so Sharingan runs on Intel Macs as well as Apple
  silicon. `make-dmg.sh` builds universal by default (a DMG is what other
  people download; an arm64-only bundle simply refuses to launch on an Intel
  Mac) and fails loudly if either slice is missing. Local `make-app.sh` stays
  host-arch for speed — pass `--universal` to match a release build.

### Fixed
- The bundle version now matches the public release line: the v1.0.0 DMG's app
  still reported the pre-public `1.20.0` internal version.

## [1.0.0] — 2026-07-14

Initial public release.

### Added

- **Pomodoro timer** — configurable focus / short break / long break durations
  (25 / 5 / 15 defaults), countdown and count-up modes, three quick-switch
  sizes (Small `10′+3′`, Normal `25′+5′`, Big `90′+15′`, each editable and
  reachable from a picker inside the timer ring while idle), auto-start
  toggles, long break every N pomodoros, natural-language time input
  (`5 min`, `2h 30m`, `5pm`, `+5m`), and `±5m` on the fly.
- **Enforced breaks** — full-screen, multi-monitor break screen at
  screen-saver level with ⌘Q/⌘W/⌘Tab blocked, a liquid-glass countdown ring,
  and a skip button.
- **Eye health** — 20-20-20, 8-direction gaze, and blink exercises with
  animated guides and voice instructions; optional camera-based blink/gaze
  verification via Vision, with a privacy indicator. Break eyes render as an
  animated Sharingan — 18 iris styles from classic tomoe to Rinnegan.
- **Tasks & planning** — natural-language quick add in English and Uzbek
  (`ertaga 15:00 p1 #ish ~2 hisobot yozish`), priorities, projects, tags, due
  dates, notes, subtasks, recurrence, templates, a focus queue, Eisenhower
  matrix, weekly board, and per-project/tag reports.
- **Six surfaces** — menu-bar popover, main window, notch HUD with live
  "ears", draggable floating pill timer, a WidgetKit desktop widget, and a
  glass Today panel on the desktop.
- **Streaks & stats** — daily streak tracking with milestone badges (1→365
  days) and SwiftCharts history.
- **Break comfort** — ambience sounds (white noise, rain, forest, lo-fi),
  smooth screen brightness dim, optional Night Shift warmth, and
  posture/water/custom reminders.
- **Focus enforcement** — hide or force-quit distracting apps during breaks.
- **Automation** — global hotkeys, the `sharingan://` URL scheme for
  Shortcuts/Raycast, and the `tired` command-line tool.
- **Six themes** — Liquid Glass, Frosted, Midnight, Cream, Neon, Mono.

iCloud sync is planned but not shipped in this release.
