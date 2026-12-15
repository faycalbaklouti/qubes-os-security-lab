# codewhitesec/qubes-keepass: VERDICT

Recommendation: SUBMIT (PR only; it fixes the existing open issue #10). `[low priority]` opinion: yes
(functional bug, no security impact).

## Facts
- Upstream: https://github.com/codewhitesec/qubes-keepass, default branch `main`,
  HEAD `cd22a3850988360c788c8aa3b24f31e185db86a9` (2025-02-28, v1.2.2), unchanged since the audit.
  Not archived. Maintainer qtc-de merged releases in 2023-2025 and answered issue #10 in Mar 2024.
- Open issue #10 (2024-01-26): tool doesn't work on xfce4; maintainer: "I never tried to use it with XFCE
  but I would have expected it to work". No fix since. Open PR #11 (TOTP) is unrelated.
- README documents i3 only. No CONTRIBUTING, no AI policy, no DCO/CLA.

## What breaks, for whom
On Xfce (the default Qubes desktop), `get_id()` uses `${ID##* }` on xfwm4's two-value
`_NET_ACTIVE_WINDOW` output and returns `0x0`; the script finds no `_QUBES_VMNAME` and silently does
nothing. Every Xfce user of the tool is affected; i3 users are not. Functional bug, no attacker.

## Fix
`patch/0001-Find-the-focused-window-on-Xfce.patch` (on `cd22a385`, +3/-1, 1 file): take the first id
after `# ` and cut at `,`. Commit `1be60932c4bd` in `work/` (unsigned).
The tracker's bundled patch (`c3-community-salt-split-tools/codewhitesec__qubes-keepass.patch`, 44+26 lines
across 2 files) also replaced `xprop | grep` parsing, added VM-name validation and changed the vault-side
`trust_level` handling; those parts showed no security impact (`qubes-guid` sets labels 1..8; crafted window
titles only make the lookup fail) and were dropped.

## Evidence (tier: container harness with real window managers; not live dom0)
Fedora 41 container `localhost/l3c-f41-xfce-i3`: Xvfb, xfwm4 4.18.0-5.fc41, i3 4.24-3.fc41. A focused
xterm carries `_QUBES_VMNAME=work`, `_QUBES_LABEL=3`; `qvm-check`/`qvm-run` are recording stubs.
`tests/kp-test.sh`, `tests/fix_kp.py`; logs in `logs/`:

| WM | pre-fix | post-fix |
|---|---|---|
| xfwm4 (Qubes default) | FAIL: `local ID=0x0`, no `qvm-run` | PASS: `qvm-run --no-shell vault ... work --trust-level 3` |
| i3 (README) | PASS | PASS |

`logs/shellcheck.log`: no new shellcheck warnings (6 pre-existing). Not tested in a live dom0 (lab dom0
transport timed out during this lane) and not end-to-end with KeePassXC/rofi in the vault qube.
