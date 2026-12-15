# Tracker notes from the lane RESUBMIT-CODE-doc (14 Dec 2026)

Things seen while revising QubesOS/qubes-doc#1787 and #1788 that are not part of either PR. Nothing here was submitted anywhere. Written by Claude Fable 5.2.

## 1. Unconfirmed lead, security: the v4 emergency restore page extracts the backup's outer archive with plain tar, before anything is verified

Status: shown once by this lane in a container; not verified by a second model family; no duplicate search beyond the two below; no priority judged; no fix written. It needs its own verifier lane before anything is sent.

What breaks. A Qubes backup file is a plain tar archive. Its members are encrypted and authenticated one by one, but the archive itself is not: anyone who can modify the stored backup can add members. Steps 1 and 7 of `user/how-to-guides/backup-emergency-restore-v4.rst` (main `43dfee9c`) extract members from it with `tar -i -xvf` into the directory the reader works in, which the page's prompts show as the home directory. GNU tar follows a symlink member whose target stays inside that directory. So an added member `backup-header -> .`, followed by `backup-header/<any name>`, makes step 1 write a file with a name and content of the archive's choosing into the working directory. `vm123 -> .` does the same for step 7. Step 3 then runs `scrypt dec -P backup-header.hmac backup-header.verified`, and if the archive planted `backup-header.verified` as a link, `scrypt` writes the (genuine) header through it and overwrites the link's target; step 3 still prints "Files backup-header and backup-header.verified are identical".

On what grounds this would be a security item. Attacker: whoever can modify the stored backup file (the drive, server or qube that holds it); no passphrase needed. Boundary: the files of the restoring user outside the backup, on the system used for the restore. Precondition: the owner restores with the manual procedure, with GNU tar, in a directory that holds other files (the page shows `~`). Shown: marker files written into the working directory by step 1's and step 7's commands, and a file that is not part of the backup overwritten by step 3's command. Not shown: anything beyond marker files; no startup file was written and no command ran.

How to see it. `lead-outer-tar/` in the lane dir: `mk-marker.py` builds a 20 KB archive from the metadata members of a real backup made by Qubes OS 4.3.2 plus five added members; `lead-test.sh` runs the page's step 1, step 3 and step 7 commands on it in a Debian 13 container (tar 1.35, scrypt 1.3.3-1) and then the same steps on the unmodified metadata as a control; `lead-test.out` is the output:

```
--- the working directory after step 1:
    lrwxrwxrwx 1 root root   11 Jan  1  1970 backup-header.verified -> my-file.txt
    -rw-r--r-- 1 root root   33 Jan  1  1970 marker-from-step-1.txt
    marker-from-step-1.txt: written by the archive in step 1
Files backup-header and backup-header.verified are identical
    [step 3 exit status 0]
    my-file.txt now: 120 bytes: version=4 encrypted=True compressed=True compression-filter=
    marker-from-step-7.txt: written by the archive in step 7
```

Relation to #1788. Independent of it: the page has this before and after that PR. It is the reason #1788's revision creates its temporary file with `mktemp` and not under a fixed name (test output in `PR-1788/design-tests/symlink-tests.out`).

Duplicate search so far (anonymous GitHub search, 14 Dec 15:20 UTC): qubes-issues has no issue on it (`emergency restore scrypt` gives #4727 and #7797, both closed and unrelated); qubes-doc has no open PR on this page besides ours (#1788) and the re-indent in #1780.

For whoever takes it: the owner is the two extraction steps, not the later commands. Options to weigh with the council: restore in a new empty directory; extract the three metadata members to stdout (`tar -xOf`) so no link can be created; list the archive first and stop at any member that is not a regular file. The maintainers' own tool reads the archive through `qfile-dom0-unpacker`, not through tar's file creation.

## 2. Firewall page, wording (not security, tracker only)

`user/security-in-qubes/firewall.rst` at main `43dfee9c`: "unstrusted" on lines 243 and 327; "for example ``10044``" on line 247 above a command that uses `10444` (line 259); the prompts `[user@untrusted #]$` on lines 225, 239, 259 and 279 mix the root and the user prompt sign. No patch written; the stop on non-security submissions applies.

## 3. Emergency restore page, small things (not security, tracker only)

- The fallback download on line 39, `https://yum.qubes-os.org/r4.0/current/vm/fc28/rpm/scrypt-1.2.1-1.fc28.x86_64.rpm`, answers 404 (checked 14 Dec 15:07 and 15:13 UTC).
- `set +H` in step 3 is a bash option; dash answers "Illegal option -H" with exit status 2 and carries on.
- Each `scrypt dec` of a part made by Qubes OS 4.3.2 took 2.4 s on an idle bare-metal Qubes OS 4.3.2 dom0 with KSM off, whatever the part's size (N = 262144, r = 8, p = 6: key derivation), so a restore spends about 40 minutes on key derivation per 100 GiB of backup (`PR-1788/design-tests/timing-bare-metal.out`). Not a bug; it matters for any design that would run `scrypt` twice per part. An earlier measurement in a container on a busy virtual machine with KSM switched on gave 5.1 s (`timing.out`, kept in the lane dir only).
- After a failed step 8 the page says "If this pipeline fails, it is likely that the backup is corrupted or has been tampered with." It doesn't say that a `private.img` left behind by the failed run is incomplete and shouldn't be mounted. The page's commands leave such an image today (24 of 24 runs with a modified first part), and so do the commands of #1788 when a later part fails (a shortened image without a changed byte). A critic of council round 2 proposed "If any command reports an error, do not mount ``private.img``. It may be incomplete." Left out of #1788 as wording beyond the bug; a maintainer may want it.
