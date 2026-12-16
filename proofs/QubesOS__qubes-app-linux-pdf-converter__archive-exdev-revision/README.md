# qvm-convert-pdf: archiving originals from another filesystem (proof for the revised PR)

`qvm-convert-pdf` fails on a PDF stored on another filesystem than the archive directory, for example in `/tmp` (a tmpfs in Fedora templates) or on a mounted drive. It writes the trusted PDF, then fails with `[Errno 18] Invalid cross-device link` while it moves the original to `~/QubesUntrustedPDFs`. The revised branch of [QubesOS/qubes-app-linux-pdf-converter#67](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67) keeps the rename in `Job._archive()`. Only when the rename fails with EXDEV does it move the file into the archive directory with `shutil.move()`.

## What was tested

| | |
|---|---|
| Base | main `7ea66b6b668d` (version 2.2.2) |
| Branch | `812e1f9` client: archive originals stored on another filesystem, then `2e523a5` tests: archive an original from another filesystem |
| Final tree | `3d0ea89bf6362d75cf4c95656b0252b6faf711e7` |
| Patch | [branch.patch](branch.patch) |

## Live run on Qubes OS 4.3.2 (16 Dec 2026, 08:12 to 08:20 UTC)

The system was bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-dom0` 4.3.53). Each log header records the host state. Both RPMs were built with the repository's own spec in a Fedora 44 container, one from main and one from the branch ([rpms-built.txt](logs/rpms-built.txt), [build.sh](scripts/build.sh)). Each was installed in turn in a throwaway clone of the Fedora 44 template, with no network. That template backed both the client qube and its disposable. The run went main, then the branch, then main again, with a fresh client qube for each phase ([all.sh](scripts/all.sh), [pdf.sh](scripts/pdf.sh)). The client code in the branch RPM is byte-identical to `client.py` in the final tree. The throwaway qubes were removed afterwards.

| Case | main 7ea66b6 | branch |
|---|---|---|
| `qvm-convert-pdf /tmp/doc.pdf` (tmpfs) | 0/1, Errno 18, exit 1, `doc.pdf` left in `/tmp` | 1/1, exit 0, `doc.pdf` in `~/QubesUntrustedPDFs` |
| PDF on a loop-mounted ext4 image (`/mnt/disk`) | 0/1, Errno 18 | 1/1, archived |
| `--archive ~/myarchive /tmp/custom.pdf` | 0/1, Errno 18 | 1/1, archived in `~/myarchive` |
| `~/m1.pdf /tmp/m2.pdf ~/dir` (the directory holds a 1-page and a 3-page PDF) | 3/4, `m2.pdf` fails | 4/4 |
| PDF in the home directory | 1/1 | 1/1 |
| `--in-place` on a `/tmp` file | 1/1, original removed | 1/1, original removed |
| file of the same name already in the archive, PDF in home | 1/1, old file replaced | 1/1, old file replaced |
| file of the same name already in the archive, PDF in `/tmp` | 0/1, Errno 18, old file kept | 0/1, `Destination path ... already exists`, old file kept (same sha256) |
| directory of the same name in the archive, PDF in `/tmp` | 0/1, Errno 18, both kept | 0/1, `Destination path ... already exists`, both kept, directory empty |
| directory of the same name in the archive, PDF in home | 0/1, Errno 21 | 0/1, Errno 21 |
| read-only archive directory with a file of the same name | 0/1, Errno 13, old file kept | 0/1, Errno 13, old file kept |

Main and main again gave the same result in every case. Logs: [live-main.log](logs/live-main.log), [live-branch.log](logs/live-branch.log), [live-revert.log](logs/live-revert.log), [tplinstall.log](logs/tplinstall.log).

So the only cases that change are the ones that failed with EXDEV and had a free name in the archive. A collision across filesystems still fails and keeps both files, as on main. Only the error message differs.

## Unit tests and lint

[unit-tests-final-tree.log](logs/unit-tests-final-tree.log) has one run per commit of the CI test command (`python3 -m coverage run -m unittest discover -p test_\*.py -v -s qubespdfconverter -t .`). Each ran as an unprivileged user on Python 3.12.3, from [arms-v5.sh](scripts/arms-v5.sh).

| Tree | Result |
|---|---|
| main 7ea66b6 | 95 tests, OK |
| fix commit only | 95 tests, OK |
| fix and tests | 97 tests, OK |
| fix and tests, `client.py` taken from main | 97 tests, 1 error: `OSError: [Errno 18] Invalid cross-device link` in `test_014_archive_from_other_filesystem` |

pylint with the repository's settings reports the same single warning in the server module on main and on the branch, and nothing new.

[archive-collisions.log](logs/archive-collisions.log) calls the archive method body of main, of the previous revision (tree `3129662`) and of this tree. The source is first on tmpfs with the archive on ext4, then both are on one filesystem. The script is [archive-collisions.py](scripts/archive-collisions.py). Across filesystems, the previous revision replaced a same-name file and moved the original into a same-name directory. This tree refuses both and keeps both files.

## Not tested

- The file-manager action ("Convert to trusted PDF"). Only the command line was run.
- A real USB drive. A loop-mounted ext4 image stands in for another mounted filesystem.
- Debian templates.

Written with AI assistance: AI wrote the code and this page, built the RPMs and ran every test, with no manual checks.

<!-- models: QubesOS/qubes-app-linux-pdf-converter#67 -->
## Models used for each step of QubesOS/qubes-app-linux-pdf-converter#67

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: no record names the finder) |
| verification | Claude Opus 5.5 (live RPM runs of 12 Dec, session K2 ses_d96880f39ffeIyPxPJjRGgaz6V); Claude Opus 5.5 (this lane: unit-test arms, collision checks, RPM builds and live RPM runs on bare-metal Qubes OS 4.3.2 for trees 3129662 and 3d0ea89) |
| code | Claude Opus 5.5 (this lane, transcript /srv/lanes/RESUBMIT-V3-app-linux-pdf-converter/out.jsonl and attempt-*/out.jsonl: the EXDEV-only fallback and both tests, written fresh from main in round 4; in round 5 the one-line change shutil.move(self.path, archive) that GPT 6.3 Astra proposed in shape round 4 and the orchestrator chose, applied in this session). The first version of 12 Dec (Claude Opus 5.5, session L1c) is no longer in the tree. |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB), GPT 6.3 Astra: plan round 1, shape rounds 2-5 (round 5 ship on tree 3d0ea89), GPT 6.3 Astra: body round 1 cut and reader |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py); cut-only edits and reader by GPT 6.3 Astra (body round 1); fact sheet, one corrected collision sentence, trailer order, disclosure sentence and one whitespace fix by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, kept bug:low) |
<!-- /models: QubesOS/qubes-app-linux-pdf-converter#67 -->
