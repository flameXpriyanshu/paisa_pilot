# Branding: name, icon, splash, and where everything comes from

Everything the app shows is either our own work or used under an open
licence that allows it. This page is the record of that.

## App name

**PaisaPilot**, the same on Android (`android:label`), iOS
(`CFBundleDisplayName`), the web manifest and inside the app
(`Strings.appName`).

A name can't be copyrighted, but it can be a **trademark**. Before putting
the app on the Play Store, search for the name:

1. Play Store and App Store: search "PaisaPilot" and "Paisa Pilot".
2. India's trademark register: <https://tmrsearch.ipindia.gov.in/eregister/>
   (search "Word mark", classes 9 and 36).

If another finance app already uses it, rename before publishing. Change
`Strings.appName`, `android:label` in `android/app/src/main/AndroidManifest.xml`,
`CFBundleDisplayName` in `ios/Runner/Info.plist` and `web/manifest.json`.
For a portfolio or demo build that isn't published, this doesn't matter.

## App icon and splash screen: our own artwork

The icon is a rupee sign (₹) with a small amber sparkle, on the app's teal
gradient. It is drawn from rectangles, an arc and polygons by
[`tool/make_brand_assets.py`](../tool/make_brand_assets.py). No font, clip
art, stock image or third-party logo is used, so there's nothing to license.
The ₹ symbol itself is India's official currency sign and is free for
anyone to use.

| File in `assets/branding/` | Used for |
|---|---|
| `app_icon.png` | iOS icon, older Android icons, web icons |
| `icon_foreground.png`, `icon_background.png` | Android 8+ adaptive icon (the launcher picks the shape) |
| `icon_monochrome.png` | Android 13+ themed icons (the system tints it) |
| `splash_logo.png` | Launch screen up to Android 11, iOS and web; the in-app logo (`AppMark`) |
| `splash_android12.png` | Android 12+ launch screen (the system crops it to a circle) |
| `logo_tile.png` | A rounded logo for slides, a README or a resume |

To change the design, edit the script, then regenerate everything:

```powershell
python tool/make_brand_assets.py          # needs Pillow: pip install pillow
dart run flutter_launcher_icons           # settings: flutter_launcher_icons.yaml
dart run flutter_native_splash:create     # settings: flutter_native_splash.yaml
```

The launch screen is brand teal in light mode and the app's dark
background in dark mode, so there's no white flash before the dark theme.

## Fonts and icons inside the app

| What | Licence | Allows |
|---|---|---|
| Plus Jakarta Sans (headings), Inter (text), via `google_fonts` | SIL Open Font License 1.1 | Use in any app, including commercial ones |
| Material Icons (`Icons.*`) | Apache License 2.0 | Use in any app |
| Flutter and every package in `pubspec.yaml` | BSD, MIT or Apache (open source) | Use in any app; keep their licence notices |

Flutter collects every package's licence notice automatically. The app can
show them with Flutter's built-in `showLicensePage` (Settings → About).

## Things to avoid later

- Logos of Swiggy, Zomato, Blinkit, banks, UPI apps and so on. The app shows
  merchant names as plain text and colours categories with its own icons,
  which is fine. Copying a company's logo into the app is not.
- Icons or illustrations copied from websites or other apps. Draw them,
  use Material Icons, or use a source whose licence you have checked.
- Google's "G" logo on the sign-in button is only allowed in the exact form
  Google's branding rules describe. The app uses a generic icon instead.
