# System Language ZIP v1

An archive is a ZIP of exactly four root-level UTF-8 files: `manifest.json`, `ui.json`, `to_english.json`, `from_english.json`. No directories, extra files, executables, fonts, rune tables, Skyrim dictionaries, or online services are permitted. ZIP entries must use store or deflate, ASCII filenames, no encryption, no data descriptors, no ZIP64, no executable permissions; only standard Info-ZIP extended timestamp (UT) extra fields are accepted. Each entry is at most 1 MiB; total uncompressed content at most 3 MiB; ZIP at most 4 MiB. ZIP inflation ratio is at most 200:1. This deliberately narrow format also prevents traversal and duplicate entries.

`manifest.json` example (hashes here are placeholders; compute SHA-256 over the exact UTF-8 bytes of each file):

```json
{
  "languageId": "de-DE",
  "displayName": "Deutsch",
  "packageVersion": "1.0.0",
  "schemaVersion": 1,
  "minEngineVersion": "1.0.0",
  "maxEngineVersion": "1.0.0",
  "license": "State the license of the supplied data",
  "source": "Identify actual data sources and coverage",
  "files": {
    "ui.json": "64 lowercase hex digits of SHA-256",
    "to_english.json": "64 lowercase hex digits of SHA-256",
    "from_english.json": "64 lowercase hex digits of SHA-256"
  }
}
```

The three data files are nonempty JSON objects with string keys and values. `ui.json` maps application UI keys to localized labels; missing UI keys fall back to bundled English. Translation files map **lowercase individual words** to their local equivalents (no keys containing whitespace); `to_english.json` uses package-language keys and English values, while `from_english.json` uses English keys and package-language values. Match is case-insensitive and keeps spaces, punctuation, and line breaks; unmatched words become `□` (U+25A1 WHITE SQUARE). These finite tables do not provide general grammar or full translation coverage. Do not claim more coverage than the sourced entries support. License and source must describe actual data rights before producing Russian or German packages.

Use `LanguagePackStore.inPrivateStorage(engineVersion: '1.0.0')`, `install(File)`, `installed()`, `load(id)`, and `remove(...)`. Use `LanguagePackCatalog(store, englishUiMap)` and `await catalog.refresh()` at startup. UI calls `catalog.localized(key, languageId)`; translation stages call `systemToEnglish(text, languageId)` and `englishToSystem(text, languageId)`. `en-US` always passes input through unchanged and UI falls back to the bundled English map. A missing non-English pack raises `LanguagePackException` for conversion; do not silently translate with the wrong language. Installation does not select a language. The caller persists a manually chosen language ID; removing the active language requires confirmation and a `selectEnglish` callback that persists English **before** deleting the pack. If startup finds a missing or invalid selected pack, caller must persist `en-US` instead. No language ZIPs are generated during bootstrap.
