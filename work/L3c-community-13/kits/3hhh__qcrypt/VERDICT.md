# 3hhh/qcrypt: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact). `[low priority]`: would be yes if ever sent.

- Upstream https://github.com/3hhh/qcrypt `master` HEAD `149df8b327e2858bf6317e2f2823dbdb43d0972f`
  (2026-01-02, "support Qubes OS 4.3"), unchanged since the audit. Maintained (one-person project,
  1 open issue from 2021).
- Findings still present at HEAD (`qcrypt` line 728 `chmod 666 "$bakFile"`; line 824
  `findmnt ... | head -n1 | xargs umount -A -R`).
- `chmod 666` on the `luksInit --bak` keyfile backup: the file lives in dom0, which is single-user, and the
  backup folder is chosen by the dom0 user. World-readable/writable inside dom0 gives nothing to anyone who
  isn't already dom0. Not a security issue (dom0-on-dom0).
- `cleanClose` unmount fails for mount points containing spaces: functional, only for an unusual
  user-chosen mount point, and the tool then reports failure (non-silent).
- `keyId` regex widening: cosmetic/operator input.
- Nothing here is worth a maintainer's review time. Tracker note: "Not sent upstream: dom0-local file mode
  and a spaces-in-mountpoint corner case; no user or security impact."
