# pdf-converter: `qvm-convert-pdf --password` needs `qpdf`, which no package installed

On a template without qpdf, a password-protected conversion fails when the client tries to re-encrypt the converted PDF. The failure comes after the disposable finishes converting the PDF. No package of the converter required qpdf, and the default `fedora-44-xfce` template doesn't have it. With qpdf installed, or pulled in by `Requires: qpdf`, the conversion worked and the output was encrypted with the password. This is a plain functional bug, with no security impact.

The test ran on bare-metal Qubes OS 4.3.2. The main log is [`logs/runP-pdf.log`](logs/runP-pdf.log).

Issue: [QubesOS/qubes-issues#11397](https://github.com/QubesOS/qubes-issues/issues/11397), closed as completed on 16 December 2026. Upstream fixed it with [QubesOS/qubes-app-linux-pdf-converter#68](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/68), which makes the package require qpdf on Fedora, Debian and Arch Linux. This record tested a build of main with `Requires: qpdf` added to the spec, not that pull request.

## Why it fails

In `qubespdfconverter/client.py`, `Job._reencrypt()` restores the password with `qpdf --encrypt`. At the tested commit, neither the RPM spec, `debian/control` nor the PKGBUILD listed `qpdf`.

## Result

| Template content | Locked PDF | Plain PDF |
|---|---|---|
| Shipped 2.2.1, no qpdf (as in the default template) | fail, 0/1, no output file, exit 1 | done, 1/1 |
| Shipped 2.2.1 + qpdf | done, 1/1, encrypted | done, 1/1 |
| Main 7ea66b6 + `Requires: qpdf` | done, 1/1, encrypted | done, 1/1 |

The commands were `qvm-convert-pdf --password secret locked.pdf` and `qvm-convert-pdf plain.pdf`. Without qpdf, the locked PDF failed with `[Errno 2] No such file or directory: 'qpdf'`. With qpdf, `locked.trusted.pdf` was AES-256 encrypted and opened with `secret`. In the last row qpdf was installed as a dependency of the package, and `rpm -qR` lists `qpdf`. Its output was encrypted with `secret` too.

## What was tested

- Component: `QubesOS/qubes-app-linux-pdf-converter`, upstream main `7ea66b6b668d1005ca8bac66e4110803795a97ef`. That is version 2.2.2 of 2026-12-10, still the head on 2026-12-12.
- Shipped package: `qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm`, with `rpm -K`: digests signatures OK. It was also used to return the template to the shipped version.
- Main + `Requires: qpdf`: `qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm`. It was built with the spec of the repository from main `7ea66b6` plus `build/0001-Add-qpdf-to-the-package-dependencies.patch`. That patch file is not in this folder.
- qpdf: `qpdf-12.3.2-1.fc44.x86_64.rpm` and `qpdf-libs-12.3.2-1.fc44.x86_64.rpm` from the Fedora 44 repository, copied into the template.
- Test files:
  - `samples/plain.pdf`: one page.
  - `samples/locked.pdf`: the same page, AES-256, with user and owner password `secret`.

  They were made with [`samples/mk.sh`](samples/mk.sh) in a `fedora:44` container with qpdf 12.3.2. Their sha256 values are in [`samples/mk.log`](samples/mk.log).

The SHA-256 values of the RPMs:

- `qubes-pdf-converter-2.2.1-1.fc44.noarch.rpm`: `a401bb233f8da7976b89c99c21ad19555866df1e00064ceed5e9bb01743615fd`
- `qubes-pdf-converter-2.2.2-1.j4.qpdf.fc44.noarch.rpm`: `5758d9ebbdaa4b6aed34a539332a935e59e77cf92ffa07a5e7a170b64a3f8c9b`
- `qpdf-12.3.2-1.fc44.x86_64.rpm`: `6f609aeb90901e0be60d2c37e8cfb1f860a49641c236de1744573805ac3ab39f`
- `qpdf-libs-12.3.2-1.fc44.x86_64.rpm`: `90469e0b32016bf3fce6cd62a00964a123abd053ddc6309464359bb04a010884`

## Environment

- Host: bare-metal Qubes OS 4.3.2 (R4.3), Xen 4.19.6, `qubes-core-dom0-4.3.53-1.fc41`.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0). It is not relevant to this functional test, which measures no timing or memory.
- Client: a throwaway AppVM on a throwaway clone of `fedora-44-xfce`, with no network. As cloned, the template had:
  - `qubes-pdf-converter-2.2.1-1.fc44`, with no changes in `rpm -V`,
  - no `qpdf`,
  - `qpdf-libs-12.3.2-1.fc44` and `poppler-utils-26.01.0-6.fc44`.
- Disposable: the system `default-dvm`, unchanged. Its template is `fedora-44-xfce` with `qubes-pdf-converter-2.2.1-1.fc44`.

## Not covered

- Debian templates, beyond the package metadata. There is no qpdf in the `Depends:` of 2.2.1 for Debian 12/13, or of 2.2.2 in Debian 13 `security-testing`.
- The password prompt of the file-manager action, which calls the same client code.
- Freshly updated packages. The template had no network, so its packages are as installed in `fedora-44-xfce`.

## Logs

- [`logs/runP-pdf.log`](logs/runP-pdf.log): the environment and the runs P1, P2 and P4. P1 is the shipped package, P2 the qpdf install, and P4 main + `Requires: qpdf`. Its P3 section failed with `Request refused` / exit status 126, because another job restarted qubesd (11:00:01 to 11:00:47) while the disposable was being created. The journal of dom0 shows the `qubes.PdfConvert` request allowed at 11:00:36 and qubesd stopping at 11:00:43. That section has no result.
- [`logs/runP3-pdf-shipped-plus-qpdf.log`](logs/runP3-pdf-shipped-plus-qpdf.log): the shipped 2.2.1 + qpdf run, repeated afterwards. The template was first downgraded back to the shipped, signature-checked 2.2.1, and qpdf stayed installed.
- [`logs/P1-raw-locked.txt`](logs/P1-raw-locked.txt): the unfiltered terminal output of the password command in P1, with `cat -v`.
- [`logs/P3-raw-locked.txt`](logs/P3-raw-locked.txt): the same for P3. The traces show this output with carriage-return progress updates split into lines and repeated lines dropped ([`scripts/p-obs.sh`](scripts/p-obs.sh)).
- [`traces.md`](traces.md): the trace set for the issue, with qube names shortened.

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

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
