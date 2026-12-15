# RESUBMIT-CODE-video-companion-w2 lane notes

Host: aws2 (<lab-host> boot_id f5499e3c-8777-430a-b19c-e05bdad32330). Lane dir on the lab host: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-video-companion-w2/
Model: the writer gate started this lane on Claude Opus 5.5 (family.note: "Fable unavailable at start ... writer model anthropic/claude-fable-5-2 -> anthropic/claude-opus-5-5"). Per the 15 Dec rule, Opus 5.5 writes in place of Fable 5.2 and is named as author everywhere.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-15T13:45:00Z
  89ff5616 qubes-code-quality/SKILL.md
  f4e23140 qubes-description-quality/SKILL.md
  ce0062ea clear-human-communication/SKILL.md
  c4bf7894 qubes-submission-council/SKILL.md
  0ced2dc8 qubes-code-quality/references/repos/qubes-video-companion.md
guide read: qubes-video-companion 2026-12-15T13:45:00Z (references/repos/qubes-video-companion.md and families/agent-dom0.md)

The session's later messages are answered by `ai-gateway-anthropic/claude-opus-5-5` (the retry engine moved off the direct `anthropic/` route around 14:3x UTC). That is the same model and family, Claude Opus 5.5.

## Base and records

- `main` `b9a06e94a758964304aa1cdee7e821c888cecc3b` (24 Aug 2026), also the base of both PRs. `release4.3` (`59c77ad4`) has the same `core3ext/qvc/__init__.py` and `sender/webcam.py`.
- GitHub data from the lab snapshot (`GITHUB-SNAPSHOT`, taken 2026-12-15T13:08:50Z): #48 and #49 have no review and no comment; QubesOS/qubes-issues#11380 and #11381 have labels only. No reply is owed, so no `reply.txt`.
- No duplicate: `docs/submissions.md` lists only these two PRs and the two issues for this repository; JUDGE-QUEUE has no item for them.

## PR 48 (keep the code, new commit message)

Owner note: (1) `Webcam.__init__` parses the qrexec argument; (2) its idiom for a bad argument is print plus `sys.exit(1)` (3 places); (3) sibling `qvc.WebcamDetach` refuses other ports with `exit 2`; (4) places changed: one line.

Hunk: `+ sys.exit(1)` after the existing "Unsupported webcam port" message, because `4dcf565` says the sender should "refuse others" and every other bad argument there exits.

Duplication: `sys.exit(1)` in `__init__`: 3 on base, 4 on head, one per distinct argument check (the idiom, not copied logic). "Unsupported webcam port": 1 and 1.

shortstat against `main`: PR head `1 file changed, 1 insertion(+)`; revision the same; tree `2f7bda2e` unchanged, new commit `1dd8d145`.

## PR 49 (rewrite)

Owner note: (1) `_get_parent_device()` owns the parent value and `formats` owns the format values, both untrusted QubesDB input from the backend qube; (2) the file's pattern for identifiers is a full-match bytes regex then decode (`attachment` with `connected_to_re`), and `format_re` with its warning branch rejects bad formats; (3) the only sender (`scripts/udev-handler`) writes `usb:<sysfs name>`, and a USB device has no parent; (4) places changed: the import list, the module regexes, `_sanitize` (deleted), `_get_parent_device`, `formats`.

Hunks (C0.1):
1. `-import string`: its only user, `_sanitize`, is deleted.
2. `+parent_re`: the full-match allow-list for the parent, next to the file's other regexes. Bounds: the kernel's USB names (`"%d-%s"`, bus number below `USB_MAXBUS` 64, `char devpath[16]`).
3. `-_sanitize` (14 lines): no caller after hunk 4.
4. `_get_parent_device`: match the raw value in full before using it, decode only matched bytes, and split on the one colon the regex allows.
5. `formats`: `errors="replace"` so the existing `format_re` check and its warning reject a non-ASCII value instead of `decode` raising; wrapped for the 80 columns of `.pylintrc`.

Duplication counts (C3.7):

| Expression | main | PR head 8cc65e2 | revision dc1cc656 |
|---|---|---|---|
| `log.warning("Invalid format")` | 1 | 2 | 1 |
| `_sanitize` (definition + calls) | 2 | 1 (definition only, dead) | 0 |
| module-level full-match regexes | 4 | 5 | 5 |
| `.decode("ascii"` | 3 | 4 | 3 |

The fifth regex is a new field, which the guide says reuses this pattern.

Must keep working (C1.5): a webcam with a valid USB parent shows the parent's details; a webcam with no parent is listed; the formats the real sender publishes are all listed; `on_device_pre_attach_webcam` and `on_device_assign_webcam` still validate the user's format option with `format_re` (unchanged); `device_id` still comes from the parent.

shortstat against `main`: PR head `1 file changed, 15 insertions(+), 5 deletions(-)`; revision `1 file changed, 8 insertions(+), 20 deletions(-)`.

## CI and lint (15 Dec, Fedora 44 container, shellcheck 0.11.0, pylint 4.0.5; `work/build/logs/lint.txt`)

CI's two commands on `main`, the #48 commit and the #49 commit: shellcheck exit 0, pylint 10.00/10 exit 0 on all three. For information (not in CI), pylint `-E,W,unused-import` on `core3ext/qvc/__init__.py` with qubes-core-admin 2f4ebb5d on the path: the same four messages on `main` and on the #49 commit (W1514 `open` without encoding, E1101 `on_device_attach_webcam`, W0107 `pass`, W0613 `event`), none in changed lines.

## Lab incident, dom0 lab (`ssh dom0`), 15 Dec

The first run (14:44:59Z) broke at its first step: piping the RPMs into `qvm-run` fed the tar stream to the qube's shell. The stock arm's result (exit 127, 0 bytes) is therefore void. I stopped the run with `pkill`. Its EXIT trap cleaned up while `t49.sh` was still starting, so the qubes and the policy file were removed, but `qubes-video-companion-dom0-4.3.5-1.vcw2base.fc41` (main b9a06e9) stayed installed from 14:48:35. qubesd ran with its webcam extension from 14:48:37, and two other lanes started on that host at 14:51.

What was done:
- a NOTE in that host's SWAP.log at 14:57:04Z;
- the package left unchanged while their runs hold the LOCK;
- `fix-leftover.sh` queued under `flock -w 14400 /root/e2e/LOCK`: rpm -e, qubesd restart when no qube operation runs, END line.

The log of the interrupted run is `logs/run-attempt1-dom0lab-interrupted.log`. The scripts were fixed: the RPMs are copied with a one-line `cat`, the install is checked (release tag and `/dev/video0`), cleanup stops the child scripts first, and `run.sh` refuses to start where the package is already installed. The rerun is on aws3-lab-dom0.
