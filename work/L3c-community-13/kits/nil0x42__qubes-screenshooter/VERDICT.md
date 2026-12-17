# nil0x42/qubes-screenshooter: VERDICT

Recommendation: SUBMIT (PR only, referencing existing issue #3). `[low priority]` opinion: yes
(privacy/OPSEC bug in an opt-in dom0 tool; no attacker, no isolation break).

## Facts
- Upstream: https://github.com/nil0x42/qubes-screenshooter, default branch `master`,
  HEAD `8ac06ad8e06a56d710f1b2b40d07395c57651de7` (2024-11-28), unchanged since the 2026-12-09 audit.
  Not archived. Last maintainer commit Nov 2024 (fixed issue #1, merged docs PR #2). 18 stars.
- Open issue #3 (2026-05-31, no reply): "stripping EXIF info & window borders ... not working"
  on a Fedora 41 dom0 (ImageMagick <public-ip> installed; `xwininfo` not listed in the reporter's `rpm -q`).
- No CONTRIBUTING, no AI policy, no DCO/CLA.

## What breaks, for whom
The tool's main promise (README "Features": strip window borders so the qube name and label color don't
leak, strip EXIF) silently fails when `xwininfo` or ImageMagick is missing or `mogrify` fails: the
unstripped screenshot is still moved to the qube and a success notification is shown. The README tells
Qubes 4.2 users to install `xwininfo ImageMagick` in dom0 (neither is pulled in by qubes-meta-packages;
source reading), so users who skip that step, or later remove a package, get unstripped screenshots.
Not a Qubes security boundary issue: the user's own screenshot goes to a qube the user chose. It is a
user-visible privacy/OPSEC bug in an opt-in tool.

## Fix
`patch/0001-Don-t-send-the-screenshot-if-stripping-fails.patch` (on `8ac06ad8`, +19/-3, 2 files):
check `$?` after `xwininfo` and the return of each `mogrify`; on failure `notify-send` a message and die
before `qvm-move-to-vm`. Commit `4e93ca415c02` in `work/` (unsigned, author faycalbaklouti noreply).
The earlier tracker patch (`c3-community-salt-split-tools/nil0x42__qubes-screenshooter.patch`, 117+/45-)
bundled VM-name validation, quoting, 1-cardinal `_NET_ACTIVE_WINDOW` and notification escaping; those parts
have no demonstrated impact and were dropped. That patch also did NOT catch the missing-`xwininfo` case
(mogrify accepts the empty `x++` geometry and returns 0); this kit's patch does.

## Evidence (tier: container harness with real tools; not live dom0)
Fedora 41 container (`localhost/l3c-f41-xfce`): Xvfb, xfwm4 4.18.0-5.fc41, xfce4-screenshooter 1.11.1-1.fc41,
ImageMagick <public-ip>-1.fc41. The real `xfce4-screenshooter -w -o <script>` drives the active-window
script; `qvm-move-to-vm`/`qvm-run`/`notify-send`/`zenity`/`qvm-ls` are recording stubs.
`tests/ss-test.sh`, `tests/fix_ss.py`; logs in `logs/`:

| Mode | pre-fix | post-fix |
|---|---|---|
| real (all tools) | PASS, 379x134 sent | PASS, 379x134 sent |
| ImageMagick removed | FAIL, 389x168 with border + metadata sent | PASS, nothing sent, notification |
| xwininfo removed | FAIL, 389x168 with border sent | PASS, nothing sent, notification |

Live dom0 check not done: the lab dom0 transport (`dom0-exec-locked.sh`) timed out during this lane
(2026-12-12 ~07:50 UTC), so whether ImageMagick/xwininfo are installed by default on 4.3.2 is from source
reading and the README only.

## Duplicates / design intent
No PR or closed issue covers this. Failing closed matches the README's stated purpose.
