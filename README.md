# Tree Leads (iOS)

Native SwiftUI version of the tree-lead logger. Same job as the web app in
`~/tree-leads`: tap a house on a map, log it, export the list for direct mail.

## Build and run

```
open ~/tree-leads-ios/TreeLeads.xcodeproj
```

Pick a simulator or a connected iPhone and hit Run. No packages, no CocoaPods,
no API keys — everything is Apple frameworks plus one hand-rolled file.

Command line:

```
xcodebuild -project TreeLeads.xcodeproj -scheme TreeLeads -sdk iphonesimulator build
```

## Branding

Pulled from thegreenmancompany.com so the tool reads as the company's, not as a
generic map app:

- **Green `#84B43C`** — the site's accent bar and heading colour. Used for the
  header rule, buttons, and section labels.
- **Red `#C62828`** — map pins only. Brand green vanishes against parks and
  lawns, and red carries the right meaning for a dead tree.
- **Charcoal `#26292B`** — the site's dark header/hero ground. Used for the app
  header, bottom bar, and sheet navigation bars.
- **Jost** — the site's typeface. Google Fonts ships it only as a variable font,
  so `Fonts/` holds four static instances cut with `fonttools varLib.instancer`
  (400/500/600/700), renamed so each has a unique PostScript name. They are
  registered at runtime via `CTFontManagerRegisterFontsForURL`, which avoids
  needing a `UIAppFonts` entry in a hand-managed Info.plist.
- **The wordmark** sits in the header; **the app icon** is the green man's face
  cropped out of the same logo onto a charcoal gradient.
- The map opens on **Waukesha, WI** — the service area — instead of the middle
  of the country.

All of these live in `Brand.swift`. The logo is the company's own asset.

## Testing location in the Simulator

The Simulator has no GPS and cannot read the Mac's real location. It reports
only what you set, and Apple's factory default is San Francisco — that's why a
fresh simulator always thinks you're on Market St. A VPN has nothing to do with
it.

To point it at a real place:

```
tools/set-sim-location.swift "300 W Main St, Waukesha, WI 53186"
```

Street addresses resolve via `CLGeocoder`; business and landmark names fall back
to a map search, so `"Waukesha Public Library"` works too. It applies to whatever
simulator is currently booted. The GUI equivalent is Simulator →
**Features → Location → Custom Location**.

Real positioning only happens on a real iPhone.

## What it does

- **Full-screen map.** Tap a house → `CLGeocoder` reverse-geocodes the point and
  pre-fills the address in a sheet. Edit it, add a note, tap **Add**.
- **Satellite toggle** (globe button) — useful for actually seeing a dead crown
  in a backyard. Standard map is the default for reading street names.
- **Locate button** asks for location permission the moment it's tapped, not on
  launch, and recenters on the truck. Once permission is granted the map also
  centres itself on launch.
- **Search field** jumps to an address, city, or ZIP via `MKLocalSearch`.
- **Photo (optional)** — snap the house or the tree from the new-lead sheet, or
  pull one from the library. Stored as a downscaled JPEG in `Documents/Photos`,
  shown as a thumbnail in the list, and deleted with its lead.
- **Leads list** — swipe to delete, tap a row to recenter the map on that house.
- **Export to Excel** builds a real `.xlsx` and hands it to the iOS share sheet
  (Save to Files, Mail, AirDrop) along with every photo it references, so one
  share drops the whole set in one folder. Columns: Address, Street, City,
  State, ZIP, Notes, Date Added, Photo, Latitude, Longitude — split out for
  mail-merge, with Photo naming the matching JPEG.

Leads persist to `Documents/leads.json`.

## Why the geocoder changed

The web version used Nominatim (free, ~1 request/second, not licensed for heavy
commercial use). Native gets `CLGeocoder` instead: no API key, no rate limit to
manage, and it returns two-letter state codes (`IL`) rather than full names,
which is what a mailing list wants.

Reverse geocoding still snaps to the nearest known address, which is not always
the house he tapped — the same point returned "508 South 8th Street" from
Nominatim and "424 S Seventh St" from Apple. That is why the address field is
editable, and why rural taps often come back with no street number at all.

## `XLSX.swift`

There is no zip API in Foundation and no dependency here, so this file writes
the OOXML parts and a minimal **stored** (uncompressed) ZIP by hand. Excel
accepts stored entries.

