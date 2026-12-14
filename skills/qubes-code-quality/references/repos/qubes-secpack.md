# qubes-secpack

| | |
|---|---|
| Family | `docs` ([family guide](../families/docs.md)) |
| Languages | plain text (QSBs, canaries), OpenPGP signatures, shell and Python helpers (`utils/`) |
| Test | none in CI; `gpg --verify` on each signed file, `git tag -v` on tags |
| Lint | none |
| Reuse | `QSBs/qsb-template.txt` and the wording of earlier QSBs (see [security-writing.md](../../../qubes-description-quality/references/security-writing.md)) |
| Fixtures | none |

Read at `main` 808dbca (14 Dec 2026). PR numbers: 89 merged PRs by maintainers and regular contributors; commit numbers: 131 commits from those PRs.

## 1. What it is

The Qubes security pack: the project's PGP keys (`keys/`), Qubes Security Bulletins (`QSBs/`), canaries (`canaries/`), fund information (`fund/`) and ISO digests (`digests/`). Files are authenticated by detached signatures from each signer and by signed tags ([security pack](https://doc.qubes-os.org/en/latest/project-security/security-pack.html)).

## 2. Code style

- A QSB follows the template's sections in order: User action, Summary, Impact, Affected systems, Patching, Credits, References, with Technical details, Discussion or Background when needed.
- Each signer adds a detached signature file; a revised text needs new signatures.

## 3. Tests and CI

No CI. Before a commit that changes a signed file, check that every signature still verifies or is replaced.

## 4. Packaging

None.

## 5. Commits

- Subject: median 25 characters, p90 47; the QSB and canary workflow uses `QSB-129: draft`, `QSB-129: revise`, `QSB-129: sign`, `Canary-049: sign`.
- Body in 21%.

## 6. PR descriptions

89 merged PRs: 69% empty; non-empty bodies have a median of 6 visible words (p75 16, p90 39).

## 7. What reviewers ask for

- Exact scope words: "'affect Xen' is not exactly the same as 'relevant in our use case'" ([#87](https://github.com/QubesOS/qubes-secpack/pull/87)).
- Instructions that match how Qubes works: "No special user action is required" was dropped because "we don't have automatic updates" ([#66](https://github.com/QubesOS/qubes-secpack/pull/66)).

## 8. Avoid

- Opening a QSB PR ourselves: the security team writes and signs QSBs. A demonstrated vulnerability goes to the security team as https://doc.qubes-os.org/en/latest/project-security/security.html describes.
- Touching signed files without new signatures.

## 9. Sources

- Code: QubesOS/qubes-secpack `main` 808dbca8874328a88cbe61f5cbcb602f62267cf4 (`README.md`, `QSBs/qsb-template.txt`, recent QSB commits).
- Threads quoted: https://github.com/QubesOS/qubes-secpack/pull/66, https://github.com/QubesOS/qubes-secpack/pull/87
