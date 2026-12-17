<p align="center">
  <img src="Resources/AppIcon.appiconset/icon_256.png" width="128" alt="Sharingan app icon">
</p>

<h1 align="center">Sharingan</h1>

<p align="center"><b>Pomodoro, habits &amp; eye-health for macOS</b><br>
A menu-bar Pomodoro timer, full task &amp; habit manager, and guided eye exercises — in one liquid-glass app.</p>

<p align="center">
  <a href="https://github.com/bakhod1r/sharingan/releases/latest"><img src="https://img.shields.io/github/v/release/bakhod1r/sharingan?color=E5484D" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white" alt="Swift 5.9+">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/bakhod1r/sharingan?color=3E63DD" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://bakhod1r.github.io/sharingan/"><b>Website</b></a> ·
  <a href="https://github.com/bakhod1r/sharingan/releases/latest"><b>Download</b></a> ·
  <a href="CHANGELOG.md"><b>Changelog</b></a>
</p>

<p align="center">
  <img src="site/assets/app/iris/classic.png" width="56" alt="Classic iris">
  <img src="site/assets/app/iris/tomoe2.png" width="56" alt="Tomoe iris">
  <img src="site/assets/app/iris/mangekyou.png" width="56" alt="Mangekyou iris">
  <img src="site/assets/app/iris/itachi.png" width="56" alt="Itachi iris">
  <img src="site/assets/app/iris/madara.png" width="56" alt="Madara iris">
  <img src="site/assets/app/iris/rinnegan.png" width="56" alt="Rinnegan iris">
  <br><sub>18 Sharingan iris styles, rendered as vector art by the app itself</sub>
</p>

---

Sharingan protects your eyes and keeps your work in flow: focus in Pomodoro
blocks, then the screen locks for a real break with guided eye drills led by
animated Sharingan faces. A complete task &amp; habit system with
natural-language input in **25 languages** (including English and Uzbek) keeps
everything organized — private, offline-first, and free.

> Formerly known as **Blink** — you may still see the old name in history. Pure
> SwiftPM — no Xcode project required.

## Install

