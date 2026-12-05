---
name: minimal-qa-git
description: Critical regression checks and safe repository workflow
---
Test only changed critical flows: forward/reverse conversion, `□` and punctuation, transcription edits, and valid/invalid ZIPs when implemented. Avoid coverage targets. Inspect Git state before changes; do not reset, clean, overwrite, commit, or push without explicit approval. Report Done | Files | Checks | Blocker.
