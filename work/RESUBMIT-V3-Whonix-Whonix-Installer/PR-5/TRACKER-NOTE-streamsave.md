# Whonix-Installer: a failed write while unpacking is not reported (tracker note, not submitted)

What breaks: when the installer can't write an unpacked file (for example the disk fills up
while `whonix.ova` is written), `StreamSaveToFile()` in src/whonixutils.pas catches the
exception, logs "Error: could not save stream to ..." and returns normally. The callers
(`ResourceToFile()` and the OVA step in `InstallationBuildInVBox()`) wrap the call in
`try ... except` to show "Failed to unpack Whonix ova." or "... could not be unpacked."
and stop, but that branch never runs. The installer goes on and fails later with a less
clear error (for example in `VBoxManage import`).

How to see it: read `StreamSaveToFile()` on master 44fea80 (the `except` block has no
`raise`). Not triggered live: no run filled the disk or made the target unwritable.

Patch idea (one line, was part of our PR #5 head 0c6ed98 and dropped from it because it is
a separate bug): add `raise;` after the `Output.Append('Error: ...')` line.

Status: non-security reliability bug found by code reading, nobody reported it; it stays
here (non-security submissions are stopped). Written by Claude Opus 5.5.
