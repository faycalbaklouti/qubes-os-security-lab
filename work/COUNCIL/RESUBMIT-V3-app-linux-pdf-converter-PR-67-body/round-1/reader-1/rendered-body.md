qvm-convert-pdf fails when the PDF is on a different filesystem from the archive directory, for example in /tmp (a tmpfs in Fedora templates). The trusted PDF is written, but archiving the original in ~/QubesUntrustedPDFs fails with `[Errno 18] Invalid cross-device link`. The job fails, leaving the untrusted original beside the trusted PDF. This also applies to `--archive <dir>`.

Only when renaming the original fails with EXDEV does `shutil.move()` copy it to the archive and delete the source. Passing the archive directory to `shutil.move()` makes the move fail if a file or directory of the same name exists, leaving both untouched.  Any other rename error fails the job as before. 

[collapsed: Testing and verification]

[collapsed: Before (main)]

[collapsed: After (this branch), then a same-name file already in the archive]

[collapsed: Unit tests]

Fixes QubesOS/qubes-issues#11393

Written with AI assistance: AI found the bug, wrote the code and this text, and ran the unit tests and the Qubes OS 4.3.2 runs, with no manual checks.
