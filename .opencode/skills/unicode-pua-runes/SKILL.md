---
name: unicode-pua-runes
description: Source rune table, Echo Lexicon PUA proposal, and font safeguards
---
Use the 34-rune table on printed PDF page 6. U+E000–U+E021 in table order is a proposed project mapping, not a PDF mapping; obtain approval and verify the font cmap before finalizing. Encode longest matches first (`u'u` and `uu` share a rune), decode from one central table, preserve separators, and mark unknowns `□`. Check font rights before bundling.
