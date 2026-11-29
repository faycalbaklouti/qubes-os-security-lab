# DID-05: dom0 qubesd persistence/load stability, qubes-dom0-update progress exit-code masking, and canonical-PTY backup passphrase truncation

- **Threat-Model Classification:** **DEFENSE-IN-DEPTH / DOM0-LOCAL HARDENING** (Outside cross-qube QSB boundary — requires dom0 admin actions, privileged Admin API property setters, or unusual user passphrases — still high-value upstream reliability/security fixes)
- **Date:** 2026-11-29
- **Components:** `QubesOS/qubes-core-admin` (`525f223`), `QubesOS/qubes-core-admin-linux` (`27643ac`)
- **Severity:** **MEDIUM** (dom0 persistence/boot lockout & silent dom0 update failure)
- **Full Audit Report:** [audit/phase1/core-admin.md](../../audit/phase1/core-admin.md)

## Summary

1. **Dotted qube name assigned as `guivm`/`audiovm` prevents `qubesd` from starting (`qubes/vm/__init__.py:79, 211-213`, `qubes/api/admin.py:1732`) — MEDIUM:** Qube names allow `.` while tags forbid `.`; setting `audiovm`/`guivm` to a dotted qube persists invalid state that throws `ValueError` inside `Qubes.load()` on next dom0 boot.
2. **Control characters (`\x0b`, `\x0c`) in string properties permanently poison `app.save()` (`qubes/__init__.py:438-439`) — MEDIUM:** `string.printable` allows `\x0b`/`\x0c`, which `lxml` rejects, breaking XML persistence for every subsequent `qubesd` state change system-wide until reset.
3. **`qubes-dom0-update` progress mode ignores download failure and clears `updates-available` (`dom0-updates/qubes-dom0-update:400`) — MEDIUM:** Without `pipefail`, `qvm-run ... | sed ... ; RETCODE=$?` reads `sed`'s exit code `0`, falsely reporting "No updates available" and clearing the `updates-available` feature on failed dom0 update downloads.
4. **Malformed Admin API params & unbounded `int()` digits (`admin.py:1633`, `misc.py:141`, `dispvm.py:85`) — LOW:** Missing `=`/`+` raises unhandled exceptions in `qubesd`; >4300-digit values in `qubes.NotifyUpdates` or `preload-dispvm-max` hit Python's `int` string conversion limit.
5. **Backup passphrase sent over canonical-mode PTY (`qubes/backup.py:236`) — LOW:** Control bytes such as `0x15` (`Ctrl-U`) or `0x7f` are edited by the TTY line discipline, silently truncating the passphrase and `backup_id!filename!` prefix fed to `scrypt`.

## Patching & Verification

- Included in `fix-core-admin-all` (`patches/qubes-core-admin.patch`, `patches/qubes-core-admin-linux.patch`).