Two things that will bite anyone editing it:

1. **Every part needs a relationship.** `xl/styles.xml` must be declared in
   `xl/_rels/workbook.xml.rels`. Without it Excel silently ignores the whole
   stylesheet, every `s="1"` becomes a dangling reference, and the file opens
   with a "we found a problem with some content" repair prompt. Lenient readers
   (openpyxl, Numbers, Google Sheets) don't care, so this only shows up in Excel.
2. **Empty cells are skipped, not emitted.** That is only safe because every
   `<c>` carries an explicit `r="B3"` reference.

Verified end to end: a file exported on-device opens in Microsoft Excel with no
repair prompt, bold header intact.

## Photos: two things worth knowing

- **`PhotosPicker`, not `UIImagePickerController`, for the library.** The old
  picker's `.photoLibrary` source renders an empty sheet on current iOS. The
  camera source still works, so `CameraPicker` covers capture and `PhotosPicker`
  covers the library.
- **The camera picker reports completion through a closure, not
  `@Environment(\.dismiss)`.** Inside a sheet presented from another sheet, that
  environment action tears down the parent too — which silently threw away the
  half-filled lead behind it.

Photos are downscaled to 1600px on the long edge at JPEG quality 0.7 before
saving; a 12 MP capture is far more than a lead list needs.

## Not done yet

- **No owner-of-record lookup.** The address is the property, not the mailing
  address for whoever owns it.
- **Single device, no sync.** `leads.json` and `Photos/` are local. Export regularly.
- **Photos aren't embedded in the workbook.** The Photo column names the file and
  the share sheet includes the images; putting real pictures inside the `.xlsx`
  means drawing XML and media parts, which is a much bigger lift than the writer
  currently does.

## Release settings

Already configured in the project:

| Setting | Value |
|---|---|
| Bundle ID | `com.gatewayscience.greenmanleads` |
| Display name | GreenMan Leads |
| Team | `VFF4YSM633` (GATEWAY SCIENCE PROJECT, INC.) |
| Version / build | 1.0 (1) |
| Deployment target | iOS 17.0 |
| Devices | iPhone + iPad |
| Export compliance | `ITSAppUsesNonExemptEncryption = NO` (no upload prompt) |
| App icon | `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` |

That last one is easy to miss on a hand-written project file. Without it the
icon silently never reaches `Assets.car`, `CFBundleIconName` is absent, and the
upload is rejected for a missing icon — the build itself succeeds either way.

Verified: `xcodebuild archive` produces an arm64 archive with a dSYM, the fonts,
and a properly compiled AppIcon.

Bump `CURRENT_PROJECT_VERSION` for every upload; App Store Connect rejects a
repeated build number.

## Getting it onto his phone

This is a concept test, so the goal is the shortest route to a working app on
his iPhone — not App Store readiness.

**Direct install from this Mac.** Because the account is a paid one, a
development-signed build is good for about a year, not the 7 days that free
personal-team signing gets you. No App Store Connect record, no build expiry to
babysit, no review.

With his phone present:

1. Plug the iPhone into this Mac with a **data** cable and tap Trust on the phone.
2. Open `TreeLeads.xcodeproj` and pick his iPhone as the run destination.
3. Product → Run.

With automatic signing and Xcode signed in to the team, that single Run
registers the App ID, registers his device, creates the provisioning profile,
builds, installs, and launches. Nothing needs setting up beforehand.

If the app later refuses to open from the home screen, trust the developer once
under Settings → General → VPN & Device Management.

**Check before he arrives**

- His iPhone runs **iOS 17 or newer** — that's the deployment target. Older
  would mean lowering `IPHONEOS_DEPLOYMENT_TARGET` and replacing the iOS 17-only
  `Map`, `MapReader`, and `ContentUnavailableView` APIs. Not a small change.
- Xcode → Settings → Accounts lists the GATEWAY SCIENCE PROJECT team.
- A cable that carries data, not just charge.

**First thing to try on real hardware:** the camera. The Simulator has none, so
capture is the one path never exercised. Photo *library* selection is verified.

**If TestFlight is ever wanted instead** — say he isn't local and you need to
push updates over the air — everything needed is already configured; see
Release settings above. Internal testers skip Beta App Review, and builds
expire after 90 days.
