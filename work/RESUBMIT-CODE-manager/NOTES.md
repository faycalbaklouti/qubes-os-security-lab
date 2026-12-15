# RESUBMIT-CODE-manager lane notes

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review 2026-12-15T13:28:18Z
guide read: qubes-manager (references/repos/qubes-manager.md, families/desktop-ui.md) 2026-12-15T13:28:18Z
writer model: anthropic/claude-opus-5-5 (writer gate replaced claude-fable-5-2 at 2026-12-15T11:55:07Z, family.note)

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review qubes-manager guide desktop-ui bun github omo-relay coding-agent-sessions git 2026-12-15T14:38Z

Recovery and verification: openai/gpt-6.3-astra. The transcript records Claude Opus 5.5 writing the two draft commits and their messages. They were drafted while round 2 was outstanding. No approval is implied.
Local boot ID: f5499e3c-8777-430a-b19c-e05bdad32330. Lab storage boot ID: 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725.
The PR snapshot and diff still match the copies on the lab host. The tracker lists #484. The only queue match, IF3-qubes-manager-10996-pr, targets a different issue. The maintainer's request to remove ctypes was answered in comment 7586434058 on 10 December. No subsequent review or request appears in the snapshot.

The current plan supersedes DECISION.md's tentative deletion of `.metadata`. Round 1 identified a lost ordering check. The Opus draft keeps a timestamp and clears `.image`. It does not use `ctypes`. No code on the public branch changed.

Draft counts, base 55a87fe to 0ae109f, production clipboard writer:

| Expression or operation | Base | Draft |
| --- | ---: | ---: |
| UTF-8 encode of `text` before the lock | 0 | 1 |
| Encoded length compared with the limit | 0 | 1 |
| Write `.bin` / write `.source` | 1 each | 1 each |
| Truncate `.image` / write `.metadata` | 0 each | 1 each |
| Compute event time | 0 | 1 |
| Acquire / release the lock | 1 each | 1 each |

Mechanical warnings for the draft:

- Size: 47 non-test lines, including a literal record for the line-oriented reader and two packaging entries.
- prod-copy at lines 41 and 50: the checker matches the repeated line structure of two parts of that record. The keys differ.
- prod-copy at line 67: the new size warning uses the same translated title as the existing access and lock warnings. The messages differ.
- same-stmt at line 69: `QCoreApplication.translate("Clipboard", "Warning!")` follows the existing Qt translation pattern.
- Both commit subject prefixes: `clipboard:` names the edited module and matches the PR's current subject, though it is absent from the checker's sample.
- Test build: the test spec has no changelog entry for RPM's source date. The build exited zero. The production module and test SHA-256 values match the draft.

Round 2 began waiting at 14:17 UTC. At 14:41 UTC all 48 critic slots were occupied, with 79 councils in progress. The scheduler reserves 6 slots for other work. No capacity settings were changed.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review qubes-manager guide desktop-ui bun github omo-relay coding-agent-sessions git programming 2026-12-15T15:10Z

Recovery by openai/gpt-6.3-astra. The 14:13 UTC snapshot still matches the saved thread and diff byte for byte. At 15:09 UTC round 2 had a prompt and no verdict. The lab service was waiting on the shared package lock with an empty log and the stock Manager RPM installed.

## 15:20-15:40 UTC, Claude Opus 5.5 (transcript: the latest assistant messages are claude-opus-5-5, after 85 from gpt-6.3-astra)

skills loaded: qubes-code-quality (full) qubes-manager guide (full) qubes-submission-council 2026-12-15T15:38Z

