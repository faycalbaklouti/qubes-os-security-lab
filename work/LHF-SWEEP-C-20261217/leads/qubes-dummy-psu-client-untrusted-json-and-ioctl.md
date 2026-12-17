# Lead: `qubes-psu-client` NULL dereferences, unterminated ioctl buffers, heap over-read, and `popen()` command construction

Plausible severity: LOW-MEDIUM (opt-in `qubes-dummy-psu` package; root daemon inside receiving qube parsing remote `qubes.PowerSupply` JSON and invoking kernel ioctls on `/dev/dummy_psu`).

## Code reference

- Repository: `QubesOS/qubes-dummy-psu` (commit `4602afb3f9ae`)
- `receiver/qubes-psu-client.c`: `clean_power_supplies()` (lines 37-47), `main()` (lines 49-240)
- Note: the companion kernel module `module/dummy_psu.c` already has verified fixes in tracker advisory `02/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md` (`S3-04-D1..D6`), whereas `receiver/qubes-psu-client.c` had no prior audit coverage.

## Data path from the other qube

`qubes-psu-client` runs as a root systemd service (`qubes-psu-client@.service`, `ExecStart=/usr/bin/qubes-psu-client %i`) inside a receiving qube (such as `sys-gui` or a qube configured to mirror power supply state). It spawns `/usr/bin/qrexec-client-vm <target> qubes.PowerSupply` via `popen(cmd, "r")` (line 90), reads newline-delimited JSON objects from the remote peer in a `while (fgets(buf, BUFSIZE, fp))` loop (line 96), and translates fields into ioctls on `/dev/dummy_psu`.

Multiple defects occur on every peer JSON line:

1. Unchecked JSON parsing and NULL dereferences (lines 101-109, 175-179, 208-213): `jobj = json_tokener_parse(buf)` is never checked for `NULL`. `json_object_object_get_ex(jobj, "NAME", &tmp)` and `"TYPE"` ignore return values and pass `json_object_get_string(tmp)` directly to `strncpy()`. Malformed JSON, missing `"NAME"`/`"TYPE"`, or a JSON `null` property value causes `strncpy(..., NULL, ...)` and crashes the root client.
2. Unterminated stack strings passed to kernel ioctls (lines 59-63, 104-109, 175-179, 208-213): `curr_name`, `curr_type`, `supplied_to`, and `propval` are uninitialized stack buffers. `strncpy(..., MAX_KEYLENGTH - 1)` never writes a NUL byte at index `MAX_KEYLENGTH - 1` when the peer string is 255 bytes or longer, leaving uninitialized stack bytes in the final byte before calling `ioctl(IOCTL_PSU_CREATE)`, `ioctl(IOCTL_PSU_ADD_SUPPLIED_TO)`, and `ioctl(IOCTL_PSU_UPDATE_PROPVAL)`.
3. Userspace heap over-read on `IOCTL_PSU_ADD_PSP` (lines 160-164): `ioctl(fd, IOCTL_PSU_ADD_PSP, key)` passes the raw `json-c` object key pointer `key` directly as a 256-byte ioctl argument (`_IOW(..., char[MAX_KEYLENGTH])`). Inside `dummy_psu.c:534`, `copy_from_user(&psp, arg, 256)` reads 256 bytes starting at `key`, reading past the end of short heap key allocations (typically 20-40 bytes) into unrelated heap bytes or faulting with `-EFAULT`.
4. Unbounded memory leak (line 101): `json_object_put(jobj)` is never called, leaking one parsed JSON tree per line.
5. Unchecked `calloc` and repeated `close(0)` (lines 41-42, 55): `power_supplies` is zero-initialized by `calloc`, so every unused slot has `fd == 0`. `clean_power_supplies()` checks `if (power_supplies[i].fd >= 0) close(power_supplies[i].fd);`, closing stdin (`fd 0`) up to `MAX_PSU` (8) times.
6. Shell command construction via `popen()` (lines 73-90): `argv[1]` (up to 33 bytes) is appended directly to `cmd` and passed to `popen(cmd, "r")` rather than `fork`/`execv`. (In systemd usage `%i` comes from the unit instance name, not the remote peer, so this part is local hardening unless a caller forwards untrusted unit names.)

## Threat-model placement

- Attacker and control: a compromised power-supply backend qube (if `qubes.PowerSupply` is served by a non-dom0 `sys-power`/service qube rather than dom0) controlling JSON output on `qubes.PowerSupply` stdout.
- Boundary crossed: `qubes.PowerSupply` backend qube -> receiving qube's root `qubes-psu-client` process and kernel `/dev/dummy_psu` ioctl interface.
- Precondition: opt-in `qubes-dummy-psu` installed and `qubes-psu-client@<backend>.service` enabled. When dom0 serves `qubes.PowerSupply`, dom0 is already trusted by the receiving qube, which reduces cross-boundary impact to opt-in non-dom0 power domains plus local reliability/hardening.

## Minimal reproduction idea

Build `receiver/qubes-psu-client.c` with ASan/UBSan and point it at a mock `qrexec-client-vm` emitting (a) `{"TYPE":"BATTERY"}` (missing `"NAME"` -> immediate NULL dereference at line 104), (b) `{"NAME":"BAT0","TYPE":"BATTERY","POWER_SUPPLY_PROP_STATUS":null}` (NULL dereference at line 210), and (c) a 300-byte `"NAME"` string plus `"POWER_SUPPLY_PROP_STATUS":"Charging"` while tracing `ioctl` buffer lengths to observe both the missing NUL terminator at byte 255 and the short `key` pointer passed to a 256-byte `IOCTL_PSU_ADD_PSP`.
