# pdf-converter: `qvm-convert-pdf --password` needs `qpdf`, which no package installs

Component: `QubesOS/qubes-app-linux-pdf-converter`, upstream main `7ea66b6b668d1005ca8bac66e4110803795a97ef` (version 2.2.2, 2026-12-10; still the head on 2026-12-12).

`Job._reencrypt()` in `qubespdfconverter/client.py` runs `qpdf --encrypt` to put the password back on the converted file. Neither the RPM spec, `debian/control` nor the PKGBUILD lists `qpdf`, and the default `fedora-44-xfce` template doesn't have it. So every `--password` conversion fails after the disposable has done the work. Plain functional bug; no security impact.

## Environment

| Item | Value |
|---|---|
| Host | bare-metal Qubes OS 4.3.2 (R4.3), Xen 4.19.6, `qubes-core-dom0-4.3.53-1.fc41` |
| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` = 0); not relevant to this functional test |
| Client | throwaway AppVM on a throwaway clone of `fedora-44-xfce` (no network). As cloned: `qubes-pdf-converter-2.2.1-1.fc44` (`rpm -V`: no changes), `qpdf` not installed, `qpdf-libs-12.3.2-1.fc44` and `poppler-utils-26.01.0-6.fc44` installed |
| Disposable | the system `default-dvm` (template `fedora-44-xfce`, `qubes-pdf-converter-2.2.1-1.fc44`), unchanged |
| qpdf | `qpdf-12.3.2-1.fc44.x86_64.rpm` sha256 `6f609aeb90901e0be60d2c37e8cfb1f860a49641c236de1744573805ac3ab39f`, `qpdf-libs-12.3.2-1.fc44.x86_64.rpm` sha256 `90469e0b32016bf3fce6cd62a00964a123abd053ddc6309464359bb04a010884` (Fedora 44 repository, copied into the template) |
| Shipped package | `qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm`, `rpm -K`: digests signatures OK, sha256 `a401bb233f8da7976b89c99c21ad19555866df1e00064ceed5e9bb01743615fd` (used to return the template to the shipped version) |
| Main + `Requires: qpdf` | `qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm`, built by the judge pass from main `7ea66b6` plus `build/0001-Add-qpdf-to-the-package-dependencies.patch` with the repository's spec, sha256 `5758d9ebbdaa4b6aed34a539332a935e59e77cf92ffa07a5e7a170b64a3f8c9b` |
| Test files | `samples/plain.pdf` (one page) and `samples/locked.pdf` (same page, AES-256, user and owner password `secret`), made with `samples/mk.sh` in a `fedora:44` container (qpdf 12.3.2); sha256 in `samples/mk.log` |

## Results

| Template content | `qvm-convert-pdf --password secret locked.pdf` | `qvm-convert-pdf plain.pdf` |
|---|---|---|
| Shipped 2.2.1, no qpdf (as in the default template) | fail: `[Errno 2] No such file or directory: 'qpdf'`, 0/1, no output file, exit 1 | done, 1/1 |
| Shipped 2.2.1 + qpdf | done, 1/1; `locked.trusted.pdf` is AES-256 encrypted, opens with `secret` | done, 1/1 |
| Main 7ea66b6 + `Requires: qpdf` (qpdf installed as its dependency; `rpm -qR` lists `qpdf`) | done, 1/1; output encrypted with `secret` | done, 1/1 |

## Logs

- `logs/runP-pdf.log`: environment, shipped run (P1), qpdf install (P2), and the main + `Requires: qpdf` run (P4). Its P3 section failed with `Request refused` / exit status 126 because another job restarted qubesd (11:00:01 to 11:00:47) while the disposable was being created; dom0's journal shows the `qubes.PdfConvert` request allowed at 11:00:36 and qubesd stopping at 11:00:43. That section has no result.
- `logs/runP3-pdf-shipped-plus-qpdf.log`: the shipped 2.2.1 + qpdf run, repeated afterwards (template downgraded back to the shipped, signature-checked 2.2.1 first; qpdf stays installed).
- `logs/P1-raw-locked.txt`, `logs/P3-raw-locked.txt`: the unfiltered terminal output of the `--password` command (`cat -v`). The traces show it with carriage-return progress updates split into lines and repeated lines dropped (`scripts/p-obs.sh`).
- `traces.md`: the trace set for the issue; qube names shortened.

## Not covered

- Debian templates: package metadata only (no `qpdf` in `Depends:` of 2.2.1 for Debian 12/13 or 2.2.2 in Debian 13 `security-testing`).
- The password prompt of the file-manager action, which calls the same client code.
- The template had no network, so its packages are as installed in `fedora-44-xfce`, not freshly updated.

<!-- models: QubesOS/qubes-issues#11397 -->
## Models used for each step of QubesOS/qubes-issues#11397

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (bare-metal runs of 12 Dec, proof record) |
| review | earlier pre-posting review unknown (RESUBMIT-ATTRIB); this lane's council: round 1 plan critique by GPT 6.3 Astra, round 2 cut-only edits and reader by GPT 6.3 Astra |
| text | Claude Fable 5.1 (clean-context writer, prose_writer.py), cut-only edits by GPT 6.3 Astra (council); fact sheet, plan, small author fixes and restorations by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 and GPT 6.3 Astra (SEC-KIND-SWEEP-20261214, as that lane is configured; kept bug:low) |
<!-- /models: QubesOS/qubes-issues#11397 -->
