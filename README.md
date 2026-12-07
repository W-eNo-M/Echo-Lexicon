# Echo Lexicon

Offline English–Dovahzul word lookup and rune transcription for Windows and Android. Russian and German packs provide a limited word list, not sentence translation. Unknown words display as `□`.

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
