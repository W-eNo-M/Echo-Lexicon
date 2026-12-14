# Echo Lexicon

Offline English–Dovahzul word lookup and rune transcription for Windows and Android. Russian and German packs include common spellings and inflected forms, not sentence translation. Unknown words display one `□` per letter. Unlisted capitalized names can be transcribed from Latin or Russian Cyrillic.

The rune copy button and selection copy produce visible `U+E…` codes. Pasting them into a translation field displays rune characters while the clipboard keeps the codes. On Windows, drag the title bar or use its system menu to move the one-third-width window left, center, or right.

| Location | Contents |
| --- | --- |
| `lib/`, `android/`, `windows/` | Application source |
| `assets/ui/`, `assets/references/` | Interface artwork and original mockups |
| `docs/requirements/` | Application specification |
| `docs/sources/` | Dovahzul reference PDF and original icon archive |
| `language_packs/` | Optional System Language ZIPs |
| `packaging/` | Windows installer definition |

Use Flutter 3.50.2: `flutter pub get`, `flutter analyze`, `flutter test test/critical`. To build, use `flutter build windows --release` or `flutter build apk --release`.

Public downloads are on the `release` branch. `development` and `working` are local branches; GitHub does not support private branches in a public repository. To collaborate privately, use a separate private remote. The public branch intentionally includes source, so changes published there are visible regardless of the original branch.
