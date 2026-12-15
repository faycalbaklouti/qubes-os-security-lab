# finding-02: file-sender follows directory symlinks inside a copied folder

Status: reproduced live with the shipped QWT 4.3.0-1 binary in a Windows 11 qube. No security impact demonstrated; this is a robustness bug. Needs the verifier lane before anything is posted.

## What breaks

When a Windows qube copies a folder to another qube ("Send To > Copy to other qube", `file-sender.exe`), a directory symlink or junction inside that folder is treated as a normal directory. The sender walks into it and sends whatever it points to as regular files. A link that points to a parent directory makes the walk recurse until the path is too long, and the copy never completes.

On Linux, `qfile-agent` sends a symlink as a symlink and does not follow it. The Windows sender has a `FIXME: symlink` and a disabled block where that would go (`file-sender.c:190, 223-235`).

## How a qube can set this up

`file-receiver.exe` creates symlinks that a sending qube asks for (the installer grants Users the privilege for it). The target must stay inside `Documents\QubesIncoming\<sender>`, so a sender can only link to things it sent itself. If the user later forwards one received folder to a third qube, the link pulls in other files from the same sender's incoming directory, or stops the copy.

## Impact, stated carefully

- The link target is confined to the sending qube's own incoming directory (verified live, see `covered-clean.md` section 1). So the extra files are ones that same qube delivered earlier. They only matter if the user edited or added files there, or expected to forward one folder and not the rest. No read outside `QubesIncoming\<sender>` was achieved.
- With a link to the parent directory, the forward copy does not finish: nothing arrives and `file-sender.exe` is still running after 15 s (the test then stops it). The sender of the original folder can therefore make that folder impossible to forward.
- Links the user created (or junctions already present in a profile) are followed too; that case was not tested.

Suggested rating: low. Suggested title: `file-sender: follows directory symlinks inside a copied folder [bug:low]`.

## Reproduction (live)

Host: Qubes OS 4.3.2 on bare metal, `qubes-windows-tools-4.3.0-1.fc41`, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM off. Windows 11 26H2 qube `e2e-u11-win`, Fedora 44 qube `e2e-u11-snd`, policy `allow` for `qubes.Filecopy` in both directions between these two qubes only.

1. `e2e-u11-snd` sends `other/not-selected.txt`, `fwd/photo.txt` and a symlink `fwd/more -> ../other` (`poc/pack.py` speaks the Filecopy format, so the link is sent as a link).
2. In `e2e-u11-win`, copy only `fwd` to `e2e-u11-snd` with the command the Send To shortcut runs:
   `qrexec-client-vm.exe e2e-u11-snd|qubes.Filecopy|user|"...\file-sender.exe" %USERPROFILE%\Documents\QubesIncoming\e2e-u11-snd\fwd`
3. List what arrived.

Before and after (`poc/t5-filesender-before-after.log`, `poc/t5b-filesender-regression.log`):

| Scenario | Installed QWT 4.3.0-1 and test build of main | Test build with the patch |
|---|---|---|
| `fwd/more -> ../other` | receives `fwd/more/not-selected.txt` as a regular file | receives `fwd/photo.txt` only |
| `fwd/up -> ..` | receives nothing; sender still running after 15 s | receives `fwd/photo.txt`; sender exits |
| no links (nested directories, empty directory) | all 5 entries arrive | all 5 entries arrive |

```
--- scenario link-to-sibling, sender build: installed
      ./fwd
      ./fwd/more
      ./fwd/more/not-selected.txt
      ./fwd/photo.txt
--- scenario link-to-sibling, sender build: patched
      ./fwd
      ./fwd/photo.txt
--- scenario link-to-parent, sender build: installed
    sender still running after 15 s (pid 9112); stopped by the test
--- scenario link-to-parent, sender build: patched
      ./fwd
      ./fwd/photo.txt
    sender has exited
```

## Fix

`patch/0001-file-sender-don-t-follow-symlinks-and-junctions-insi.patch` (8 lines in `ProcessDirectory`): skip entries that are symlinks or junctions (`FILE_ATTRIBUTE_REPARSE_POINT` with a name-surrogate tag) while walking a directory. Other reparse points, such as cloud placeholders, are read as before, and a link named directly on the command line is still followed. Sending links as links would match Linux more closely, but needs the receiver side and more code; that is a design question for the maintainer.

## What the "patched" build is

The before/after used two test builds of `file-sender.exe` made with mingw-w64 gcc 13 on the build host (`poc/build.sh`): `stock` from main `02d51a1` and `patched` from the same tree plus the patch, with the windows-utils sources compiled in. They are not the MSVC build that QWT ships. The `stock` test build behaves like the installed binary in all three scenarios, which is why it is in the table.

| Binary | sha256 |
|---|---|
| installed (QWT 4.3.0-1) | `1748c2681c5362515ed528df5883b505608db15853cdc36ba320abe8cd0d8a42` |
| test build, main | `bfb8032e2f2bb05ae54bb7796994bb56a3925ace8e0793e059aa7391ff8aad7e` |
| test build, patched | `2e34769e1d9690a98e9f6b5ab206ef0147930b92259a8a480e6a9b7e766d44e5` |

## Not covered

- A full QWT installer built from the patched branch with the EWDK, and the Send To shortcut clicked in Explorer (the test ran the shortcut's command line through qrexec).
- Junctions, user-created links, Windows 10.
- Two test problems, recorded in `live/NOTES.txt`: the first run of the no-links scenario was cut off because the lane shut a test qube down too early, and after that qrexec in the Windows qube stopped answering until the qube was restarted. The scenario was then run again from a fresh boot (`t5b`). The cause of the qrexec stall was not investigated; see the open lead in `SUMMARY.md`.

## Duplicate check

Tracker `advisories/`, `proofs/`, `docs/` and the earlier coverage ledger list `file-sender.c` as "no issue"; none of the open QWT PRs (core-agent-windows 19, 20, 21; windows-utils 11; gui-agent-windows 15, 16) touch `ProcessDirectory`. GitHub issue search on 12 Dec 2026 (`repo:QubesOS/qubes-issues symlink windows "file-sender"`, `repo:QubesOS/qubes-core-agent-windows symlink`): only the general Windows 10/11 support issue 1861 and an unrelated closed build PR matched; nothing about the sender following links.
