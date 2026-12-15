# EXP-U28-DOC-GEMINI-REVIEW — Summary

Second-model-family adversarial review of the three `QubesOS/qubes-doc` PRs queued from `EXP-U28` / `EXP-U28-ver` as `[sec:low]`.

## Verdicts

| Item | Verdict | Duplicate check | Patch / text action | Evidence audit |
|---|---|---|---|---|
| `EXP-U28-qubes-doc-connecttcp-single-port` | `confirmed [sec:low]` | Clean (`main` `43dfee9c`, 0/52 open PRs overlap) | Ready to go after prose/clarity pass; optional precision tweak (`localhost` vs `every TCP port`) | 240/240 trace lines match `f01-connecttcp.txt` verbatim |
| `EXP-U28-qubes-doc-emergency-restore-verify-first` | `confirmed [sec:low]` | Clean (`main` `43dfee9c`; `#1780` whitespace-only) | **Fix before posting:** split Step 8 into two separate `.. code:: console` blocks so copy-paste cannot run extraction after failed verify; reject 0-file match in verify loop; carry incompressible-data caveat into `02-pr.md` | 157/157 trace lines and all 40 trial logs match verbatim |
| `EXP-U28-qubes-doc-verify-iso-validity` | `downgraded [bug:low]` | Clean (`main` `43dfee9c`; `#1761` adjacent paragraph) | Hold in tracker (non-security submissions stopped 14 Dec; no user report). If kept/used later, also update Troubleshooting FAQ lines 510–521 (currently omits forged-key cause) and cover non-`[full]`/`[ultimate]` states | 115/115 trace lines match `f06-signatures.txt` verbatim |

## Key findings of this review

1. **Why 01 and 02 hold as `[sec:low]` while 06 downgrades to `[bug:low]`:**
   - **01 (`firewall.rst`):** Following the official "Opening a single TCP port" recipe verbatim silently installs a wildcard `*` dom0 policy with zero warnings, contradicting `90-default.policy` and opening every `127.0.0.1`-reachable port of the target qube (also referenced by `gui-domain.rst` for `sys-gui-vnc`).
   - **02 (`backup-emergency-restore-v4.rst`):** Following steps 6 and 8 feeds unauthenticated AES-CTR plaintext directly into `gzip -d | tar -xv` and writes modified files to disk *before* `scrypt` checks the HMAC at EOF, and exits `0` for `qubes.xml` and any single-part or last-part modification (contradicting `qvm-backup-restore` and v2/v3 docs).
   - **06 (`verifying-signatures.rst`):** `gpg2 -v --verify` is read-only and emits `[unknown]` plus an explicit two-line `WARNING: This key is not certified with a trusted signature! There is no indication that the signature belongs to the owner.` Even in Scenario S1, a user must ignore four separate GnuPG alerts (`imported: 2`, two `[ unknown]` key blocks in `--check-signatures` and `-k`, and the `--verify` warning). That is documentation hardening (`[bug:low]`), not a demonstrated security bypass, and its patch omitted the very Troubleshooting FAQ lines (510–521) that the PR description cited.
2. **Concrete bug caught in Patch 02:** Putting both Step 8 commands inside one `.. code:: console` block lets a reader copy-pasting the block execute extraction unconditionally after a failed verification; additionally, `find ... | sort -V | while read ...` exits `0` and prints `All parts verified` when `find` matches zero files (e.g., typo in `vm123/`). Both are fixed by the replacement hunk in `VERDICT.md`.

Full per-item analysis and exact text changes: `VERDICT.md`.