**Download** — grab `Sharingan.dmg` from the
[latest release](https://github.com/bakhod1r/sharingan/releases/latest) and drag
Sharingan into **Applications**. Releases are universal (Apple Silicon &amp;
Intel), Developer ID signed, notarized by Apple, and include automatic updates
via Sparkle.

*(If you build locally without a Developer ID and macOS blocks the first launch,
clear the quarantine flag with `xattr -cr /Applications/Sharingan.app`.)*

**Build from source** — requires macOS 14+ and Xcode command-line tools:

```bash
git clone https://github.com/bakhod1r/sharingan.git && cd sharingan
Scripts/install.sh          # build dist/Sharingan.app and install to /Applications
Scripts/install-cli.sh      # optional: put the `tired` CLI on your PATH
```

## Features

**Timer / Pomodoro**
- Three gears — Small `10′+3′`, Normal `25′+5′`, Big / Deep Work `90′+15′` (each
  editable), countdown or count-up, auto-cycle, cumulative daily long breaks
  every N pomodoros, `±5m` on the fly.
- Natural-language time input (`5 min`, `2h 30m`, `5pm`, `+5m`), sleep-aware
  tracking, and custom one-off session lengths.
- Built to stay light: ~1.5% CPU during active sessions and ~0.1% idle.

**Tasks & planning**
- Full task system: five priority levels (`P1`–`P5`), tags, projects,
  categories, due dates, notes, pomodoro estimates, subtasks (each with its own
  priority, estimate, and gear), recurrence, and templates.
- Natural-language quick add in the **world's 25 most-spoken languages** at
  once — e.g. `tomorrow 15:00 p1 #work ~2 ship release` or
  `ertaga 15:00 p1 #ish ~2 hisobot yozish` — with live parse chips as you type.
- Bulk import from Markdown or JSON (paste, drag a file, or drop into any
  add-a-task field), with duplicate detection.
- Smart views (Today, Upcoming, All, Completed), free-text search, shared
  sort/filter menus, **Focus queue**, **Eisenhower matrix**, **Weekly board**,
  day-paged **Report**, and CSV/XLSX export.

**Habit tracker**
- Track any task as a habit — every day, chosen weekdays, or N times a week.
- Complete a day by reaching a **Pomodoro target**, a **Manual check**, or
  **both** — directly from the main **Habits** section or the **Menu Bar Habits
  tab**.
- Each habit has a Sharingan eye that awakens as its streak grows (`1–3 tomoe →
  Mangekyō → Eternal → Rinnegan`), backed by a Dashboard tab with streaks,
  charts, and a 12-week activity heatmap.

**Breaks & eye health**
- Full-screen, multi-monitor break overlay at screen-saver level; `⌘Q`, `⌘W`,
  and `⌘Tab` stay blocked until the break ends (skippable if allowed).
- **20-20-20**, **8-direction gaze**, and **blink** drills with smooth animated
  guides and voice guidance (TTS).
- **Three break faces** — *Classic Sharingan*, *Looking-for*, and *Angry* — each
  supporting *Sharingan* or *Original* eyes, plus **Random mode** (per break or
  per step, matching or mismatched left/right eyes).
- Ambience sounds (white noise, rain, forest, lo-fi), smooth screen dim,
  optional Night Shift warmth, and posture/water/custom reminders.

**Sharingan eyes & visuals**
- **18 vector Sharingan iris styles** — from 1-tomoe classic through Mangekyō,
  Itachi, Kamui, and Madara to Rinnegan — evolving as you build streaks.
- Animated eyes on the break screen and an optional live desktop wallpaper that
  follows your cursor.

**Six native surfaces**
- Menu-bar popover (with Tasks, Habits, Week &amp; Report tabs), main window,
  MacBook **Notch HUD** with live "ears", draggable **Floating pill** timer,
  desktop **WidgetKit** widget, and floating glass **Today panel**.

**Focus enforcement & on-device camera guard**
- **Attention guard (camera, opt-in):** during a focus session, looking away
  past the grace period turns the screens red and pauses the timer; looking back
  resumes it (typing and looking down at the keyboard don't trip it). Frames
  never leave your Mac.
- **Focus lock (allowed apps per task):** pick the apps a task needs — switching
  away shows a full-screen task reminder with *Back to app*, *Allow 5 min*, or
  *Stop session*.
- **Global app blocker:** hide or force-quit distracting apps (Chrome, Slack,
  Telegram, etc.) during focus or breaks, plus automatic Do Not Disturb.

**Stats, streaks & iCloud sync**
- Daily/weekly/monthly focus history, streaks with milestone badges
  (`1 → 365` days), per-task/per-project/per-weekday analytics, burnout
  detection, and configurable daily pomodoro goals.
- **Opt-in iCloud sync (off by default):** syncs tasks, habits, projects,
  categories, tags, templates, session logs, focus stats, and settings between
  your Macs through your private CloudKit database. Zero developer servers, zero
  accounts, zero tracking.

**Themes, shortcuts & automation**
- **20 themes** — 7 originals (`Liquid Glass`, `Frosted`, `Midnight`, `Cream`,
  `Neon`, `Mono`, `Forest`) plus 13 curated palettes (`Sunset`, `Ocean`,
  `Aurora`, `Rose Gold`, `Graphite`, `Amethyst`, `Ember`, `Sky`, `Sand`,
  `Obsidian`, `Darkside`, `Hacker` with Matrix digital rain, and `Gold`) — with
  liquid-glass settings throughout.
- Rebindable global hotkeys, the `sharingan://` URL scheme for
  Shortcuts/Raycast, and the `tired` CLI.

## `tired` — control it from the terminal

```bash
tired start 25            # 25-minute focus
tired start 5pm           # focus until 5:00 PM
tired pause / resume      # pause & resume
tired skip / reset        # next phase / stop
tired add 5m              # +5 minutes
tired status              # current state
tired task add "ertaga p1 #ish hisobot"   # NL quick add
tired task list           # numbered open tasks
tired task start 3        # make task #3 active
tired task queue 3        # queue task #3 for focus
```

The CLI talks to the running app via Darwin notifications + a `UserDefaults`
snapshot — no XPC required.

## Development

```bash
make build          # debug build of all targets
make run            # launch the menu-bar app from source
make test           # swift-testing suites
make selftest       # standalone SelfTest assertion harness
make app            # assemble dist/Sharingan.app (icon, widget appex, codesign)
make dmg            # wrap it into dist/Sharingan.dmg
make open           # build the .app and launch it
```

```
Package.swift
Sources/
  SharinganCore/       # testable logic — models + services (timer, tasks, habits, streaks, sync, eye tracking)
  Sharingan/           # SwiftUI/AppKit executable (the .app)
  SharinganWidget/     # WidgetKit desktop widget (built into the appex by make-app.sh)
  tired/               # `tired` CLI executable
  SelfTest/            # standalone assertion harness
Tests/                 # swift-testing suites
Resources/             # Info.plist, entitlements, AppIcon, sounds
Scripts/               # make-app.sh, make-dmg.sh, notarize.sh, install.sh
site/                  # marketing site (GitHub Pages)
```

Releases are automated: pushing a `v*` tag builds, signs, and notarizes the DMG
on a macOS runner and attaches it to the GitHub release, with notes taken from
[CHANGELOG.md](CHANGELOG.md).

**Tech stack** — Swift 5.9+, SwiftUI + AppKit, WidgetKit, CloudKit, Vision
(on-device face/eye landmarks), AVFoundation (camera, TTS, audio), SwiftCharts,
Sparkle, Carbon global hotkeys. Pure SwiftPM.

## Contact

<img src="site/assets/app/iris/classic.png" width="24" alt="Sharingan eye" align="left" style="margin-right: 6px;">

Bakhodir Yashin Mansur — bakhodiryashinmansur@gmail.com

## License

[MIT](LICENSE) © 2026 Bakhodir Yashin Mansur
