# R11391 – ryrona2 question 14:09 UTC on QubesOS/qubes-issues#11391

Decision: NO ANSWER NEEDED.

Reason: ryrona2's 14:09:47Z comment asked what "a compromised UpdateVM can still ... pick any
validly signed package from keys already in dom0's rpmdb" means, whether the UpdateVM can get an
unintended but validly signed package installed, and whether dom0 checks that the file data
belongs to the package it requested. faycalbaklouti already replied at 14:19:59Z, ten minutes later.
That reply covers each part:
- renaming doesn't work: dom0 runs createrepo_c on the received RPMs itself and builds metadata
  from the signed headers, so filenames and remote repodata are never trusted
- an unintended signed package is possible: a newer build from the testing, unstable or Fedora keys,
  Obsoletes, Provides on install, holding back updates, or serving an older build that's still
  newer than the installed one
- interactive qubes-dom0-update shows package names, but the GUI and Salt pass -y
- correction: dom0 updates go through the UpdateVM and qubes.ReceiveUpdates, not qubes.UpdatesProxy
- scope: source review plus a dnf5 container check, no end-to-end attack

There are no newer thread comments after 14:19:59Z (checked at lane time). Another reply would only
add noise.

Linked PR QubesOS/qubes-builderv2#273 is open and not merged. It has no human review comments,
only codecov.

No draft written.