- Round 2 (plan): at 15:21 only the Gemini 4 Neon critic had a slot (since 15:11); GPT 6.3 Astra and Gemini 4 Carbon were waiting, 47 of 48 slots in use. Across all councils that finished between 14:43 and 15:23 UTC, Gemini critics often timed out but also returned valid critiques, so a clean round is possible.
- Round 2: the Gemini 4 Neon critic timed out at 15:26 (empty answer, 900 s). In the councils of the last five hours, about half of all Gemini critiques timed out and the valid ones took a median of about 630 s.
- Round 3 (patch) started at about 15:31 UTC on `PR-484/draft-484.patch` (`git format-patch` of both commits, sha256 ad6d5902b66d), with PLAN.md, EVIDENCE.md and TESTS.md as context, while round 2 is still out. If round 2 changes the plan, round 3 is redone.
- Record format: `DOM0_COPY_METADATA` has the same 16 keys, order and layout as qubes-guid's `save_clipboard_metadata()` (qubes-gui-daemon main 4d8c2519, `xside.c` 861-895). qubes-guid's `load_clipboard_metadata()` zero-fills missing keys and needs balanced braces; qui-clipboard's reader indexes 11 keys directly and its own dom0 writer writes all 16. Details in `PR-484/TESTS.md`.
- Labs: perf2bm `/root/e2e/LOCK` at 15:21: held by another lane's script for 72 min, one waiter ahead of ours (39 min), ours (34 min), two behind. perf3bm had six processes on its lock and none of the GUI builds from `main` that the run needs (`/root/e2e/L2` is missing), so the run stays on perf2bm.
- Live run 1 got the locks at 15:38:55 UTC. With the draft RPM (`clipboard.py` sha256 b7581fb0950f) and the stock 4.3 GUI packages, the Log Viewer copy wrote the 471-byte log, `.source` dom0, `.image` 0 bytes and the dom0 record (`xevent_timestamp` 446865226). The run then hung at the first paste: the in-qube helper stays in the foreground for 300 s and `qvm-run` waited for it, so the paste key was never sent. I stopped that `qvm-run` at 15:42; the script's own cleanup restored the stock RPMs (headers match, `rpm -V` clean) and removed rcm484-b (SWAP.log 15:43:50). Log: `PR-484/logs/live-1-stuck.log`.
- `live484.sh` fixed (sha256 c3c7b96942c9): helpers start in the background as in the original proof's `tclip.sh`, copy and paste results are waited for (bounded) instead of read at once, and the oversize screenshot waits for the warning dialog. Run 2 queued at about 15:50 behind the lock, which another lane took at 15:44.
- Hold: #484 is `bug:mid` with no demonstrated security impact, and the only maintainer request (no ctypes) was answered on 10 Dec. Under the 14 Dec stop on non-security submissions, nothing goes into `JUDGE-QUEUE/items/`; the branch, push notes and facts stay in the lane dir.

## 16:10-16:40 UTC, Claude Opus 5.5 (after a context compaction)

skills loaded: qubes-code-quality qubes-manager guide (references/repos/qubes-manager.md, now installed) qubes-submission-council qubes-description-quality 2026-12-15T16:37Z

- Live run 2 (perf2bm, boot_id 2b9452b8, KSM off) got both locks at 16:12:17 UTC. With the draft RPM (`clipboard.py` sha256 b7581fb0950f) and the stock 4.3 GUI packages, the Log Viewer copy wrote the 471-byte log, `.source` dom0, `.image` 0 bytes and the dom0 record (16 keys, `xevent_timestamp` 448866871, `sent_size` 471, `buffer_size` 256000). The run then stopped with exit 124: the paste helper's window in the freshly started qube did not appear within the 12 s window search, so the paste key was never sent. The cleanup restored the stock RPMs (headers match, `rpm -V` clean) and removed the qube (SWAP.log 16:12:59). Log: `PR-484/logs/live-2-helper-timeout.log`; shot kept on perf2bm in `/root/e2e/RCM484/shots-run2/`.
- The cleanup's reinstall of stock `qubes-gui-daemon-selinux-4.3.20` printed `Failed to resolve typeattributeset statement ... qubes-gui-daemon/cil:5` and `semodule: Failed!`. The same message is in another lane's swap log on this host (`/root/e2e/L2/logs/t195.log`, for both 4.3.20 and 4.4.0) and twice in our run 1, so it predates this lane; `rpm -V` was clean and the headers matched stock.
- `live484.sh` (sha256 c4c5d84dbcdd): each helper starts in the background and the script waits at most 90 s for its first output line before the window search, which now waits up to 40 s; on a failure it prints the helper's log and the names of matching windows. Run 3 queued at 16:26:59 UTC (unit `rcm484-run-3`) behind `/root/e2e/LOCK`, held by another lane's `e541.sh`.
- Council: 48 critics running at 16:35 UTC; RESUBMIT items start a critic only below 42. Round 2 still has GPT 6.3 Astra and Gemini 4 Carbon waiting (Gemini 4 Neon timed out at 15:26 with an empty answer); round 3 has all three critics waiting.
- GitHub snapshot of 16:21:44 UTC: #484 unchanged since 12 Dec 15:21 (Codecov, marmarta's two comments of 10 Dec, our two answers). No new maintainer request.
- Writer gate `/srv/lanes/.fable.state`: `down ... anthropic/claude-opus-5-5`, so Opus 5.5 stays the writer.
- Pre-checks for run 3 (16:45 UTC): SELinux is disabled in perf2bm's dom0 (`getenforce`), so the semodule message changes nothing at run time, and the scriptlet ends in `|| :`, so it can't fail `rpm -U`. The main-branch daemon set (`rpms/gdmain`, 4.4.0) and agent set (`rpms/gamain`, 4.4.2 fc44) are present; another lane's t280.sh installed the same three agent packages with `rpm -U` into a Fedora 44 qube, and their requirements are basic template packages.
- Tests patch `QMessageBox.warning` with `mock.patch`, as qubes-manager's own tests do (39 QMessageBox patches among 135 uses of mock.patch on main) (`test_qube_manager.py`, `test_vm_settings.py`, `test_refused_calls.py`); the rule against Mock comes from desktop-linux-manager.
