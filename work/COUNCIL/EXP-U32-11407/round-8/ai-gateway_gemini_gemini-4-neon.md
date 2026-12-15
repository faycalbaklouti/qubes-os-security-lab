BLOCKING: none

NON-BLOCKING: none

CHOICE: Option A (in-place rewrite of the issue body with the updated 70-character symptom title and `[sec:mid]`), contingent on the judge publishing the updated proof folder to replace `<PROOF_URL>` and confirming the issue still has no human comments right before applying the edit. Editing an unquoted, zero-comment issue in place keeps one current description instead of stacked corrections (`qubes-description-quality` D2.9, D3.8; `qubes-maintainer-review` section 4), putting the compromised-qube grounds first in QSB form (`SECURITY-WRITING.md` section 2, [QSB-118](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-118-2026.txt), [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt)) while keeping brief physical access out of the security grounds and beside the Anti Evil Maid correction (`SECURITY-WRITING.md` section 5, [QSB-111](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-111-2026.txt), D4.2), keeping the untested parts explicit ([QubesOS/qubes-issues#11250](https://github.com/QubesOS/qubes-issues/issues/11250), `ISSUES.md` section 8), and leaving fix design details to the linked PR ([QubesOS/qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255), D3.1).

VERDICT: ready
