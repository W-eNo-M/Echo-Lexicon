# Echo Lexicon agents

Read `Echo Lexicon.txt` before changing application behavior. Use one main coordinator, `echo-coordinator`; delegate only bounded tasks with explicit allowed files and review changes before integration. Keep all source resources in the root; never overwrite them without approval. Work in small stages, with only relevant critical checks and concise reports.

During bootstrap do not implement the translator, generate rune images, create language ZIPs, or distribute extracted fonts. `language_packs/` is ZIP-only. The application defaults to manually selected English, uses Full Dictionary only, and bundles Dovahzul data rather than putting it in System Language ZIPs. The user authorized local repository work, including commits, but reserves the push to themselves; never push without explicit approval.

Approved decisions: fixed Windows window size is 720×1608; use the proposed Echo Lexicon PUA mapping U+E000–U+E021 in printed PDF table order. The user confirms the fan-made Dragon Alphabet font is free to distribute; inspect its actual embedded cmap and suitability before bundling or remapping it. Local `main` tracks `origin/main` and preserves its existing README/history; the user will handle Git push.

PDF inspection: embedded subset `ABCDEE+dragon_alphabet` (font xref 9) uses Latin/digit cmap entries, not the proposed PUA range. Do not claim direct PUA support; check all 34 glyphs against the printed table and prepare a verified PUA-compatible rendering resource in a later implementation phase. No font has been bundled during bootstrap.

The 34 table labels each resolve to a distinct glyph in the embedded font; none map to the proposed PUA range. The PDF is the source of rune glyph identities, not the application's Unicode assignments.
