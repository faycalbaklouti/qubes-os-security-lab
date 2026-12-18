# qvm-convert-pdf: archiving fails for PDFs outside the home filesystem (end-to-end proof)

When a PDF is stored outside the home filesystem, qvm-convert-pdf writes the trusted PDF but then fails to archive the original. It stops with `[Errno 18] Invalid cross-device link`, for example for a file in `/tmp` or on another mounted drive. An RPM with the tested one-line fix, `shutil.move()` instead of `Path.rename()`, was tested live on bare-metal Qubes OS 4.3.2. With it, every case of the table archived the original.

The live runs are in [`logs/live-main.log`](logs/live-main.log) and [`logs/live-patched.log`](logs/live-patched.log).

Pull request: [QubesOS/qubes-app-linux-pdf-converter#67](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67), merged on 16 December 2026 at head `4ba540ac`. It fixes [QubesOS/qubes-issues#11393](https://github.com/QubesOS/qubes-issues/issues/11393), which was closed as completed the same day. The merged fix differs from the one tested here. It keeps `rename()` and falls back to `shutil.move()` only on a cross-device error, and its tests are in the existing test class. The [revision record](../QubesOS__qubes-app-linux-pdf-converter__archive-exdev-revision/README.md) tests that version.

## Result

| Case | main 7ea66b6 | main + fix |
|---|---|---|
| A1 PDF in `/tmp` (tmpfs) | 0/1, Errno 18, exit 1 | 1/1, exit 0, archived |
| A2 PDF on a loop-mounted ext4 image | 0/1, Errno 18 | 1/1, archived |
| R1 PDF in the home directory | 1/1 | 1/1 |
| R2 `--in-place` on a `/tmp` file | 1/1, original removed | 1/1, original removed |
| R3 `--archive` to another folder, `/tmp` file | 0/1, Errno 18 | 1/1, archived there |
| R4 same name in the archive, home file | 1/1, overwrites | 1/1, overwrites |
| R4 same name in the archive, `/tmp` file | 0/1, Errno 18 | 1/1, overwrites |
| R5 four PDFs in one call, one in `/tmp` | 3/4, m2 fails | 4/4 |

A1 ran `qvm-convert-pdf /tmp/doc.pdf`. On main, `doc.pdf` was left in `/tmp`, and with the fix it was in `~/QubesUntrustedPDFs`. The image of A2 was mounted on `/mnt/disk`. R3 ran `--archive ~/myarchive /tmp/custom.pdf`, and the fix archived the file in `~/myarchive`. R5 ran `~/m1.pdf /tmp/m2.pdf ~/dir`, where `dir` holds a 1-page and a 3-page PDF.

The unit tests ran in a Fedora 44 container as uid 1000 ([`logs/unit-tests.log`](logs/unit-tests.log)). On main 95 passed, and with the fix 96 passed. The new `TC_Archive` test alone fails on main.

## How the test was run

- RPMs were built with the own spec of the repository, `rpm_spec/qpdf-converter.spec.in`, in a Fedora 44 container ([`scripts/build.sh`](scripts/build.sh)):
  - `qubes-pdf-converter-2.2.2-1.k2a.main` from upstream main 7ea66b6.
  - `qubes-pdf-converter-2.2.2-1.k2b.exdev` from main plus the patch [`patch/0001-...patch`](patch/0001-client-archive-originals-stored-on-another-filesyste.patch).
- Each RPM was installed offline in the template clone with `dnf install ./x.rpm`. The script is [`scripts/tplinstall.sh`](scripts/tplinstall.sh), and its output is [`logs/tplinstall.log`](logs/tplinstall.log).
- Each phase used a fresh client qube with an empty home.
- [`scripts/pdf.sh`](scripts/pdf.sh) is the test script, run in dom0. The test used `/tmp` and a loop-mounted ext4 image.

The shipped package, 2.2.1-1.fc44 in an unmodified `fedora-44-xfce`, shows the same failure. That is an earlier run in a separate throwaway qube, [`logs/live-shipped-2.2.1.log`](logs/live-shipped-2.2.1.log).

## Environment

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41`.
- A throwaway template cloned from `fedora-44-xfce`, used by a throwaway client qube and a throwaway disposable template. The disposable template has `template_for_dispvms=True` and is set as the `default_dispvm` of the client. No network.

## Not tested

- The file-manager action ("Convert to trusted PDF"). Only the command line was run, so the texts of the issue and the pull request don't mention the action.
- A real USB drive. A loop-mounted ext4 image stands in for another mounted filesystem.
- Debian templates.

## Files

- [`logs/live-main.log`](logs/live-main.log) and [`logs/live-patched.log`](logs/live-patched.log): the live runs, raw, including the tqdm progress lines.
- [`logs/live-shipped-2.2.1.log`](logs/live-shipped-2.2.1.log): the shipped 2.2.1 package, with the same failure.
- [`logs/unit-tests.log`](logs/unit-tests.log): the unit tests on main and with the fix.
- [`logs/rpms-built.txt`](logs/rpms-built.txt): the built RPMs.
- [`logs/tplinstall.log`](logs/tplinstall.log): the install into the template clone.
- [`scripts/build.sh`](scripts/build.sh): the RPM build.
- [`scripts/tplinstall.sh`](scripts/tplinstall.sh): the install script.
- [`scripts/pdf.sh`](scripts/pdf.sh): the test script, run in dom0.
- [`scripts/unit.sh`](scripts/unit.sh): the unit tests.
- [`patch/`](patch/): the tested commit, as it would have been submitted (unsigned).

<!-- models: QubesOS/qubes-issues#11393 -->
## Models used for each step of QubesOS/qubes-issues#11393

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by GPT 6.3 Astra, rounds 2 cut-only edits and reader by GPT 6.3 Astra |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council), fact sheet, plan and restorations by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11393 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
