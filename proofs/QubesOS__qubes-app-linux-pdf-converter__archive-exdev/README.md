# qvm-convert-pdf: archiving fails for PDFs outside the home filesystem (end-to-end proof)

Converting a PDF stored outside the home filesystem (`/tmp`, another mounted drive) writes the trusted PDF and then fails with `[Errno 18] Invalid cross-device link` while archiving the original. The one-line fix (`shutil.move()` instead of `Path.rename()`) was built as an RPM and tested live on bare-metal Qubes OS 4.3.2.

## Environment

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53-1.fc41`.
- Throwaway template cloned from `fedora-44-xfce`, used by a throwaway client qube and a throwaway disposable template (`template_for_dispvms=True`, set as the client's `default_dispvm`). No network.
- RPMs built with the repo's own `rpm_spec/qpdf-converter.spec.in` in a Fedora 44 container (`scripts/build.sh`):
  - `qubes-pdf-converter-2.2.2-1.k2a.main` from upstream main 7ea66b6
  - `qubes-pdf-converter-2.2.2-1.k2b.exdev` from main + `patch/0001-...patch`
- Installed offline in the template clone with `dnf install ./x.rpm` (`scripts/tplinstall.sh`, `logs/tplinstall.log`). The client qube was recreated for each phase so every phase starts with an empty home.
- The shipped package (2.2.1-1.fc44, unmodified `fedora-44-xfce`) shows the same failure: `logs/live-shipped-2.2.1.log` (earlier run in a separate throwaway qube).

## Result (`logs/live-main.log` vs `logs/live-patched.log`)

| Case | main 7ea66b6 | main + fix |
|---|---|---|
| A1 `qvm-convert-pdf /tmp/doc.pdf` (tmpfs) | 0/1, Errno 18, exit 1, `doc.pdf` left in `/tmp` | 1/1, exit 0, `doc.pdf` in `~/QubesUntrustedPDFs` |
| A2 PDF on a loop-mounted ext4 image (`/mnt/disk`) | 0/1, Errno 18 | 1/1, archived |
| R1 PDF in the home directory | 1/1 | 1/1 |
| R2 `--in-place` on a `/tmp` file | 1/1, original removed | 1/1, original removed |
| R3 `--archive ~/myarchive /tmp/custom.pdf` | 0/1, Errno 18 | 1/1, archived in `~/myarchive` |
| R4 same name already in the archive (home file; `/tmp` file) | 1/1 (overwrites); 0/1 Errno 18 | 1/1 (overwrites); 1/1 (overwrites) |
| R5 `~/m1.pdf /tmp/m2.pdf ~/dir` (dir holds a 1-page and a 3-page PDF) | 3/4, m2 fails | 4/4 |

Unit tests (`logs/unit-tests.log`, Fedora 44 container, run as uid 1000): main 95 passed; with the fix 96 passed; the new `TC_Archive` test alone fails on main.

## Not tested

- The file-manager action ("Convert to trusted PDF"); only the command line was run, so the texts don't mention it.
- A real USB drive (a loop-mounted ext4 image stands in for another mounted filesystem).
- Debian templates.

## Files

- `logs/live-main.log`, `logs/live-patched.log`: the live runs (raw, including tqdm progress lines).
- `logs/live-shipped-2.2.1.log`: the shipped 2.2.1 package, same failure.
- `logs/unit-tests.log`, `logs/rpms-built.txt`, `logs/tplinstall.log`.
- `scripts/`: `build.sh` (RPM build), `tplinstall.sh`, `pdf.sh` (the dom0 test script), `unit.sh`.
- `patch/`: the commit as it would be submitted (unsigned).
- `issue.md`, `pr.md`: the texts (`<PROOF_URL>` points here).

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
