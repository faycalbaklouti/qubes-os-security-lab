Fix a time-of-check to time-of-use race in the dom0 script runner that lets a standard Windows user replace an admin script between SHA-256 verification and `SYSTEM` execution.

`guest_run_ps` in `packaging/dom0/qwt-ng` copies the script with `qvm-copy-to-vm` into the signed-in user's writable `C:\Users\*\Documents\QubesIncoming\*` directory, checks its SHA-256 in place as `SYSTEM`, and then runs `& $s` directly from that same user-writable path. A local standard user can swap the file after `Get-FileHash` completes and gain `NT AUTHORITY\SYSTEM` execution inside the Windows qube.

`guest_run_ps` now creates a fresh directory under `%SystemRoot%\Temp` with inheritance disabled and an explicit `NT AUTHORITY\SYSTEM` and `BUILTIN\Administrators` DACL, reads the incoming file bytes into memory, checks the SHA-256 on those bytes, deletes the incoming file, and writes the verified bytes into the protected directory before executing. The optional key file is copied into the same protected directory rather than left in `QubesIncoming`.

Checked with `bash -n packaging/dom0/qwt-ng` and verified the protected staging directory ACL (`NT AUTHORITY\SYSTEM:FullControl`, `BUILTIN\Administrators:FullControl`) and script execution on Qubes OS 4.3.2 with Windows 11 (Build 26300.9457) and QWT-NG 4.3.49 (`ad7da1c68d90`). A live race exploit against a standard user account was not run. Proof: `<PROOF_URL>`.

<details><summary>Live protected staging ACL and execution check on Windows 11 (Build 26300.9457)</summary>

```text
=== TESTING SYSTEM-ONLY STAGING FOR guest_run_ps (U33-F08b) ===
STAGE_ACL=NT AUTHORITY\SYSTEM:FullControl:Allow; BUILTIN\Administrators:FullControl:Allow
STAGE_SHA=3a523f4888b336451b8592e14a4c5654ca0cf13b38374e5ce10f803b4d7a40e7 STAGE_OUT=STAGED_OK
```

</details>

Written with AI assistance.
