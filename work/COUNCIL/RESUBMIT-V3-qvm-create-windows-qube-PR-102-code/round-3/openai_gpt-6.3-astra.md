BLOCKING: none

NON-BLOCKING:
- The smallest fix is to verify `HEAD` instead of the root commit. The diff does only that. | Keep the single hunk at `install.sh:119`.
- The top-level installer owns the signature check at `install.sh:119`. The existing `error()` function and `ERR` trap at lines 6–12 handle failure. | Keep the existing error path. There is no duplicate check.
- I searched the supplied installer and reconstructed base for `verify-commit`, `verify-tag`, `rev-list`, `max-parents` and `maintainers.asc`. Both versions have one verification site. The repository guide lists no test fixtures. | Keep the existing key import and Git verifier.
- All six logs match the corresponding installer hashes. The stock and reverted versions copied the modified file. The revision rejected it and installed the genuine file on both templates. | Delete no hunks, branches or tests. The runs check installation outcomes, not just a guard.
- No operators, defaults or existing tests change. An unverifiable tip now stops installation before the copy at `install.sh:131`. The clone still supplies the keys, and verification covers the commit rather than the subsequently copied bytes. | Keep the claim limited to signature verification of `HEAD`. No further code change is needed for tree `f339f4f9c6df4af35fefbef0603ef7ad4ade1b9d`.

CHOICE: n/a

VERDICT: ship
