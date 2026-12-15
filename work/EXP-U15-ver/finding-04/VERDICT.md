# EXP-U15-04 verdict: confirmed (low), tracker-only

Claim: `fm_shim_frontend.get_path_list_from_uris()` checks for newlines before `Path.resolve()`, so a symlink to a
directory with a newline in its name gets a two-line entry into the dialog. Rated LOW.

Checked
- Function-level on a real Whonix 18 qube with the installed module (3:54.2-1): symlink path returned with the
  newline; with the fix rejected; ordinary directories and symlinks unchanged.
- Upstream's own pytest recipe in a Debian 13 container on master 3e4f1dae: 15 passed; with only the new test, 1
  failed; with the patch, 16 passed.
- By the code the dialog shows its red warning for any path with a character outside 0x20-0x7E, newline included.
  The dialog was not rendered.
- Caller is a same-user program in the same qube. No user report (GitHub, both forums).

Decision: bug:low (hardening). Path: tracker-only (rule 7g). Patch kept: `finding-04/patch/` (check + one test).
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6d6d3a34229cc2f65b234e7c835560f8ea770f64/proofs/Kicksecure__security-misc__fm-shim-symlink-newline/README.md
