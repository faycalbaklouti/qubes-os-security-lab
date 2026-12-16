# Responses, round 2 (patch), PR 543 (RESULT: clean)

NON-BLOCKING
- "restore DisposableVM" / "after the DisposableVM is gone". Accepted: "restore disposable", "after the disposable exits". The docstring keeps "DisposableVM", the term the file uses throughout.
- Antecedent and tense of "So a backup can give ... left it there". Accepted: "a malicious backup can give a restored qube the backup-restore-mgmt tag. finalize_tags() leaves it in place." Consequences in present tense.
- Test commit wording. Accepted: "Check that finalize_tags() removes both restore-only tags from restored1 and requests neither removal for restored2."
- backup: prefix. Kept (merged commits on this file use it, e.g. "backup: revoke backup storage access after paranoid restore").
- Live backport result. Accepted: the PR body is written only after the live run of this revision, from its actual result.
Commit trees unchanged by these message edits (482bc9ee, 36c8d59d); new commits 4976385, d995287.
