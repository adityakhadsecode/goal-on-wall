<div align="center">

# Goal on Wall

**Turn your lock screen into a living reminder of what matters most.**

A Flutter app for Android that draws your goal, your year or your life as a wallpaper, and moves it on by one every day.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=flat-square&logo=dart)](https://dart.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/adityakhadsecode/goal-on-wall?style=flat-square)](https://github.com/adityakhadsecode/goal-on-wall/stargazers)

[Download the Android beta](https://github.com/adityakhadsecode/goal-on-wall/releases)

</div>

---

![The Today page, the editor, the year map and three wallpapers](docs/screens.png)

## What it does

You unlock your phone dozens of times a day. Goal on Wall puts something worth seeing there: how many days are left, how much of the year has gone, or every week of your life so far. It redraws the wallpaper shortly after midnight, so it is always on today.

### Things to count

| Type         | What it shows                                              |
| ------------ | ---------------------------------------------------------- |
| **Goal**     | The days between any two dates                             |
| **Launch**   | Days until you ship                                        |
| **Training** | Days until race day, with an optional target               |
| **Year**     | The current year. Starts over by itself every 1 January    |
| **Life**     | Every week since your birthday, one row per year of age    |

### Ways to draw it

| Style      | Looks like                                                      |
| ---------- | --------------------------------------------------------------- |
| **Path**   | A winding road that fills in as you go                          |
| **Dots**   | One dot per day or week; years can be grouped by month or quarter |
| **Dial**   | A ring of time with the count in the middle                     |
| **Number** | The count, as large as it fits                                  |
| **Ruler**  | A tape measure down the edge of the screen                      |

Every calendar has its own colours (ten ready-made sets, or colour each part yourself) and its own layout: keep the artwork clear of the lock-screen clock, and show or hide the name, the days left, the percentage and the ring around today.

### The app

- **Today** is a tear-off calendar for the wallpaper on your phone. Yesterday's page falls away the first time you open it each day.
- **Calendars** shows everything you have made as the wallpaper it is. Search, long-press to select, delete with undo.
- **Year & life** maps the year by day, with your deadlines marked, and your life by week.
- **Editor**: details, style, colour and layout on one screen, with the wallpaper always in view.
- **Details** has milestones with their dates, and duplicate, share and delete.
- **Settings**: five wall colours, light and dark, the daily refresh, and a shortcut to the battery setting that some phones need for it.

### The widget

![The widget at three sizes, light and dark](docs/widget.png)

Today's page for your home screen: the same count as the app's Today page, in the same colours, at any size from 2 × 2 up. It turns over at midnight by itself. Add it from Settings, or hold an empty spot on the home screen and choose Widgets.

Your name, birthday and calendars stay on the phone. The app does not have the internet permission.

---

## Building it

Needs Flutter 3.47 or newer.

```bash
flutter pub get
flutter run
```

To make a release other people can update to, see [docs/releasing.md](docs/releasing.md). It needs a permanent signing key; without one, `flutter build apk --release` uses your local debug key.

There is also a web build for trying the app out. Browsers cannot set a wallpaper, so there it saves the image instead.

### Where things are

```
lib/
├── main.dart
├── models/       # Date arithmetic, and what a calendar is
├── services/     # Storage and migration, rendering to PNG, daily refresh, battery
├── painters/     # The wallpapers. One painter draws thumbnails, preview and image
├── providers/    # Settings; calendars and today's date
├── theme/        # Wall paints, type, wallpaper colours
├── screens/
└── widgets/
packages/goal_on_wall_android/   # Sets the wallpaper, draws the home-screen widget. Java
```

The tests run with `flutter test`. The Android code has its own:

```bash
cd android && ./gradlew :goal_on_wall_android:testDebugUnitTest
```

The widget counts for itself in Java, so it can turn the page without starting Flutter. `packages/goal_on_wall_android/test_cases/counts.json` holds both sides to the same answers.

Built with [Provider](https://pub.dev/packages/provider), [WorkManager](https://pub.dev/packages/workmanager) and [share_plus](https://pub.dev/packages/share_plus). Set in [Archivo](https://github.com/Omnibus-Type/Archivo) (SIL Open Font License).

---

## Changelog

### v2.0.0-beta (2026-12-26)

A new interface, and a rebuilt core underneath it. Saved calendars, settings and the active wallpaper carry over from 1.11.

**New**

- **New design** throughout: a painted wall with tear-off paper calendars, in five colours, light and dark.
- **Three new styles**: Dial, Number and Ruler, next to Path and Dots.
- **One editor** for every type, with a live preview, replacing seven screens.
- Colours and layout belong to each calendar instead of applying to all of them.
- Save a calendar without setting it as the wallpaper. Duplicate it. Undo a delete.
- Set the home screen on its own, as well as the lock screen or both.
- Wallpapers stay clear of the lock-screen clock.
- **A home-screen widget** with today's page, in your wall colour.
- Milestones with dates, deadlines on the year map, "Redraw now", and an app icon.

**Fixed**

- Life wallpapers in Dots drew about 1,460 rows of days, most of them off the screen. They now show weeks.
- Goals lasting years ran off the bottom of the wallpaper.
- The daily refresh changed a year's Days or Quarters layout back to Months.
- A year wallpaper stayed at 100% after New Year.
- Counts were a day out across a daylight-saving change, and the home screen showed one day too few.
- A failed refresh was never retried. Now it is, and opening the app catches up too.
- Editing a saved calendar made a second copy of it.
- A training target was lost on the next edit.
- The life page showed a made-up age when no birthday was set. A name or birthday could not be removed.
- Preview and Settings crashed on the web.
- The app's font never loaded in release builds.
- The refresh could stop early on Android 16; fixed by a newer WorkManager plugin.

**Changed**

- The separate month-label colour is now part of the text colour.
- Wallpapers are set by the app's own code instead of a plugin last updated in April 2025.
- Releases can be signed with a permanent key.
- Needs Flutter 3.47 or newer. Gradle 9.5, Android Gradle Plugin 9.3 and Kotlin 2.4.

### v1.11.0-beta (2026-11-07)

- ✨ **Real Year Layouts** — Days / Months / Quarters picker now actually changes the wallpaper; new Quarters renderer (Q1–Q4 headers with per-month dot rows). Layout is saved with the config and prefilled when editing.
- ✨ **Custom Wallpaper Colors** — Curated color swatches for the today dot, caption/labels, and month labels in the Customize menu. Live preview, persisted, and the daily refresh renders them identically. Reset-to-theme included.
- ✨ **Honest Home Card** — Hero card renders your active wallpaper's real painter (Dots or Flow); fallback clearly labelled "Year Progress" when nothing is set.
- 🐛 **Theme Persistence** — Selected theme now survives app restarts.
- 🐛 **Customization Toggles Work** — Caption / glow / percent toggles reach the actual wallpaper and the daily refresh, not just the preview.
- 🐛 **Goal Calendar Uses Real Data** — Shows the active (or most recent) goal/launch/fitness calendar with a proper empty state; no more sample data.
- 🐛 **Preview Button Previews** — Fullscreen render dialog instead of opening the share sheet.
- 🐛 **Safe Deletes** — Deleting the calendar behind the active wallpaper stops the daily refresh from re-applying it; saved-list dedupe includes the style.
- 🔧 **"New Wallpaper" Sheet** — Restructured into CALENDARS (Year / Life / Goal views) + CREATE; birthdate rejects future dates; leap-day-accurate age.
- 🧹 **Design System Pass** — One accent rule, stated corner-radius scale (`AppRadius`), solid CTAs, simplified glass surfaces; `flutter analyze` clean, smoke test fixed.
- 📦 **Version bump** — `1.11.0-beta+12`

### v1.10.0-beta (2026-03-08)

- ✨ **"The Flow" Wallpaper Style** — Fully implemented winding river path painter with gradient stroke, milestone markers, shimmer particles, and today's glow dot.
- ✨ **Android Device Frame** — Wallpaper preview now uses an Android-style frame with punch-hole camera, side buttons (power/volume), and bottom nav indicator.
- ✨ **Calendar Select & Delete** — Edit button in "Your Calendars" toggles selection mode with checkboxes and a floating delete bar with confirmation dialog.
- ✨ **Set as Both Screens** — "Set as Both" now persists the screen target so the daily background refresh correctly updates both lock and home screens.
- ✨ **Wallpaper Customization Menu** — Toggle caption text, today's dot glow, and percentage display from the preview screen.
- 🔧 **Share Button Relocated** — Moved from bottom action bar to the AppBar for cleaner layout.
- 📦 **Version bump** — `1.10.0-beta+11`

### v1.9.0-beta (2026-03-07)

- 🐛 **Scrollable Create-New Sheet** — The plus-button bottom sheet is now scrollable on smaller screens.
- ✨ **Searchable Edit Screen** — Tap the search icon to filter saved calendars by name, caption, or type.
- ✨ **Life Calendar Info Popup** — The ⓘ button now shows an explanation of what the life calendar visualisation represents.
- ✨ **Days Lived Stat** — Replaced "Progress %" with "Days Lived" in the life calendar stats row.
- 🔧 **Removed Life Expectancy** — Life expectancy setting removed entirely; life grid uses a fixed 80-year span.
- 🐛 **Auto-Set Wallpaper Toggle** — The toggle now persists and actually enables/disables the daily WorkManager task.
- 🐛 **GitHub Button Fix** — Removed pencil icon, replaced with open-in-new icon; fixed URL launch that could silently fail.
- 📦 **Version bump** — `1.9.0-beta+10`

### v1.8.0-beta (2026-03-02)

- ✨ **Cascade Tab Transitions** — Smooth slide + fade animation when switching between bottom navigation tabs for a polished, app-like feel.
- ✨ **App Version in Settings** — About section now dynamically displays the current app version via `package_info_plus`.
- ✨ **Support on GitHub** — Replaced "Rate App" with a "Support on GitHub" link that opens the project repository directly.
- 📦 **New Dependencies** — Added `package_info_plus` and `url_launcher`.
- 📦 **Version bump** — `1.8.0-beta+9`

### v1.7.0-beta (2026-03-01)

- ⚡ **GlassCard Performance** — Removed expensive `BackdropFilter` / `ImageFilter.blur`; replaced with lightweight `BoxShadow` + solid translucent fill for smoother rendering.
- ⚡ **Life Calendar Repaint Guard** — Added `RepaintBoundary` and proper `shouldRepaint` to the life-calendar custom painter, eliminating unnecessary redraws on scroll.
- ⚡ **DotGrid Repaint Guard** — Added `shouldRepaint` override to the dot-grid painter so it only repaints when data actually changes.
- ⚡ **Home Screen Animation Tune-Up** — Optimised animation controllers and reduced overdraw in the home screen gradient and parallax layers.
- 🔧 **Bottom Nav Cleanup** — Simplified `MainScaffold` bottom navigation item list and refresh-key logic.
- 📦 **Version bump** — `1.7.0-beta+8`

### v1.6.0 (2026-03-01)

- ✨ **Editable User Name** — New PROFILE section in Settings with a bottom sheet to edit your name.
- ✨ **Dynamic Home Greeting** — Home screen greeting now displays your saved name ("Hii {name} 👋").
- ✨ **Edit Screen Fix** — Tapping a calendar card in the Edit tab now correctly opens the customisation screen for that wallpaper type.
- ✨ **Life Calendar Auto-Refresh** — Life calendar tab now reloads preferences every time it's selected, so changes to life expectancy are reflected instantly.
- 🐛 **Wallpaper Preview Fix** — Bottom action bar (Share + Set as Lock Screen) was mispositioned — now correctly anchored at the bottom.
- ⚡ **120Hz / 90Hz Support** — Enabled gesture resampling for smoother touch input on high refresh rate displays.
- 🧹 **Code cleanup** — Removed unused variables, duplicate imports.
- 📦 **Version bump** — `1.6.0+7`

### v1.5.0 (2026-03-01)

- ✨ **Editable Life Expectancy** — Users can now customise the life expectancy value used in the Life Calendar directly from Settings.
- ✨ **Life Calendar reads user prefs** — Life Calendar screen dynamically uses saved birth date and life expectancy instead of hard-coded defaults.
- ✨ **UserPrefs service** — New `user_prefs.dart` service for managing persistent user preferences (birth date, life expectancy).
- 🔧 **Settings tab renamed** — Bottom navigation label changed from "Set" to "Settings" for clarity.
- 🔧 **Gradle updated** — Upgraded Gradle wrapper and settings for build compatibility.
- 📦 **Version bump** — `1.5.0+6`

### v1.4.1 (Previous)

- Minor bug fixes and stability improvements.

### v1.3.0

- Analytics & Sharing release with detailed goal metrics and one-tap share.

---

## 🗺️ Roadmap

- [x] Actual wallpaper image generation (Native Resolution PNG)
- [x] Android lock screen auto-set
- [x] Dynamic Home Screen metrics
- [x] Detailed Analytics & Timeline view
- [x] One-tap Sharing system
- [x] Daily automatic background refresh
- [x] Life Calendar with user preferences
- [x] Editable user name in Settings
- [x] Edit saved calendars from Edit tab
- [x] 120Hz / 90Hz display optimisation
- [x] Animation & rendering performance optimisation
- [x] Searchable edit screen
- [x] Auto-set wallpaper toggle (persisted)
- [x] "The Flow" wallpaper style
- [x] Android device frame preview
- [x] Calendar select & delete
- [x] Set wallpaper on both screens (with daily refresh)
- [x] Wallpaper customization toggles
- [ ] iOS Shortcuts integration
- [x] More visual styles (Dial, Number, Ruler)
- [x] Light and dark appearance
- [ ] Cloud backup of configurations
- [x] Home screen widget support

---

## 🤝 Contributing

Pull requests are welcome! For major changes, please open an issue first to discuss what you'd like to change.

1. Fork the repo
2. Create your feature branch: `git checkout -b feat/amazing-feature`
3. Commit your changes: `git commit -m 'feat: add amazing feature'`
4. Push: `git push origin feat/amazing-feature`
5. Open a Pull Request

---

## 📄 License

Distributed under the MIT License. See [`LICENSE`](LICENSE) for more information.

---

<div align="center">

Made with 💚 by [Aditya Khadse](https://github.com/adityakhadsecode)

_Every week is a dot. Make them count._

</div>
