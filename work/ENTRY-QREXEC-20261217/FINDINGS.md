# ENTRY-QREXEC-20261217: findings and leads

Lane note, internal. Written by Claude Opus 5.5 (`anthropic/claude-opus-5-5`) on 17 Dec 2026. Row numbers refer to INVENTORY.md. R = `/srv/qubes-lab/runs/completion-20261212`, T = `/srv/qubes-lab/tracker`.

## Result

No security finding and no new security lead. Of the 51 inventory rows, 8 had no line-level record of an earlier review (rows 3, 4, 6, 15, 16, 18, 35, 36). I read each of them, and everything they call with input from the caller, on `main` and `release4.3`, and found nothing that crosses a boundary. One lead came up again and is a duplicate of an item we already filed (L1). The other observations are known DoS-only items, policy rules that have no handler, and ideas I checked and dropped.

## L1: video companion keeps an unsupported webcam port name (duplicate, no new item)

- **Grounds.** Attacker: a qube that is allowed to call `qvc.Webcam`. It controls the service argument. Boundary: caller to the webcam backend (sys-usb, or dom0 with `qvc.Webcam * @anyvm @adminvm ask`). Precondition: Qubes Video Companion is installed (not on a default 4.3.2 dom0 or the lab templates) and the user approves the `ask` prompt. Shown: `webcam.py:39-42` prints "Unsupported webcam port" but keeps the caller's port name. That name then goes into the pidfile name (`:186`) and the QubesDB key `/webcam-devices/<port>/connected-to` (`:191`).
- **Limits.** qrexec arguments hold only `[A-Za-z0-9+._-]` (`qubes-core-qrexec/qrexec/__init__.py:50-51`, `daemon/qrexec-daemon.c:861`, `:1432-1476`), so the name can't leave `/run/qubes` or add a QubesDB path level. The dom0 extension checks names before listing a device (`core3ext/qvc/__init__.py:283-292`). The worst effect is a fake webcam entry in the device list, after the user has approved the call. No security impact.
- **Evidence tier.** Harness: the shipped `sender/webcam.py` (`b9a06e9`, sha256 `265ae20fcbbd0778a054ad2a5d4990634efa098f1c7150aaadde93086db13d88`) ran unchanged. Only its `Service` base class and the QubesDB binding were stubbed, and writes under `/run/qubes` went to a temp dir. Five arguments were tried. With `dev-video1`, `dev-ATTACKER-chosen.name_9` and `dev-x+1+1+1` it keeps the given port name, with `""` and `dev-video0+640+480+30` it keeps `dev-video0`. No live run: the claim is about argument handling, which the harness shows, and the package isn't installed on any lab system.
- **Raw logs.** `logs/qvc-webcam-port-harness.log`, made by `scripts/qvc-harness-run.sh` with `scripts/qvc_webcam_harness.py`.
- **Duplicates.** T/advisories/02-outside-threat-model-worth-fixing/61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem.md item 7; QubesOS/qubes-issues#11380 ("Qubes Video Companion streams video for an unsupported webcam port [bug:low]"); our PR QubesOS/qubes-video-companion#48 ("webcam: exit non-zero on unsupported port IDs", T/docs/submissions.md:95, open in the GitHub snapshot of 17 Dec 19:06 UTC).
- **Proposed kind:priority.** `bug:low`, the same as the filed items. Duplicate of https://github.com/QubesOS/qubes-video-companion/pull/48, so no new item.

## Notes (not leads)

### N1: dom0 notification server has no limit on in-flight messages (known, DoS only)

`notification-proxy-server.rs:130-176` reads frames of up to 16 MiB (`lib.rs:57`) and starts one task per frame with no limit. Each task keeps its message while dom0's notification daemon renders it. The shipped `release4.3` server (`3000dbc`) has the same loop. A qube can therefore use up memory in the dom0 GUI session, but it can't read or change anything. This is DoS only, which Qubes does not classify as a security issue. Already recorded as DOM0-BOM-02 (T/audit/tcb/dom0-bom-remaining-tcb.md:91-125), and the second pass placed it outside the threat model (T/verification/adversarial-review/07-second-pass-hostile-review.md). No new item.

### N2: Whonix policy rules with no handler

