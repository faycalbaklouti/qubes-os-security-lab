# Lane N2: review of Qubes core code that landed upstream after the audit (9-12 Dec 2026)

Nothing in these ranges introduces a security bug. One commit has a small documentation regression, one raises the amount qubesd logs per failed call, and nine commits are fixes whose pre-fix failure and post-fix pass I reproduced with the repositories' own tests.

No live test was run. The reviewed `qubes-core-admin` code is on `main` and is not installed in the 4.3.2 lab, and the one read-only dom0 query I tried returned no output (the console lock was busy). Every result below is either "harness" (the real upstream code run under pytest or ASan/UBSan on the AWS host, not in dom0) or "source reading".

All paths are relative to `/srv/qubes-lab/runs/completion-20261212/N2-core-fresh/`. Trees were exported with `git archive` into `src/`; the shared repositories were not touched.

## Verdict table

| Repo | Commit | Subject | Boundary | Verdict | Tier |
|---|---|---|---|---|---|
| core-admin `main` | `e26d1027` | api: log exception details for ProtocolError | qube -> dom0 qubesd (misc API), dom0 journal | CONCERN (low, log volume only) | harness |
| core-admin `main` | `c4116451` | vm: do not cancel the shared lifecycle waiter on timeout | Admin API (shutdown/kill) | CLEAN (fix) | harness |
| core-admin `main` | `0e161d69` | tests: cancelled lifecycle wait | none | CLEAN | harness |
| core-admin `main` | `ddaa7888` | api: reject non-ASCII values in qubes.NotifyTools | qube -> dom0 via QubesDB + qrexec | CLEAN (fix, fails closed before and after) | harness |
| core-admin `main` | `bd795263` | q-dev: reject device_id that cannot be passed as a qrexec argument | device backend qube -> dom0, Admin API | CLEAN (no bypass found) | harness |
| core-admin `main` | `60e9f9a9` | q-dev:block: allow only qrexec-safe characters in device_id | qube -> dom0 via QubesDB | CLEAN (hardening) | harness |
| core-admin `main` | `2ae2cf76` | pci: do not enable no-strict-reset/permissive for False | Admin API -> libvirt PCI passthrough | CLEAN (security fix, ours, #1009) | harness |
| core-admin `main` | `f94d372e` | ext/block: skip a qube whose QubesDB is not ready | dom0 qubesd <-> QubesDB | CLEAN (fix) | harness |
| core-admin `main` | `9078bc63` | vm: don't fail loading when a running qube's QubesDB is gone | dom0 qubesd <-> QubesDB | CLEAN (fix) | harness |
| core-admin `main` | `977be254`, `940d5804`, `50a4f58c`, `808d42fa` | tests: pytest runner | none | CLEAN | source reading |
| core-admin `release4.3` | `a1bc31ab` | Adjust for pylint 4.2 | none | No behaviour change. BUG (docs only): 9 docstring lines lost in the cherry-pick | harness |
| linux-utils | `3272160c` | meminfo-writer: do not rewrite swapinfo on every sample | qube -> dom0 xenstore | CLEAN | harness |
| desktop-linux-manager | `a8d226d9` | Implement ctap.GetInfo and ctap.ClientPin | dom0 GUI writes qrexec policy | CLEAN (policy is not broader than the selection) | harness |
| desktop-linux-manager | `4af2dd18` | Implement ansible wrapper and u2f install button | dom0 GUI runs an Ansible playbook against a qube | CLEAN, with notes | source reading |
| desktop-linux-manager | `fd020bca` | devices: reload state when the events connection opens | dom0 GUI | CLEAN | harness |
| fwupd | `ea046ed4` | Download the Heads update over Tor with --whonix | dom0 firmware download via update qube | CLEAN (privacy fix, ours) | harness |
| fwupd | `6029cc32` | version 2.0.16-4 | none | CLEAN | source reading |
| i3-settings-qubes | `efc9f80e` | Scope LANG=C to dmenu in i3 config | none (dom0 key binding) | CLEAN | source reading |
| i3-settings-qubes | `7eb0a20a` | version 1.18-1 | none | CLEAN | source reading |

Exact refs: `qubes-core-admin` `origin/main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` (reviewed from `e27c86b604ad`), `origin/release4.3` `a1bc31ab89204764f3124dc09e092e6e95d0c1dc` (from `16d5a7333423`), `qubes-linux-utils` `3272160ced6ab83cdb43549c19b9e0c049f52e13` (from `caf6beb0f4a5`), `qubes-desktop-linux-manager` `c3585049d55137125ed1a53f76bc685ac6971afa` (from `d5aefb9de99c`), `qubes-fwupd` `6029cc32f93ce0031c886dd0c4478e65bf4a2e24` (from `78180e9dd087`, the 12-04 and 12-09 pin; `origin/release4.3` is the same commit), `qubes-desktop-linux-i3-settings-qubes` `7eb0a20abfa89356c1dba05ca9576e9ac64811cf` (from `b05cbb7ca34e`, the 12-04 pin). Neither of the two added repositories has anything newer on `origin/main`.

## qubes-core-admin `main`, `e27c86b604ad..d6f47cb426bf`

The repository's own new tests, run against the old code and the new code (old code = tree `e27c86b6` with only the five changed test files copied in from `d6f47cb4`):

| New upstream test | Commit it covers | Old code | New code |
|---|---|---|---|
| `test_017_notify_tools_non_ascii` | `ddaa7888` | FAIL | PASS |
| `test_041_qarg_plus_in_device_id`, `test_042_qarg_unsafe_device_id` (4 subtests) | `bd795263` | FAIL | PASS |
| `test_013_device_get_plus_in_interface_num` | `60e9f9a9` | FAIL | PASS |
| `test_600_libvirt_xml_hvm_pcidev_options` (`False`, `false`, `0`, `no`) | `2ae2cf76` | FAIL | PASS |
| `test_101_qdb_not_ready`, `test_102_domain_load_qdb_not_ready` | `f94d372e` | FAIL | PASS |
| `test_004_qdb_watch_handler_error`, `test_007_load_running_qdb_lost` | `9078bc63` | FAIL | PASS |
| `test_850_lifecycle_change` (3 new subtests) | `c4116451`, `0e161d69` | FAIL | PASS |

Logs: `logs/upstream-new-tests.pre-posttests.log` (18 failed) and `logs/upstream-new-tests.post.log` (13 passed, 26 subtests passed). The full modules `devices`, `devices_block`, `api_misc`, `api_admin`, `api`, `vm/init`, `vm/qubesvm` have the same three failures before and after (`test_notes_set`, `test_000_load`, `test_264_kernelopts_common_gpu`); they come from running outside dom0 (`logs/upstream-module.*.log`).

None of the nine fixes is on `release4.3` yet (source reading of `a1bc31ab`). That matters for one of them: the PCI option fix below.

### `e26d1027` api: log exception details for ProtocolError

What changed: `QubesDaemonProtocol.respond()` now passes `exc_info=True` when it logs a `ProtocolError`, so qubesd writes a traceback instead of one line.

Boundary: any qube can make qubesd raise `ProtocolError`. The default policy allows `qubes.NotifyUpdates`, `qubes.NotifyTools` and `qubes.FeaturesRequest` from `@anyvm` to dom0 (`qubes-rpc-policy/90-default.policy` lines 25, 28, 45).

Verdict: CONCERN, low. A qube could already produce one qubesd log line per call. It now produces 10 to 16 lines. I found no way to put attacker-chosen text or newlines into the traceback: the messages of the `ProtocolError`s raised on untrusted input are static, use `repr()`, or contain only characters that passed the serializer's allow-list (source reading of every `ProtocolError(` in `qubes/`). No security impact demonstrated. journald's own rate limit and size cap still apply, so this is log noise, not a disk-fill.

Evidence (harness, `harness/h_protocolerror_log.py`, real `respond()` and real `QubesMiscAPI`, fake QubesDB answers):

| Call from the qube | Lines logged, old | Lines logged, new | Bytes, old | Bytes, new |
|---|---|---|---|---|
| `qubes.NotifyUpdates` with payload `not-a-number` | 1 | 10 | 155 | 763 |
| `qubes.NotifyTools`, `/qubes-tools/gui` = `\xfe\x01` | 9 (unhandled exception) | 16 | 691 | 1073 |
| `qubes.FeaturesRequest`, non-ASCII value | 1 | 16 | 172 | 1125 |

In every case the transport is aborted, no `features-request` event fires and nothing is saved (`logs/h_protocolerror_log.{pre,post}.json`). I would not send this upstream; a maintainer asked for the traceback on purpose.

### `c4116451` vm: do not cancel the shared lifecycle waiter on timeout, and `0e161d69` (its test)

What changed: `change_libvirt_state()` now waits on `asyncio.shield(waiter)`, so a timeout or a cancelled caller no longer cancels the cached future that later `kill()` and `shutdown(wait=True)` calls reuse.

Boundary: Admin API lifecycle calls. Before the fix, one timed-out `qvm-shutdown --wait` left every later kill or shutdown of that qube failing with `CancelledError` until qubesd restarted. A qube that ignores the shutdown request could cause that state, which made it awkward to kill through qubesd. The fix removes it.

Verdict: CLEAN. The bug never shipped in R4.3: `_lifecycle_waiter` does not exist on `release4.3`. After the fix a timed-out waiter stays pending and is completed and cleared by the next matching libvirt event, which is the intended behaviour. Evidence: the three new subtests of `test_850_lifecycle_change` fail on the old code and pass on the new code.

### `ddaa7888` api: reject non-ASCII values in qubes.NotifyTools

What changed: a non-ASCII value under `/qubes-tools/*` in the calling qube's QubesDB now raises `ProtocolError` instead of an uncaught `UnicodeDecodeError`.

Boundary: qube to dom0 (the qube writes its QubesDB, then calls `qubes.NotifyTools`).

Verdict: CLEAN. Both the old and the new code fail closed: no feature is set and nothing is saved. The decode is still `ascii`/`strict` and is followed by the unchanged alphanumeric allow-list, so there is no Unicode path around it. The only difference is the error type and that the client now gets an answer.

### `bd795263` q-dev: reject device_id that cannot be passed as a qrexec argument

What changed: `VirtualDevice.repr_for_qarg` refuses a `device_id` that does not survive the lossy encoding into a qrexec argument, and `admin.vm.device.<class>.Attach`/`Assign` raise a readable `UnexpectedDeviceProperty` when the argument names the device on the port but its identity was mangled. The encoding itself is unchanged.

Boundary: the `device_id` comes from the backend qube (sys-usb, or any qube for block devices) and is compared in dom0 against what an Admin API client sent.

Verdict: CLEAN. I looked for three kinds of bypass.

Accepted but not round-trippable identities. `harness/h_device_id.py` ran 237,637 identities through the real code (all strings up to 5 characters over `a_:+*?.-`, the 7-underscore "unknown interface" token in many positions, and 200,000 random strings including non-ASCII, quotes and spaces). On the old code 165,628 of them decode to a different identity. On the new code 226,895 are rejected, 10,741 are accepted and decode to themselves, and exactly one is accepted but decodes differently: the empty string, which decodes to `*` (any device). No device class can produce an empty identity (`DeviceInfo.device_id` returns `0000:0000::?******` for an empty value, and block identities always contain `:`), and an Admin API caller can ask for `*` directly anyway. Non-ASCII look-alikes (Cyrillic `а`) are rejected because the check is an exact ASCII allow-list. Logs: `logs/h_device_id.{pre,post}.json`.

Acting on another identity than the one authorized. `harness/test_n2_admin_device.py` calls the real `admin.vm.device.testclass.Attach` and `Assign` for five cases on both trees and checks that a refused call runs no handler and stores nothing, and that an accepted call acts on exactly the identity in the payload. Both properties hold before and after (10 passed on each tree, `logs/admin_device_matrix.{pre,post}.jsonl`). The visible change is the error: `ProtocolError: Unrecognized device identity ... expected ...` before, `UnexpectedDeviceProperty: Device identity '03eb:2403:v1.2.2+dev:u030000' of testclass device '1234' exposed by 'test-vm1' cannot be passed as a qrexec argument.` after. One old-code quirk is gone: a client could store an assignment for the mangled identity by repeating the mangled identity in the payload. That was never a privilege gain, because a client may assign any identity that is not currently connected.

Ordering against the permission check. The new error is raised in `load_device_info()` before `fire_event_for_permission()`, and the message contains the real identity. It only fires when the caller's argument already encodes to the same string as the real identity, so the caller learns at most which of `:`/`+`, `*`/`_` or `?******`/`_______` the device really uses. The old message also printed identities before the permission event. I don't consider this a leak worth reporting.

`repr_for_qarg` is not called anywhere in qubesd outside tests, so a backend that exposes an unencodable identity cannot make qubesd raise while it lists devices. It only makes that one device impossible to attach or assign by identity. `qubes-core-admin-client` `9bd168a0` does not have the check yet and uses `repr_for_qarg` only for attach, assign and set-mode calls.

### `60e9f9a9` q-dev:block: allow only qrexec-safe characters in device_id

What changed: the untrusted QubesDB value `/qubes-block-devices/<dev>/parent` is now sanitized with `DEVICE_ID_SAFE_CHARS` (letters, digits, `-_.:`) instead of all ASCII punctuation.

Boundary: any qube that exposes a block device to dom0.

Verdict: CLEAN, and a real tightening. The part before the first `:` is also used as a port name to look up the parent USB or block device, and it can no longer contain `/`, quotes, `$` and similar. `harness/h_block_parent.py` shows the result for ten parent strings on both trees (`logs/h_block_parent.{pre,post}.json`): `1-1.1:'"$(id)` used to give the identity `0000:0000::?******:'"$(id)` and now gives `0000:0000::?******:____id_`. A parent that sanitizes to seven underscores (`?******`, `+++++++`, `_______`) yields an identity that `bd795263` then refuses to encode, so a malicious backend can only make its own device unattachable by identity.

### `2ae2cf76` pci: do not enable no-strict-reset/permissive for False (our PR #1009)

What changed: `templates/libvirt/devices/pci.xml` enables `nostrictreset` and `writeFiltering="no"` only for `1`, `yes`, `true`, `on` (any case) instead of any non-empty string.

Boundary: Admin API device options to the libvirt PCI passthrough config (pciback permissive mode).

Verdict: CLEAN. `harness/h_pci_template.py` renders the real template from both trees for 26 values (`logs/h_pci_template.{pre,post}.json`). Old code: `False`, `false`, `0`, `no`, `off` and anything else non-empty turn both options on. New code: only the four words turn them on; padded values, `2`, `y`, and Unicode look-alikes (`tʀue`, `truе`, `ı`) leave them off, which is the safe direction.

Follow-up for the tracker: `release4.3` `a1bc31ab` still has the old template, so R4.3 users are still affected until it is backported. Advisory 42 should say "fixed on `main` in `2ae2cf76`, not yet on `release4.3`".

### `f94d372e` ext/block: skip a qube whose QubesDB is not ready, and `9078bc63` vm: don't fail loading when a running qube's QubesDB is gone

What changed: block-device listing returns nothing for a qube whose QubesDB connection is not available, and qubesd no longer fails to load when it cannot open a QubesDB watch for a running qube. A `DisconnectedError` raised inside an event handler no longer tears down the watch.

Boundary: dom0 qubesd reading a qube's QubesDB.

Verdict: CLEAN. I checked that "no QubesDB" does not fail open. `device_get()` returns `None`, the device becomes an `UnknownDevice`, and `pre_attachment_internal()` raises `UnrecognizedDevice` for it, so nothing is attached without the mode and identity checks. I also looked for a way for a qube to trigger the old startup failure: the dom0-side `qubesdb-daemon` re-creates its vchan server when the qube closes the connection or sends bad data (`qubes-core-qubesdb` `ec6e829`, `daemon/db-daemon.c` lines 506-555) and exits only if that fails, so I found no qube-controlled way to make it exit. These are reliability fixes.

### `977be254`, `940d5804`, `50a4f58c`, `808d42fa` tests: pytest runner

Test infrastructure only (`qubes/tests/conftest.py`, `extra.py`, `selftest.py`, `run-tests`, `setup.cfg`, one `%files` line). Nothing qubesd loads. CLEAN.

## qubes-core-admin `release4.3`, `16d5a7333423..a1bc31ab8920` (Adjust for pylint 4.2)

The commit changes no behaviour, but the cherry-pick dropped nine lines from a docstring.

Each hunk:

| File | Change | Behaviour |
|---|---|---|
| `qubes/api/admin.py` | bare `return` -> `return None` | same |
| `qubes/app.py` | `except KeyError: return` -> `pass` (last statement of `remove_pool`) | same |
| `qubes/backup.py` | pylint comment | same |
| `qubes/storage/lvm.py` | bare `return` -> `return None` | same |
| `qubes/vm/qubesvm.py` | 9 lines deleted from the `get_power_state()` docstring | same at run time, docs broken |

`harness/h_r43_pylint_equiv.py` compiles the five files from both trees and compares every code object (422 functions): instructions, constants and names are identical everywhere, and the only differing constant is the `get_power_state` docstring (`logs/h_r43_pylint_equiv.json`).

The docstring hunk is not what the `main` commit `5bf99a91` does. On `main` the `qubesvm.py` hunk is a `return` -> `return None` in code that does not exist on `release4.3`. The cherry-pick (committed by the maintainer on 11 Dec) instead removed the header and the first five rows of the reST table of power states (`Halted`, `Transient`, `Running`, `Paused`, `Suspended`). docutils renders the old docstring without table errors and reports `Malformed table` and `Unexpected indentation` for the new one. The Sphinx build has no `-W`, so packages still build; the generated API page for `get_power_state` on 4.3 is garbled.

Verdict: BUG, documentation only, no security or functional impact. Tier: harness. A one-hunk restore is in `proposed/core-admin-release4.3-restore-get_power_state-docstring.diff`. My opinion: don't open a PR for this alone (minor-PR rule); mention it if we touch that file on `release4.3` for another reason. Our open `release4.3` PR #1005 touches `qubes/vm/qubesvm.py` and is still mergeable.

## qubes-linux-utils `caf6beb0f4a5..3272160ced6a` (meminfo-writer, our PR #155)

What changed: `prev_used_swap` starts at -1, so "nothing reported yet" is no longer confused with "0 kB of swap in use".

Boundary: the writer runs inside each qube and writes `memory/meminfo` and `memory/swapinfo` to its own xenstore subtree, which dom0 reads. The qube is root over its own writer, so dom0 has to treat both values as untrusted whatever the writer does. qmemman's balancing does not read `swapinfo` at all (no reference under `qubes/qmemman/`); only the statistics in `qubes/app.py` do.

Verdict: CLEAN. `harness/h_meminfo.c` includes the real `meminfo-writer.c` from each tree (xenstore stubbed), built with `-Wall -Wextra -Werror -fsanitize=address,undefined`:

| 100 samples each | swapinfo reports, old | swapinfo reports, new |
|---|---|---|
| no swap in use | 100 | 1 |
| swap 20,000 kB (below the 30,000 kB threshold) | 1 | 0 |
| swap 200,000 kB | 1 | 1 |
| back to no swap | 100 | 1 |

meminfo reports are the same in both. Swap use below the threshold now stays reported as 0, as the commit message says (`logs/h_meminfo.{pre,post}.noalign.log`).

Two things the sanitizers flag are old code, identical in both trees, and not security issues because the only input is the qube's own `/proc/meminfo`. UBSan reports a misaligned 8-byte load at `meminfo-writer.c:49` (`logs/h_meminfo.*.full.log`; the counting runs above were built with `-fno-sanitize=alignment` for that reason). And the parse loop only stops when all six fields were seen and the next byte is not NUL, so a meminfo text that ends right after `SwapFree` makes it read past the buffer (`logs/h_meminfo.*.artificial-eof-input.asan.log`, an input I constructed; a real `/proc/meminfo` has more lines).

## qubes-desktop-linux-manager `d5aefb9de99c..c3585049d551`

### `a8d226d9` Implement ctap.GetInfo and ctap.ClientPin

What changed: the U2F page of Global Config now writes `ctap.ClientPin * <qube> <usb qube> allow` and `ctap.GetInfo * <qube> <usb qube> allow` for each qube that has U2F enabled, and adds both services to the deny-all policy written when U2F is switched off. The qube lists are rebuilt on reload instead of once.

Boundary: a dom0 GUI writes `/etc/qubes/policy.d/50-config-u2f.policy`.

Verdict: CLEAN. The written policy is not broader than the selection. `harness/test_n2_u2f_policy.py` drives the real `U2FPolicyHandler` (real glade file, mock qubesd) through 32 combinations of enabled qubes, registration mode and blanket-access qubes plus the disabled case, takes the rules passed to `save_rules()`, and evaluates them with the real qrexec policy parser (`qubes-core-qrexec` `af105736`) for every service, source qube and target. Result: `ctap.*` is allowed only from an enabled qube to the selected USB qube, `u2f.Authenticate` only from a blanket-access qube, `u2f.Register` only as selected, nothing is allowed to any other target, and the disabled policy allows nothing (33 passed, 0 unexpected, `logs/qdlm-u2f-policy-breadth.post.jsonl`). The repository's own 29 tests in `test_usb_devices.py` pass too. R4.2+ ships no package policy for these services (`qubes-ctap-dom0` installs none, `90-default.policy` has none), so anything the file does not allow is denied.

Notes, none of them a bug:

- `ctap.ClientPin` is granted with `allow`, not `ask`. A compromised U2F-enabled qube can therefore use up the authenticator's PIN retry counter. That is how the CTAP proxy is designed; the UI text could say so.
- `ConflictFileHandler` still lists only `u2f.Register`, `policy.RegisterArgument` and `u2f.Authenticate`, so the page does not warn when another policy file already has rules for `ctap.GetInfo` or `ctap.ClientPin`.
- The deny-all text denies `policy.RegisterArgument +u2f.Register` while the enabled path uses `+u2f.Authenticate`. This line is older than the range and has no effect, because nothing else allows the call.

### `4af2dd18` Implement ansible wrapper and u2f install button

What changed: a new `AnsibleHandler` runs `/usr/share/ansible/collections/ansible_collections/qubesos/setup/playbooks/qubes_u2f.yml` from the dom0 GUI through `ansible_runner`, after a confirmation dialog, to install the CTAP package in the template of the selected qube. The feature names change from `qubes-u2f-proxy` to `qubes-ctap-proxy`. The package now requires `qubes-ansible` and `python3-ansible-runner`.

Boundary: dom0 starts Ansible against a template, and shows Ansible's output in a dom0 window.

Verdict: CLEAN, source reading. The playbook path is fixed and root-owned. The only variables are a qube name taken from a combo box of existing qubes and the constant `"true"`. The play that connects into the template uses `strategy: qubesos.security.qubes_proxy` (`qubes-ansible-collections` `71aa245`), and the other plays run locally through the Admin API. Output is inserted into a `Gtk.TextBuffer` and a label with `set_text`, so text coming from the template cannot inject Pango markup; the only `set_markup` calls use constant text or a qube name.

Notes: dom0 now depends on Ansible for a GUI feature, which is new attack surface in principle and already covered by the `qubes-ansible` audit. After the rename, a qube that only has the old `service.qubes-u2f-proxy` feature shows as "not enabled"; saving then writes policy without it, which fails closed. I did not run the playbook.

### `fd020bca` devices: reload state when the events connection opens

What changed: the devices tray widget re-reads all qubes and devices when the events connection is established.

Verdict: CLEAN. No change to how device names are rendered, so it neither fixes nor conflicts with our open #366 (Pango escaping in `actionable_widgets.py`). The new upstream test passes (`logs/qdlm-upstream-devices-widget-test.post.log`).

## qubes-fwupd `78180e9dd087..6029cc32f93c`

### `ea046ed4` Download the Heads update over Tor with --whonix (ours), `6029cc32` version bump

What changed: `heads_update()` passes `whonix=whonix` to `_download_firmware_updates()`, so `qubes-fwupdmgr update-heads --whonix` fetches the `.cab` through `sys-whonix` and not through the default UpdateVM. The version bump only touches `rel` and the Debian changelog.

Boundary: dom0 asks an update qube to download firmware and then copies it into dom0.

Verdict: CLEAN. Evidence: the new test `test_heads_update_whonix` fails on the patched tree without patch 0012 and passes with it (`logs/fwupd-test_heads_update_whonix.{pre,post}.log`; trees are upstream fwupd tag `2.0.16` `9ec04b7f` with the repository's patches applied to `contrib/qubes`).

I re-read the download and verification path the flag now goes through (patched `contrib/qubes/src`, source reading):

- Metadata: downloaded in the update qube, copied to an untrusted temp directory in dom0, verified with `openssl cms -verify` against `/etc/pki/fwupd-metadata/LVFS-CA.pem` (`-purpose codesign`, no system CA store), and the verified output is compared byte for byte with the file before it is moved to the trusted directory.
- Archive: the URL and SHA-256 come from that signed metadata. dom0 copies the `.cab` with `cat` into a temp directory and checks the SHA-256 itself before moving it; a missing checksum compares against `None` and fails.
- Extraction (Heads only): `gcab -x` into a fresh temp directory in dom0, then only `firmware.rom` is copied to `/boot/updates/<version>/`.
- With `--whonix` both steps now use `sys-whonix`. If it is not running the command stops with an error; there is no fallback to the clearnet UpdateVM.

So the integrity chain (LVFS PKCS#7 signature -> metadata -> SHA-256 -> archive) is the same with and without the flag, and the fix only changes which qube sees the request. Two old details I noticed and did not pursue because they need a dom0 user or a valid LVFS signature: `--url=` is checked with a substring test (`"https://fwupd.org/downloads/" in url`), and the Heads version string from the signed metadata is used as a directory name under `/boot/updates`. `origin/release4.3` is at `6029cc32`, so the fix is on the R4.3 branch.

## qubes-desktop-linux-i3-settings-qubes `b05cbb7ca34e..7eb0a20abfa8`

### `efc9f80e` Scope LANG=C to dmenu in i3 config, `7eb0a20a` version bump

What changed: `LANG=C` moved from in front of `j4-dmenu-desktop` into its `--dmenu="LANG=C dmenu ..."` argument, in `i3.config` and `i3.config.keycodes`, so launched applications keep the user's locale.

Verdict: CLEAN. This is a dom0 key binding with no input from a qube. `j4-dmenu-desktop` runs the `--dmenu` command through `$SHELL` or `/bin/sh` (its man page), so the `LANG=C` prefix works. Not run.

## Our open PRs against these ranges

None of our open PRs conflicts with these commits and none is made redundant. GitHub reports `mergeable: true` for all of them against the current base (queried 12 Dec, read-only, `our-prs-mergeable.json`): `qubes-core-admin` #997, #999, #1000, #1005 (`release4.3`), #1006, #1007, #1010, #1011, #1014, #1015, #1016, #1017; `qubes-desktop-linux-manager` #361, #363, #365, #366; `qubes-linux-utils` #156; `qubes-app-linux-usb-proxy` #65. `mergeable_state` is `unstable` for all (CI not green or still running), which is outside this lane. #1017 touches `qubes/api/admin.py` like `bd795263` but in a different method. Already merged from our side inside these ranges: core-admin #1008 and #1009, linux-utils #155, and the fwupd `--whonix` fix.

## What was not done

No live dom0 test. No run of the Ansible playbook or of the i3 binding. The reviewed `main` code was exercised on Ubuntu 24.04 with Python 3.12.3 (pytest 9.2.0 for core-admin, 7.4.4 for the GUI tests), not on Fedora dom0. Prose in this file was not passed through a separate writing model; this session has no subagent tool.
