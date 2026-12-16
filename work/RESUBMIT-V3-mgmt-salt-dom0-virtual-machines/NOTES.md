# Lane notes: RESUBMIT-V3-mgmt-salt-dom0-virtual-machines

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:05Z
guide read: qubes-mgmt-salt-dom0-virtual-machines 2026-12-16T05:01Z
model of this lane: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL), Fable 5.2 access constrained (writer gate)

## PR #101 state read 2026-12-16T05:00Z (GITHUB-SNAPSHOT, taken hourly)
- open, head 400dd3cbb7e2f77a5b4c4f79e71c40dd89ff7561 on fix/sys-gui-quote-password-and-lock, base main (e0836d5424d9, upstream main tip, merge-base equal)
- one commit, 2 files, +10 -6; no reviews, no comments, no labels
- issue QubesOS/qubes-issues#11389 is ours; a pending issue-edit item (RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389) mentions that #101 also replaces the 123456 default

## Owner note (C1.2)
- Owner: the two pillar files pillar/qvm/sys-gui-vnc.sls and pillar/qvm/sys-gui-gpu.sls; they turn the dom0 shadow field into YAML text. The YAML scalar is emitted at the `password-hash:` line of each.
- Existing helper: Salt's `|yaml` filter (used for lists in qvm/sys-usb.sls, sys-net.sls, sys-audio.sls). For a scalar a plain single-quoted YAML string is the simplest form; crypt(3) hash fields never contain a single quote.
- Siblings: pillar/qvm/sys-gui.sls has no password hash (checked: grep password pillar/ -> only the two files).
- Places this patch will change: the `password-hash:` line of the two files. Nothing else.

## Duplication count (C3.7)
- `getent shadow` expression: 2 places on base, 2 on head (pre-existing per-file duplication, not ours to fold).
- unquoted `{{ password_hash }}`: 2 on base, 0 on head.
