# Body round 2 (prose, cut-only) responses, author Claude Opus 5.5

Why this round: the pre-judge held the item because the fold "this branch, both stand-ins" quoted
`no stand-in ran: no C:\Users\Public\l7b-planted-ran.txt`, which names an internal lane ID. Plan round:
council item RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-holdfix, round 1 (clean). Input to this round: the body of
round 1 with that line removed and the line `7.2.6r172322` removed too (it came from a separate post-install check,
not the installer log, and read as output of `list vms`; plan critic's point).

Critic: openai/gpt-6.3-astra (cut: 7 cuts applied; reader: 0 open points, RESULT clean).

## Cuts
All 7 cuts taken as written. Final body = this round's cut-body.md, byte for byte.

## Changes after the cut
- First sentence: word order only, to lead with the main clause (style-check WARN T1 framing_opener on the cut
  text): "Before VirtualBox is installed, the Windows installer runs ... instead of the real program." became
  "The Windows installer runs ... instead of the real program while VirtualBox is not installed yet." Same facts.
Nothing else changed. No fact restored: the cuts kept the behaviour change and its cost, the two mechanisms, the untested cases
and the proof link. Dropping the helper name `System32Exe()` loses nothing a reviewer needs; the diff shows it.

## Reader points
- 5, existing installs outside the default folder: the visible limit; not tested, no maintainer asked. The body
  claims nothing about upgrades of such installs.
- 5, current directory vs installer directory and msiexec: both mechanisms are named; the stand-ins sat in Downloads,
  the launch and installer folder, which covers both; a stand-in msiexec.exe is listed as untested.
- 6, "Elsewhere it searches only PATH.": kept as cut; it states that non-Windows keeps its search, a behaviour fact.
  The disclosure sentence always stays.
- 7: the spoiler and folds show the stand-ins ignored, the normal install and the Gateway start; existing installs
  outside the default folders are the stated limit.

Style check on the final body (`--kind pr-body --repo Whonix/Whonix-Installer --title <title.txt>`): see SUMMARY.md
of the lane for the result.
