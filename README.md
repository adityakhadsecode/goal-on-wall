<p align="center">
  <img src="docs/banner.png" alt="Goal on Wall: your goals, your year and your life, on your lock screen" width="100%">
</p>

<p align="center">
  <b>An Android app that draws your countdown as a wallpaper, and moves it on by one every day.</b>
</p>

<p align="center">
  <a href="https://github.com/adityakhadsecode/goal-on-wall/releases"><img src="https://img.shields.io/github/v/release/adityakhadsecode/goal-on-wall?include_prereleases&style=flat-square&label=release&labelColor=13211A&color=1E5B41" alt="Newest release"></a>
  <a href="https://github.com/adityakhadsecode/goal-on-wall/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/adityakhadsecode/goal-on-wall/ci.yml?branch=master&style=flat-square&label=tests&labelColor=13211A&color=1E5B41" alt="Test status"></a>
  <img src="https://img.shields.io/badge/Android-7.0%2B-1E5B41?style=flat-square&labelColor=13211A" alt="Android 7.0 or newer">
  <a href="LICENSE"><img src="https://img.shields.io/badge/licence-MIT-1E5B41?style=flat-square&labelColor=13211A" alt="MIT licence"></a>
</p>

<p align="center">
  <a href="https://github.com/adityakhadsecode/goal-on-wall/releases"><b>Download</b></a> ·
  <a href="#five-ways-to-draw-it">Styles</a> ·
  <a href="#the-app">The app</a> ·
  <a href="#install">Install</a> ·
  <a href="#build-it-yourself">Build it yourself</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

<br>

You unlock your phone dozens of times a day. Goal on Wall puts something worth seeing there: how many days are left, how much of the year has gone, or every week of your life so far. It redraws the wallpaper shortly after midnight, so what you see is always today.

## Five ways to draw it

<table>
  <tr>
    <th width="20%">Path</th>
    <th width="20%">Dots</th>
    <th width="20%">Dial</th>
    <th width="20%">Number</th>
    <th width="20%">Ruler</th>
  </tr>
  <tr>
    <td align="center"><img src="docs/styles/path.png" alt="A winding road, half filled in" width="100%"></td>
    <td align="center"><img src="docs/styles/dots.png" alt="The year as a dot for every day, month by month" width="100%"></td>
    <td align="center"><img src="docs/styles/dial.png" alt="A ring of ticks around the number 26" width="100%"></td>
    <td align="center"><img src="docs/styles/number.png" alt="The number 123, filling the width of the screen" width="100%"></td>
    <td align="center"><img src="docs/styles/ruler.png" alt="A tape measure down the left edge, next to the number 72" width="100%"></td>
  </tr>
  <tr>
    <td align="center" valign="top">A winding road that fills in as you go</td>
    <td align="center" valign="top">One dot for every day or week</td>
    <td align="center" valign="top">A ring of time around the count</td>
    <td align="center" valign="top">The count, as large as it fits</td>
    <td align="center" valign="top">A tape measure down the edge</td>
  </tr>
</table>

Pick one of ten colour sets or colour each part yourself. The artwork stays clear of the lock-screen clock, and you choose whether to show the name, the days left and the percentage.

## Five things to count

| Type | What it counts |
| --- | --- |
| **Goal** | The days between any two dates |
| **Launch** | Days until you ship |
| **Training** | Days until race day, with an optional target |
| **Year** | The current year. Starts over by itself every 1 January |
| **Life** | Every week since your birthday, one row for each year of age |

## The app

<p align="center">
  <img src="docs/screens.png" alt="Five screens, each in a different wall colour: Today, Calendars, the editor, the year map and the life map" width="100%">
</p>

- **Today** is a tear-off calendar for the wallpaper on your phone. Yesterday's page falls away the first time you open it each day.
- **Calendars** shows everything you have made as the wallpaper it is. Search them, select several at once, and undo a delete.
- **The editor** keeps details, style, colour and layout on one screen, with the lock screen always in view.
- **Year & life** maps the year by day, with your deadlines marked, and your life by week.
- **Five wall colours**, each light and dark.
- **Backup** saves your calendars and settings to a file you keep, and restores them on another phone.

### On your home screen too

<p align="center">
  <img src="docs/widget.png" alt="The widget at three sizes, light and dark" width="100%">
</p>

The widget shows today's page at any size from 2 × 2 up, and turns over at midnight by itself. Add it from Settings, or hold an empty spot on the home screen and choose Widgets. Wallpapers can go on the home screen as well as the lock screen.

## Private by design

No account, no advertising, no tracking. The app does not have Android's internet permission, so it cannot send your name, birthday or calendars anywhere. If you have Android's own backup turned on, that may include the app's data, as it does for most apps.

## Install

1. On your phone, download the newest APK from the [releases page](https://github.com/adityakhadsecode/goal-on-wall/releases).
2. Open it. Android asks once whether your browser may install apps.
3. Make a calendar and tap **Set as wallpaper**.

Needs Android 7.0 or newer. The app is in beta.

> [!TIP]
> Some phones stop background work to save power. If the wallpaper falls behind, open **Settings**, then **Battery use**, and allow it.

> [!IMPORTANT]
> Versions 1.11 and older were signed with different keys, so Android cannot update them. Uninstall the old version first. That deletes its calendars, so write down any names and dates you want to keep. (Those versions have no backup.)

## Build it yourself

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.47 or newer and the Android SDK.

```bash
git clone --depth 1 https://github.com/adityakhadsecode/goal-on-wall.git
cd goal-on-wall
flutter pub get
flutter run
```

To make a release that other people can install and update, follow [docs/releasing.md](docs/releasing.md).

There is also a web build for trying the app out. Browsers cannot set a wallpaper, so there it saves the picture instead.

### Tests

```bash
flutter analyze
flutter test
```

The Android code has its own tests. After one `flutter build apk`, run them from the `android` folder:

```bash
./gradlew :goal_on_wall_android:testDebugUnitTest
```

### How it fits together

```
lib/
├── models/       Date arithmetic, and what a calendar is
├── painters/     The wallpapers
├── services/     Saving, rendering to PNG, the daily refresh, the widget
├── providers/    Settings; calendars and today's date
├── theme/        Wall colours, type, wallpaper colours
├── screens/
└── widgets/
packages/goal_on_wall_android/    Sets the wallpaper and draws the widget, in Java
```

- **One painter** draws the thumbnails, the preview and the final picture, so what you see in the editor is what lands on the lock screen.
- **The daily refresh** runs in the background with WorkManager, and tries again if Android refuses the wallpaper.
- **The widget** counts for itself in Java, so it can turn the page without starting Flutter. A shared set of [test cases](packages/goal_on_wall_android/test_cases/counts.json) holds both sides to the same answers.

## Roadmap

- [ ] iOS, through Shortcuts

Something missing or broken? [Open an issue](https://github.com/adityakhadsecode/goal-on-wall/issues).

## Contributing

Pull requests are welcome. For a larger change, please open an issue first so we can talk it through. Before you send one, run `flutter analyze` and `flutter test`; the same checks run on every pull request.

## Licence and credits

[MIT](LICENSE). Built with [Flutter](https://flutter.dev), [Provider](https://pub.dev/packages/provider), [WorkManager](https://pub.dev/packages/workmanager) and [share_plus](https://pub.dev/packages/share_plus), and set in [Archivo](https://github.com/Omnibus-Type/Archivo) under the SIL Open Font License.

<br>

<p align="center">
  Made with 💚 by <a href="https://github.com/adityakhadsecode">Aditya Khadse</a>
  <br>
  <i>Every week is a dot. Make them count.</i>
</p>
