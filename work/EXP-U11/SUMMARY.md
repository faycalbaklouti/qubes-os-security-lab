# EXP-U11: Qubes Windows Tools and Xen Windows PV drivers at upstream HEAD (12 Dec 2026)

Two new low-severity bugs were confirmed, and neither is a demonstrated security break across qubes. The main cross-qube entry point into a Windows qube, `qubes.Filecopy`, held up against 36 hostile file names in a live test. Coverage is partial: several driver and GUI-agent files named in the task were not read line by line (listed under "Not covered").

Nothing was posted publicly, mailed or sent to Matrix, and the tracker was not touched.

## Findings

| # | Severity | Component | Boundary | Default or opt-in | Evidence tier | PoC result |
|---|---|---|---|---|---|---|
| 01 | low | `xenvif.sys` receive path (`ReceiverRingProcessLargePacket`), upstream master `c042e3b` and the Qubes pin `94853a0` | NetVM backend to Windows guest kernel | opt-in (QWT with PV network drivers) | driver source in an ASan/UBSan harness; not run in Windows | A GSO-marked frame whose IP length field is smaller than its headers makes the driver pass on up to 65535 bytes it never wrote (default settings), or build segments until the packet cache is empty (Large Receive Offload disabled). 7 malformed cases fail before the 10-line patch and pass after; 6 regression cases pass on both. |
| 02 | low | `file-sender.exe` (`ProcessDirectory`), qubes-core-agent-windows `02d51a1`, QWT 4.3.0-1 | none crossed; a sender's symlink affects a later copy to a third qube | opt-in (QWT) | live, bare-metal Qubes OS 4.3.2, Windows 11 qube, shipped binary; patched side is a mingw test build | Copying a received folder onwards also sends the target of a directory symlink inside it; a link to the parent makes the copy never finish. With the 8-line patch only the folder's own files are sent; a link-free folder copies the same before and after. |

Details, traces and patches: `finding-01/`, `finding-02/`, `findings.json`.

How to read these:

- 01 has the same attacker as the known xenvif items in advisory 40 (a compromised NetVM) but sits in a different function that those patches do not change. With default adapter settings the harness shows no loop and no out-of-bounds access, only bogus packet data handed to Windows. The resource exhaustion needs Large Receive Offload turned off. A hang or bug check of the Windows qube is my expectation, not an observation.
- 02 leaks nothing from outside `QubesIncoming\<sender>`: the receiver confines symlink targets to that directory (verified live). It is a behaviour difference from Linux, where symlinks are sent as symlinks.

## Open lead (unconfirmed)

After one test run was interrupted (qvm-run clients killed while a `file-sender.exe` was stuck on the parent-link case), qrexec in the Windows qube stopped answering (`qrexec-client: vchan connection timeout`) until the qube was restarted. I did not investigate the cause. It may be a consequence of how the test was torn down. Worth one look by the verifier lane: if a calling qube can bring the Windows agent into that state by abandoning connections, that would be a denial of service against the qube's qrexec. Trace: `live/t5b-attempt1.log`, `live/NOTES.txt`.

## Surfaces that held up

Full list with file and line references: `covered-clean.md`.

- `qubes.Filecopy` into Windows (`file-receiver.exe`), live: `..`, absolute, UNC, `\\?\`, drive-letter, alternate-data-stream, overlong UTF-8, reserved device names, trailing dot and space, long names, and symlink targets (absolute, UNC, upward, chained, dot-dot-space) all stayed inside `Documents\QubesIncoming\<sender>` or were refused. UNC names are rejected by a lexical check before any file system call, so no SMB connection is made.
- qrexec agent and wrapper: service name and `%1` handling, data message length checks, clipboard paste, file-sender reply parsing.
- vchan on Windows (`libxenvchan`, the Qubes wrapper): ring order validation and index bounds against a hostile peer.
- xenvif packet parser (`parse.c`, the code that sees packets from remote peers), checksum walks, the control ring; xennet receive; xenvbd response handling and backend XenStore values.
- xeniface device and WMI ACLs (live listing): SYSTEM and Administrators only, apart from the two event classes already known as PV-F5.
- qvm-create-windows-qube changes since advisory 63.

## Not covered

The task asked for every file line by line; this pass did not get there. Not read line by line:

- GUI agent: `capture.c`, `main.c`, `send.c`, `resolution.c`, including the new framebuffer copy code (`790d5da`, `036b5a7`, `5f7f503`). Only `vchan-handlers.c` was read in full.
- xenbus at upstream master (store, event channels, grant table, the new cache allocator `2c88bee`).
- xeniface `wmi.c` after the 11 Dec commits, `ioctl_evtchn.c`, `ioctl_store.c`, `ioctl_suspend.c` (only the buffer capture helper and the grant-table bounds were checked).
- xenvif `transmitter.c`, `frontend.c`, `mac.c`, `pdo.c`; xennet OID handling; xenvbd beyond the response path and disk-info parsing; `xencrsh`.
- xencons, xenhid, xenvkbd (not shipped by QWT).
- QubesDB `db-cmds.c` on Windows, `relocate-dir`, `network-setup`, `advertise-tools`, the installer WiX files.

Not tested live: any PV network or block path (the test qube has no NetVM and no foreign block device), a GuiVM, Windows 10 or Server.

## Environment

- Sources: fresh clones on the build host under `/srv/qubes-lab/runs/EXP-U11/src/` (revisions in `covered-clean.md`). The finding-01 harness runs there (`f01/`); branches `u11/gso-rx-length` and `u11/gso-rx-length-qubes-pin` in `src/upstream-pv/xenvif`, `u11/file-sender-links` in `src/qubes-core-agent-windows`.
- Live host: bare-metal Qubes OS 4.3.2 (`perf2bm`), dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM off, `qubes-windows-tools-4.3.0-1.fc41`. Test qubes `e2e-u11-win` (clone of the existing QWT Windows 11 qube) and `e2e-u11-snd` (Fedora 44), policy file `/etc/qubes/policy.d/29-e2e-u11.policy` naming only these two. No dom0 package or global setting was changed and `/root/e2e/LOCK` was not needed. Both qubes are halted and were left in place for the verifier lane; scripts and logs are in `/root/e2e/EXP-U11/` and copied to `live/`.
- No Fable or Gemini cross-check has been run on either finding yet.
