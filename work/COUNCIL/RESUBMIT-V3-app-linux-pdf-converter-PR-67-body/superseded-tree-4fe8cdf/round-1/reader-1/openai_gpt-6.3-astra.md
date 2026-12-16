1. `qvm-convert-pdf` produces a trusted PDF but fails to archive the original when the archive is on another filesystem. The PR switches both file moves to `shutil.move()` so they work across filesystems.

2. Users converting a PDF from `/tmp` on Fedora, or using `--archive` on another filesystem, get a failed job and an untrusted original left beside the trusted PDF.

3. Both moves use `shutil.move()`. If the archive already contains a directory with the original's name, the original goes inside that directory.

4. `shutil.move()` preserves the existing rename behavior on the same filesystem and handles moves across filesystems by copying and deleting.

5. Is the change in behavior for an existing directory intentional? I'd also check what happens if the copy fails, the destination file already exists, or deleting the original fails after a successful copy.

6. “Written with AI assistance: AI found the bug, wrote the code and this text, and ran all tests on Qubes OS 4.3.2, with no manual checks.”

7. Yes. I'd look for a successful conversion from `/tmp`, confirmation that the original reached the archive, and regression coverage for same-filesystem moves and destination name collisions.
