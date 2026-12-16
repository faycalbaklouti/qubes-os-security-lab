# RESUBMIT-V3-openqa-tests-qubesos: lane notes

Lane model: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic). It is the writer chosen while Fable 5.2 access is constrained.

- skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T03:39Z
- guide read: openqa-tests-qubesos 2026-12-16T03:40Z (`qubes-code-quality/references/repos/openqa-tests-qubesos.md`, read at `75ca7bd`, the current `main`)

## PR #70

- PR head seen: `077adcd14c34e875e142e5c8c766977e427af154` (`git ls-remote` refs/pull/70/head and the fork branch, 16 Dec 03:43Z); base `main` `75ca7bdbab520b1d09b50c30da3a412c19de3ac1`.
- Snapshot: `GITHUB-SNAPSHOT/QubesOS__openqa-tests-qubesos__70.json`, taken 2026-12-16T03:03:15Z: no comments, no reviews.
- Decision: keep (PR-70/DECISION.md).
- Code author checked in `/srv/lanes/EXP-U46-FABLE-PR/out.jsonl`: the four edits of `repo/api/gitlab_api.py` and the commit are `anthropic/claude-fable-5-2` messages.

### Duplication counts (C3.7)

`artifacts/download`: 2 places on base, 1 on head. `unzip`: 2 on base, 0 on head. The rename step ("get rid of 'repo' dir nesting"): 2 on base, 1 on head. `iter_content(chunk_size=8192)`: 2 on base, 1 on head. M is never greater than N.

### Mechanical checks on the branch

- `style-check --kind commit-msg`: 0 failures, 1 WARN: `'api:' is not among this repository's prefixes`. Answer: marmarek uses `api:` for this file in 10 commits on `main` (6e1b08e, b2e354d, 718080f, 4a652e3, 95d7fe9, 5efc906, 500d959, a2a47a4, 639e4c2, 3a7ab82), and in 500709b, which changed the same lines. The repository's guide lists `api:` among its prefixes. The checker's prefix list is incomplete, and the subject stays.
- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 1 WARN: 73 changed non-test code lines (C3.1). Answer: 26 of them are the two removed copies that the helper replaces, and no smaller change fixes both effects (DECISION.md, "Why the code stays").
- `python3 -m py_compile api/gitlab_api.py`: ok on base and head. `pyflakes` 4.1.0 (venv, Python 3.12.3): the same single pre-existing warning on both (`job_details` assigned but never used).

### Review findings triage (C3.8)

No review on the PR. The rounds of this lane are recorded below as they run.
