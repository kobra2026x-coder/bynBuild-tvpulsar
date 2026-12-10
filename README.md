# TVPulsar Flutter reconstruction (starter)

This project was created by inspecting the APK supplied in this chat. It rebuilds a browse UI in Flutter and incorporates the supplied APK's visual artwork and channel metadata.

## Included
- Responsive Flutter interface inspired by the supplied reference APK.
- Home, Channels and Favorites navigation with an in-memory favorites list.
- Search across channel names and categories, category chips, country filters and pull-to-refresh.
- Featured channel rail, improved empty/error states and responsive channel cards.
- Full channel metadata JSON from the supplied APK (478 entries), including viewer counts and logo URLs.
- Reference catalogs from the APK: 96-channel iframe catalog, 1,795-entry logo catalog, app icon and profile avatar.
- Artwork and channel logo resources extracted from the user-provided APK.
- Android manifest launcher + Android TV Leanback launcher declarations.

## Build
Install Flutter SDK and Android Studio/Android SDK. Open this directory in Android Studio or:
```sh
flutter pub get
flutter build apk --release
```
APK output: `build/app/outputs/flutter-apk/app-release.apk`

## Scope / limitations
This is a UI and asset reconstruction, not the APK's original source project. The uploaded APK is a compiled release/debug artifact; original source, backend, private APIs, account systems, and server configuration cannot be recovered perfectly from it. The APK was also found to contain bundled web assets and proxy scripts; those private/proxy endpoints were intentionally not copied into this project. Playback, remote-control navigation and TV layout still need device testing.
