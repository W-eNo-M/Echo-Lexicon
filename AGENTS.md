# Echo Lexicon agents

Read `docs/requirements/application-specification.txt` before changing application behavior. Use `echo-coordinator` and delegate only bounded tasks. Keep canonical source resources under `docs/sources/` and visual references under `assets/references/`. Preserve source material and Git history.

Do not implement rune-image generation. `language_packs/` is ZIP-only. The application defaults to English and changes language only after manual selection. Dovahzul uses the Full Dictionary bundled with the app.

Approved decisions: Windows occupies one-third of the active monitor's usable width and its full usable height; it can move left, center, or right. Rune assignments are U+E000–U+E021 in PDF table order. Unknown words show one square per letter; unlisted capitalized names use transcription where supported. Keep `development` and `working` local unless a private remote is configured. Publish only explicitly authorized releases to the public remote; never force-push.

PDF inspection: embedded subset `ABCDEE+dragon_alphabet` (font xref 9) uses Latin/digit cmap entries, not the proposed PUA range. The bundled `assets/fonts/dragon_runes_pua.ttf` is a remapped copy with all 34 verified rune glyphs at U+E000–U+E021. The PDF is the source of rune glyph identities, not the application's Unicode assignments.
