# LHF-SWEEP-C-20261217-ver: verification of the C static-analysis sweep leads

None of the seven leads is a security issue under the Qubes threat model, so nothing goes to the judge queue. Two are already in our tracker (lead 1: advisory 02/62 row 24 with patch 32; lead 6: the `handle-create-windowdata-leak` proof). The other five are real code defects that cross no boundary in any supported configuration; they get tracker notes only (`tracker-notes.md`), because non-security submissions are stopped (user decision, 14 Dec).

Verifier: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, all 312 assistant turns of this session, no refusal fallback). Finder: Gemini 4 Neon for every step (finder's model record), so this is a cross-family check. Date 2026-12-17. All seven repositories were at their current default-branch HEAD (`raw/facts/repo-facts.txt`).

| # | Finding (finder's rank and claim) | Verdict | Evidence tier (file) | Kind:priority | Where it goes | Proof folder |
|---|---|---|---|---|---|---|
| 1 | Legacy Mini-OS stubdomain DHCP option parsing reads past the stack message; 4 bytes return in the offer (MEDIUM) | downgraded: bug is real, not security (guest reads its own stubdomain; not built for R4.2/R4.3); duplicate | harness, real `dhcpserver.c` + signed lwIP 1.3.0 (`raw/h1-dhcp/run-upstream.log`, `run-patch32.log`); packaging on a live R4.3.2 dom0 (`raw/facts/r432-dom0-stubdom-packages.txt`) | bug:low | tracker only: duplicate of advisory 02/62 row 24, optional addendum | `proof-for-publish/qubes-vmm-xen-stubdom-legacy__dhcp-offer-stack-bytes/` |
| 2 | `qubes-psu-client` NULL derefs, unterminated strings, short-key read into ioctls (LOW-MEDIUM) | downgraded: bugs are real, not security (the only sender is dom0 by design) | harness, real client in Fedora 44 with ASan/UBSan (`raw/h2-psu/run.log`); policy and salt (`raw/facts/repo-facts.txt`) | bug:low | tracker only (new note) | `proof-for-publish/qubes-dummy-psu__psu-client-input-handling/` |
| 3 | Windows `file-receiver` INT64 limit bypass, `_wcsdup`, path size, DOS device names (LOW) | refuted as security: no limit is ever set, no UB, device names live-tested by EXP-U11; small hardening items remain | source + clang sanitizer check (`raw/h3-int64/run.log`); earlier live Windows 11 run (`raw/dup-checks/dup-checks.txt`) | bug:low | tracker only (note) | none |
| 4 | Windows `get-image-rgba` out-of-bounds read on short input, `isspace()` on signed char (LOW) | refuted as security: the pointer stays inside a 65,536-character heap buffer, the caller gets only icon pixels | source only (`raw/facts/repo-facts.txt`); no Windows qube available | bug:low | tracker only (note) | none |
| 5 | libqrexec `qubesd_call2()` double close; `load_service_config()` frees its `char **` (LOW) | confirmed as bug:low, not security: second close returns EBADF; the function has no caller | live, shipped library in a bare-metal R4.3.2 dom0 (`raw/h5-qrexec/perf2bm-qubesd_call-close.log`); source | bug:low | tracker only (new note) | `proof-for-publish/qubes-core-qrexec__qubesd_call-double-close/` |
| 6 | gui-daemon `handle_create()` leaks the window record after "Ignore" (LOW) | confirmed as bug:low, duplicate | source at the same commit; earlier tracker harness run, not re-run (`raw/dup-checks/dup-checks.txt`) | bug:low | tracker only: already there | tracker `proofs/QubesOS__qubes-gui-daemon__handle-create-windowdata-leak/` |
| 7 | Windows `GetArgument()` reads past an unquoted command line; pipe-server size and leaks (LOW) | confirmed as bug:low, not security: only with a path set by the qube's own administrator | harness, function copied unchanged, ASan (`raw/h7-getarg/run.log`); source | bug:low | tracker only (new note) | `proof-for-publish/qubes-windows-utils__getargument-unquoted-command-line/` |

Judge-queue items: none. Coverage spot-check of the finder's "false positive" and "not reachable" decisions: 10 of 10 hold (`raw/spotcheck/spotcheck.md`).

## Lead by lead

### 1. Legacy stubdomain DHCP server

The read is real. `recv_from_lwip()` accepts up to `sizeof(struct dhcp_msg)` (336 bytes), and `dhcp_get_option_ptr()` only checks `offset < 96`. A requested-address option code in the last options byte makes line 212 read four bytes past `msg`. ASan reports `stack-buffer-overflow`, read of size 4, `[80, 416) 'msg' ... offset 417`. In a plain `-O2` build whose stack was first filled with `0xa5`, the offer carries `ciaddr a5 a5 a5 a5`. With tracker patch 32 applied: no error and `ciaddr 00 00 00 00`, and the control request still returns `0a 09 08 07`.

Not security. The stubdomain is the guest's own device model and holds no other qube's data, so the guest learns at most bytes of its own emulation stack. The component isn't shipped any more either. `qubes-os-r4.2.yml` and `qubes-os-r4.3.yml` build only `vmm-xen-stubdom-linux`, the repository's only release branch is `release4.1`, and an R4.3.2 dom0 (Xen 4.19.6-7, qubes-core-dom0 4.3.53) has only `xen-hvm-stubdom-linux{,-full}` and no legacy image. The finder called the repository "newly cloned" and the lead new, but advisory 02/62 row 24 already has the same commit `63ae2dad`, the same verdict ("guest to its own stubdomain, R4.1 only") and patch 32. The runt-frame half was not reproduced; patch 32 adds a length check for it.

### 2. qubes-psu-client

The crashes and the over-read are real. A line without `NAME`, a non-JSON line or a `null` value makes `strncpy()` read a NULL pointer (`SEGV`, exit 139 in the plain build). Every normal line makes `IOCTL_PSU_ADD_PSP` copy 256 bytes from a 25-byte json-c key (`heap-buffer-overflow ... qubes-psu-client.c:160`), which matches the module's `copy_from_user(..., sizeof(char[MAX_KEYLENGTH]))`.

Not security: the attacker would have to be dom0. The client calls `qrexec-client-vm @default qubes.PowerSupply`. The only deployment, the `sys-gui` salt formulas with the `psu` pillar, installs `dummy-psu-sender` in dom0 and writes `qubes.PowerSupply * <guivm> @default allow target=dom0`. The lead's "compromised power-supply backend qube" doesn't exist in any Qubes configuration. The setup is also opt-in twice over (`sys-gui`, then the `psu` module). Advisory 02/39 covers the kernel module, not this client. The over-read happens in normal use but has no visible effect as long as the bytes after the key are mapped.

### 3. Windows file-receiver

The overflow claim doesn't hold up. `g_bytesLimit` is 0 and nothing calls `SetSizeLimit()` in `file-receiver.exe`, so `if (g_bytesLimit && ...)` never runs. `INT64 += uint64_t` is unsigned arithmetic with an implementation-defined conversion back, not signed-overflow UB: clang's `signed-integer-overflow` check stays silent and only `implicit-conversion` reports the value change. `_wcsdup()` fails only when memory runs out. `PathCchRemoveFileSpec()` only shortens the string in place, so the oversized `cchPath` has no effect I could find (source only).

Device names were already tested live by EXP-U11 on perf2bm (Windows 11, QWT 4.3.0-1): `NUL`, `CON`, `COM1`, `aux.txt` and `CONOUT$` "become ordinary files (or go to the null device); no effect outside the directory". Windows 10 behaves differently there and was never tested. I also checked the escape paths the lead didn't mention. `SanitizePath()` canonicalizes lexically, requires the incoming-dir prefix, and stores symlink targets as absolute canonical paths with no `..`, so link chains can't climb out.

### 4. Windows get-image-rgba

Not out of bounds. `ConvertUTF8ToUTF16Static()` returns a 65,536-character `malloc` buffer, so `valueName + 8` on short input reads uninitialised bytes inside the allocation. The registry lookup then fails, and the caller gets an error. Input of eight characters or more without the `xdgicon:` prefix looks up an ordinary value name, which is what the service does anyway.

The lead's premise "only dom0 calls it" is wrong. `90-default.policy` has `qubes.GetImageRGBA * @anyvm @dispvm allow` and `@anyvm @anyvm ask`. But whoever calls it gets only icon pixels of registered app-menu entries, so nothing crosses a boundary. `isspace()` on a signed `char` is UB in C. QWT ships as an MSVC v143 Release build, and I couldn't run it (no Windows qube on the bare-metal hosts now), so its runtime behaviour for bytes over `0x7f` is untested.

### 5. libqrexec double close

Observed live. A driver called the real `qubesd_call("dom0", "admin.vm.List")` from the shipped `libqrexec-utils.so.4` (`qubes-core-qrexec-libs-4.3.15-1.fc41`, SHA-256 `5e36dd46...`) in the bare-metal R4.3.2 dom0, and its `close()` interposer logged `close(3) = 0` then `close(3) = -1 (Bad file descriptor)`. `v4.3.15` and `main` have the same lines (195, 325, 335). Any qube whose call starts a halted target or a disposable reaches this code in the qrexec-daemon child (`handle_execute_service_child()`, called after `fork()` at `qrexec-daemon.c:1296`, then `qrexec_execute_vm()` at 1269). That child is single-threaded (no `pthread` anywhere in the daemon or libqrexec) and opens nothing between the two calls, so the second close only fails. `load_service_config()` does call `free(user)` on its `char **` argument, but no caller exists in the 294 audited repositories. Not security.

### 6. gui-daemon leak

Same allocation, same lines and same commit as the tracker proof `QubesOS__qubes-gui-daemon__handle-create-windowdata-leak` (stock `leaked_blocks=5`, fix `0`, kept in the tracker as `bug:low`). The code is as described: `calloc()` at 3237, `VERIFY()` at 3250, which returns only when `ask_whether_verify_failed()` returns 1 ("Ignore"). With zenity (the XFCE default) the user is asked every time; only `kdialog --dontagain` lets it repeat silently. The 13 Dec harness was not rebuilt here, because it would only repeat a proven non-security result.

### 7. Windows GetArgument and pipe-server

Reproduced on the function copied unchanged. A quoted default path returns no argument, a quoted path with `arg1|arg2` returns `arg1`, and `Q:\qubes-rpc-services\file-receiver.exe` gives `heap-buffer-overflow`, a 2-byte read just past the 80-byte buffer. Reach: `GetRpcFile()` looks in `Q:\qubes-rpc-services` first, then in the install directory, and `PathQuoteSpaces()` quotes only paths with spaces. The default `Program Files` path is therefore quoted, and only an override handler on `Q:` or a space-free install path, both set by the qube's own administrator, gets the unquoted form. On Windows the scan would read the following process-parameter strings, and it writes a NUL if it meets `|`. The calling qube controls neither. The pipe-server items were read in the source only; our PR `QubesOS/qubes-windows-utils#11` touches that file for a different change.

## Corrections to the finder's summary

- Lead 1 isn't new: it duplicates advisory 02/62 row 24 and patch 32 (`raw/dup-checks/dup-checks.txt`).
- Lead 6 isn't new: it duplicates the tracker proof `handle-create-windowdata-leak`.
- Lead 4's "in default setups only dom0 calls `qubes.GetImageRGBA`" is wrong (default policy above), though it changes nothing.
- Lead 3's "signed overflow UB" is wrong (`raw/h3-int64/run.log`).
- The known-defects list cites `qubes-windows-utils#11` for the `log.c` format string (advisory 02/40 `F3`). `#11` is our pipe-server PR; the `F3` mapping itself holds.

## Duplicate check

Searched our submissions list (`tracker/docs/submissions.md`, refreshed 01:03 UTC), the tracker advisories, proofs and docs, the judge queue (`items`, `held`, `done`, `claimed`), and the other lane summaries, findings and leads (`raw/dup-checks/`). None of the seven defects has a submission by us, a queue item or an earlier lead, except the two tracker duplicates above. There was no new submission to check against GitHub because none is proposed.

## What wasn't done

- No live run in a Mini-OS stubdomain: no supported release ships one.
- No live Windows run for leads 3, 4 and 7: the bare-metal hosts no longer carry a QWT Windows qube (`qubes-windows-tools` isn't installed in either dom0), and building one only to confirm non-security findings was not worth the time. Lead 3's device names rest on EXP-U11's live run.
- Lead 6's harness was not rebuilt (see above).
- No nested lab was used: SSH to both aws3 and aws4 lab dom0s timed out (120 s) at about 01:27 UTC, and none was needed.

## Resources

Created and removed: `/root/e2e/LHFCVER` in perf2bm dom0 (one driver binary, deleted right after its run, directory removed). The Fedora 44 container ran with `--rm` from an image already cached on aws2. No qubes, VMs, policy files or dom0 packages were created or changed. Scratch builds on aws2 are removed after the copy to aws.

## Files

| Path | What |
|---|---|
| `verdicts.json` | machine-readable verdicts |
| `tracker-notes.md` | proposed tracker notes, one per lead |
| `proof-for-publish/` | four proof folders; each README passed `style-check --kind issue` (`raw/style-check/`) |
| `raw/h1-dhcp`, `raw/h2-psu`, `raw/h3-int64`, `raw/h5-qrexec`, `raw/h7-getarg` | harnesses, drivers and run logs (unscrubbed) |
| `raw/facts/`, `raw/dup-checks/` | the scripts and outputs behind each packaging, policy, caller and duplicate fact |
| `raw/spotcheck/` | the ten checked triage rows, the code excerpts and a copy of the finder's `triage.tsv` |
