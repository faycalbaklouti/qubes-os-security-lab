# Proposed tracker notes (internal draft, not published)

Non-security submissions are stopped (user decision, 14 Dec), so these leads get tracker notes only: no PR, issue or mail. The orchestrator decides where each note goes. Proof folders that can be published are in `proof-for-publish/`; each README passed `style-check --kind issue` with no FAIL and no WARN (outputs in `raw/style-check/`). Written by Claude Opus 5.5.

## Lead 1: legacy stubdomain DHCP option parsing (duplicate, addendum only)

Already in the tracker: advisory `02-outside-threat-model-worth-fixing/62-...md`, row 24, "DHCP option parsing and runt frames in the Mini-OS stubdomain", downgraded ("guest to its own stubdomain, R4.1 only"), patch `32`. Nothing new to file. Optional addendum to that row's evidence cell: "ASan harness; the crafted request makes the offer carry four stack bytes in `ciaddr`, and patch 32 stops it", linking `proof-for-publish/qubes-vmm-xen-stubdom-legacy__dhcp-offer-stack-bytes/`.

## Lead 2: qubes-psu-client input handling (new, bug:low, not security)

Proposed row for a "worth fixing" advisory or the not-sent accounting page:

> `QubesOS/qubes-dummy-psu` (`4602afb3`), `receiver/qubes-psu-client.c`: the client in `sys-gui` crashes on a line without `NAME`, a non-JSON line or a `null` value, and every property ioctl copies 256 bytes from a short json-c key. Not a security issue: the only sender is dom0 (salt policy `allow target=dom0`). Opt-in (`sys-gui` with the `psu` module). Harness: real client, Fedora 44, ASan/UBSan. Fix in words: check `json_tokener_parse()` and `json_object_object_get_ex()` results, copy each key into a zeroed 256-byte buffer before `IOCTL_PSU_ADD_PSP`, terminate the `strncpy()` targets, initialise the descriptors to -1.

Proof: `proof-for-publish/qubes-dummy-psu__psu-client-input-handling/`. Advisory 39 covers only the kernel module.

## Lead 3: Windows file-receiver (new, bug:low hardening, no proof folder)

> `QubesOS/qubes-core-agent-windows` (`02d51a15`), `file-receiver/unpack.c`: the received-bytes counter can wrap negative on a huge `filelen`, but nothing sets a byte limit in `file-receiver.exe` (no `SetSizeLimit()` caller), so no check is bypassed. The `+=` is unsigned arithmetic converted back to `INT64` (implementation-defined), not signed-overflow UB. `_wcsdup()` isn't checked for NULL (only on out-of-memory), and `PathCchRemoveFileSpec()` gets the 32,768-character maximum instead of the real buffer size (the call only shortens the string in place). Reserved device names were tested live on Windows 11 in the 12 Dec Windows pass (EXP-U11): they become ordinary files or go to the null device, and nothing lands outside `QubesIncoming\<sender>`. Windows 10 was not tested.

Evidence: `raw/h3-int64/run.log` (clang sanitizers on the same expression), `raw/facts/repo-facts.txt` (no `SetSizeLimit()` caller), `raw/dup-checks/dup-checks.txt` (EXP-U11 device-name rows).

## Lead 4: Windows get-image-rgba (new, bug:low, no proof folder)

> `QubesOS/qubes-core-agent-windows` (`02d51a15`), `get-image-rgba/get-image-rgba.c`: the service skips the `xdgicon:` prefix without checking that the input starts with it. On input shorter than eight characters the value name points eight characters into the 65,536-character conversion buffer, so it reads uninitialised heap inside the allocation, not out of bounds. The registry lookup then fails and the caller gets an error. Any qube may call `qubes.GetImageRGBA` under the default policy (`ask`, or `allow` into a new disposable), so the lead's "only dom0 calls it" is wrong, but the caller only ever gets icon pixels of registered app-menu entries. `isspace()` on a signed `char` is undefined behaviour in C. The shipped MSVC v143 Release build wasn't run here (no Windows qube available). Fix in words: check the prefix and the length, and cast to `unsigned char`.

Evidence: `raw/facts/repo-facts.txt` (policy lines, buffer size), source at `02d51a15`.

## Lead 5: libqrexec double close (new, bug:low, not security)

> `QubesOS/qubes-core-qrexec` (`af105736`, same in `v4.3.15`), `libqrexec/ioall.c`: `qubesd_call2()` closes the qubesd socket again after `qubes_read_all_to_malloc()` already closed it. In the shipped library in a bare-metal R4.3.2 dom0 the second `close()` returns `EBADF` on every call. Harmless in the single-threaded qrexec-daemon child that runs it. The exported, deprecated `load_service_config()` calls `free(user)` on its `char **` argument; no caller exists in the 294 audited repositories. Fix in words: drop the `close(sock)` in `qubesd_call2()` after the read (set `sock = -1`), and `free(*user)`, or drop the deprecated wrapper.

Proof: `proof-for-publish/qubes-core-qrexec__qubesd_call-double-close/`.

## Lead 6: gui-daemon window-record leak (duplicate, nothing to add)

Already in the tracker as `proofs/QubesOS__qubes-gui-daemon__handle-create-windowdata-leak/` (bug:low, kept in the tracker, 4-line fix, stock and fixed runs at the same commit `4d8c2519ec70`). Nothing new: the lead describes the same allocation and the same lines.

## Lead 7: Windows GetArgument and pipe-server (new, bug:low, not security)

> `QubesOS/qubes-windows-utils` (`4bc6bebc`), `src/exec.c`: `GetArgument()` scans past the end of the command line when the program path is unquoted and has no space. Not in the default install (the agent quotes the `Program Files` path). It happens only with a space-free install path or an override handler in `Q:\qubes-rpc-services`, both set by the qube's own administrator. Harness: the function copied unchanged, ASan, 16-bit wide characters. `src/pipe-server.c`: `QpsDestroy()` clears `sizeof(PIPE_SERVER)` (a pointer) before `free()`, and `QpsAddClient()` leaks on its error paths. Our open PR `QubesOS/qubes-windows-utils#11` touches the same file for a different change. Fix in words: stop the scan at the terminating NUL.

Proof: `proof-for-publish/qubes-windows-utils__getargument-unquoted-command-line/`.