`80-whonix.policy` allows `sdwdate.Connect`, `sdwdate.ConnectCheck` (workstation to gateway) and `whonix.NewStatus` (`@tag:anon-vm` to `@tag:anon-gateway`). None of the three has a handler in the Whonix 18 templates (T/proofs/QubesOS__templates__debian-minimal-gnome-comparison/inventory/whonix-gateway-18/rpc-hashes.txt and the workstation list). `sdwdate-gui` removed `whonix.NewStatus` on purpose (`debian/sdwdate-gui.maintscript:6`). A call fails at the target, and only the gateway itself could add a handler that accepts it. No impact. At most this is a cleanup note for the tracker. It isn't worth a maintainer's time, and non-security submissions are stopped.

### N3: known DoS items in `icon-receiver`

A 2048x2048 icon makes a `ChangeProperty` larger than the X server accepts (T/audit/phase1/gui-daemon.md:58-64, F4). `release4.3` also lacks the per-qube connection limit (R/EXP-U5/finding-03/report.md, QubesOS/qubes-issues#11202 backport). The numpy conversion added on both branches (`icon-receiver:291-301`) adds nothing new to either. No new item.

## Ideas checked and dropped

| Idea | Why it holds up |
|---|---|
| A Whonix workstation takes all 64 client slots of the gateway's `sdwdate-gui` server (`sdwdate_gui_server.py:79`, `:1240-1247`) | Under Qubes, a new connection with an existing name kicks the older one (`:1171-1183`). The name is the qrexec source qube, which the agent writes in the header (`libqrexec/exec.c:823`, `:886-889`). So one workstation keeps at most one connection |
| A workstation sends `set_client_name` to pose as another qube or the gateway | The header name is set first, and any later name change gets the client kicked (`:405-415`). A header without a source part leaves the name unset, but the gateway's qrexec agent always writes one for a qrexec caller |
| HTML or markup injection into the gateway's status window | The free-text message is sanitized when shown (`:826`), and both widgets use `Qt.TextFormat.PlainText` (`:678`, `:683`). Octal escapes decode only to printable ASCII or newline (`:464-474`) |
| A qube forges another qube's notification or reads its button clicks | Replace IDs and click or dismiss events are mapped per connection (`lib.rs:581-599`, `:616-620`). The server never subscribes to inline replies (`server.rs:32-33` subscribes only to closed and invoked) |
| Markup, file paths or sounds reach dom0's notification daemon | The body is escaped (`lib.rs:721-742`). Icon and app name are fixed by dom0 (`:634-640`). Only `urgency`, `resident`, `suppress-sound`, `transient`, `category` and `image-data` can be set (`:661-720`); `image-path`, `sound-file` and `desktop-entry` are never passed |
| `qubes.GetDate` relays the clock qube's raw output to every caller | The relayed bytes reach only parsers that accept a 26 or 36-byte UTC date, after a date floor, and call `date` with an argv list: `qubes-core-agent-linux/qubes-rpc/qubes-sync-clock:28-63` in the caller and `qubes-core-admin/qvm-tools/qvm-sync-clock:44-76` in dom0 |
| A template-based qube sets `supported-rpc.*` features (no early return in `supported_features.py:76-106`) | It sets them only on itself, with value `"1"`. R/EXP-U7/covered-clean.md:91 already covered keys that contain `/` |
| `main`'s misc API dropped the explicit checks for the target being dom0 and the argument being empty (`misc.py:36-41`) | The decorator enforces both (`qubes/api/__init__.py:301`, `:306`) |
| The numpy icon conversion overreads or mis-sizes the buffer | `numpy.frombuffer` works on the buffer `qubesimgconverter` already sized from the checked dimensions. Arithmetic on a `uint32` array can only raise and end that one connection |

## Ranking by worst plausible severity

Nothing that remains crosses a confidentiality or integrity boundary. In order of worst plausible effect:

1. N1, notification flood: dom0 GUI session memory, availability only (known, DOM0-BOM-02).
2. N3, `icon-receiver` DoS items: dom0 icon updates stop for every qube (known, F4 and EXP-U5-03).
3. L1, fake webcam device entry after the user approves a prompt, opt-in package (known, #11380 and #48).
4. N2, policy rules without handlers: no effect.

## Not reviewed here

- `admin.*` (row 29): the sibling lane ENTRY-ADMINAPI-20261217 owns the Admin API split.
- `qubes.WaitForSession` in dom0 (row 25): denied for every non-dom0 caller, so unreachable.
- `qfile-unpacker.c` on `main` (`240165e7`): it serves `qubes.Filecopy` into ordinary qubes, so it is outside this lane's target list. No record names the commit. Suggested for the next upstream delta review.
