# Prose round 1 (cut-only) responses - RESUBMIT-V3-linux-utils-PR-156-prose

Result: clean (GPT 6.3 Astra cut and reader; writer Claude Fable 5.1 via prose_writer.py, structural edits before
the round by Claude Opus 5.5: removed a stray "Title:" line, moved `Related to` below the folds, split the trace
lines into one fold per run, added the disclosure sentence, split one semicolon sentence, "payload" as in commit 3).

Final files: PR-156/body.md and PR-156/title.txt. title.txt is the cut title unchanged (0 cuts).

## Cuts

All 9 cuts taken as they are. Nothing a cut removed is restored: the 1.6/1.7 s and 0.44/0.60 s figures are in the
bold Testing and verification fold, and the packaging details are in the diff.

## Reader answer 6 (sentences it would skim)

- "libqubes-rpc-filecopy now links zlib." kept: the new runtime dependency is a packaging fact a maintainer needs.
- "RPM and Arch add a build dependency." deleted (the diff shows it).
- "Debian already has it." deleted (same).
- "The first commit's new checksum test also passes on main." deleted (the commit shows it; the fold's unit result
  stays on the proof page).

## Changes after the cut (one line each)

- Collapsed two double spaces left by the cut ("byte.  Backup", "files.  gptfixer").
- "Every template and dom0 ship zlib." -> "dom0 and the Fedora and Debian templates already have it.": the proof page
  lists zlib only for dom0, the Fedora 44 template and the Debian 13 template; "every template" was wider than the
  linked evidence.
- Deleted "Fedora ships zlib-ng, which uses CPU acceleration.": the acceleration is not shown on the proof page.

## Reader answers 5 and 7 (no change)

- Extra CPU of an unpatched sender, compatibility both ways, backup restore: covered in the Testing fold and the
  second trace fold; all five rounds and the elapsed times are on the proof page (followup.log, README tables).

style-check --kind pr-body on the final body and title: 0 failures, 0 warnings (184 visible words).
