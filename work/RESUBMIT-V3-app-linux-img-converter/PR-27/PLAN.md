# PLAN: QubesOS/qubes-app-linux-img-converter#27 rework (code and text)

Writer: Claude Opus 5.5 (this lane). skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:56Z. guide read: qubes-app-linux-img-converter 2026-12-16T05:56Z.

## Problem
The file-manager action `qvm-convert-img.gnome` renames the image with `mv -f "$1" "$1-untrusted"`. If `<file>-untrusted` already exists as a symlink to a directory (e.g. unpacked from an archive), `mv` moves the unconverted image into that directory, replacing a same-named file there, and the conversion then fails. Separately, both scripts pass file names to `qimg-convert-client` (argparse) without `--`, so a name starting with `-` is parsed as an option (`qvm-convert-img -dash.png out.png` fails with "the following arguments are required: DST").

## State of PR #27
One commit 12fb7977 on main a2a93245, 3+/3- in two files, no reviews or comments. The patch lane (EXP-U13-ver) ran about half on Gemini 4 Neon (RESUBMIT-ATTRIB), so every changed line is written again in this lane. The live proof (tracker c7ffea27) installed files whose sha256 equal the PR head's files exactly (gnome 63db8801..., cli fc15f683...), so the proof holds for any tree with the same file contents. The repository has no tests (guide: tests live in qubes-linux-utils, none cover these scripts), so the "tests in their own commits" rule has nothing to move.

Owner: the `mv` line in `qvm-convert-img.gnome` owns the rename; each script's `qimg-convert-client` call owns its argument parsing. Existing helper: none needed (`mv -T`, `--` are coreutils/argparse features). Siblings: `qvm-convert-img` (CLI) has no rename; the Nautilus extension and `qvm-actions.sh` (Thunar) both call the `.gnome` script with an absolute path. Places this patch changes: those three lines; nothing computes the same thing twice.

## Options
A. Keep one commit with both changes, write the same lines again (tree identical), new body only. Pro: smallest churn, brief says keep the commit layout. Con: the commit message needs "too" (two problems in one commit, against QSRC "Never mix different changes into one commit!", code skill C1.6).
B. Two commits, same final tree: (1) `mv -fT` in the `.gnome` script, the bug in the PR title; (2) `--` before file names in `mv` and in both `qimg-convert-client` calls. Pro: one logical change per commit, each commit message explains one thing, final tree and proof unchanged. Con: two commits for a 3-line change; the guide says 70% of PRs here are single-commit.
C. Drop the `--` part (to a tracker note) and keep only `mv -fT`. Pro: strictly one problem per PR. Con: changes the behaviour of an already submitted PR, needs a new live run, and the dash bug then has no route upstream (non-security submissions are stopped).

## Maintainers' preference (evidence)
Qubes coding-style doc (QSRC): "Never mix different changes into one commit!". Most QubesOS repos merge PR commits as written (code skill C5.2), so each commit's message is what lands in history. marmarek merges multi-commit PRs here (e.g. 79807d8 then the version bump; #24 was one commit). No maintainer comment on #27 to follow.

## Choice
B. Final tree identical to the PR head (and to the files the live proof installed), so no new end-to-end run; the PR title stays (it names the main bug); the body is rewritten by prose_writer from FACTS.md with the testing fold cut to the decisive lines.

## Final choice (after council round 1)
C. The council blocked B because it keeps two unrelated problems in one PR (code skill C1.6), and I accepted that. The branch is one commit with `mv -fT` only. The `--` change is the tracker note TRACKER-NOTE-dash.md. Because the tree changed, there is a new three-arm live run on a built package (stock, patched, reverted). The text plan below, minus the dash sentence and with one fold per run, is what prose_writer got.

## Text plan
Visible: what breaks (image moved into another directory and a same-named file replaced, conversion fails), cause and fix in behaviour terms, the dash fix in one sentence. Bold Testing and verification fold: 3-5 sentences (Qubes OS 4.3.2, Fedora 44 qube, stock 1.2.19 vs patched, regression conversions pass, zenity dialog not shown, real-directory case checked with coreutils only, proof link). One plain fold with the decisive before/after lines. Then the AI-assistance sentence.
