# Responses to council round 1 (plan), QubesOS/qubes-doc#1788

Author: Claude Fable 5.2, 14 Dec 2026. Result of the round: blocking (7 blocking points from 3 critics). All three critics chose option C of the plan (one loop, each part decrypted to a file, then passed on) over A and B. Testing GPT's second blocking point showed that C, as the plan had it, must not ship; the chosen form is C with a `mktemp` file, option E of the revised plan. Every point is answered below. The revised plan is `PR-1788/PLAN.md` in the lane dir, the commit is `3a711adc` (tree `3f3e1257`).

`git diff --shortstat` against main `43dfee9c`: before this revision (PR head `5a2771e9`) 16 insertions, 1 deletion; plan of round 1 4 insertions, 2 deletions; after round 1 6 insertions, 2 deletions. Reason for the two lines more than the plan: each step creates its file with `mktemp` and removes it with `rm`, instead of writing to a name inside the directory that comes from the backup (see GPT, second point).

## What was tested after the round (files in `PR-1788/design-tests/`, copies in `PR-1788/context/`)

Real backup made by `qvm-backup` on Qubes OS 4.3.2, Debian 13 container (scrypt 1.3.3-1, GNU tar 1.35, gzip 1.13).

| Question | Result | File |
|---|---|---|
| Does the plan's loop follow a symlink that a modified backup puts where the decrypted part goes? | Yes. One symlink member added to the outer tar (`vm20/private.img.000 -> ../victim.txt`, or an absolute target): step 7 extracts it, `scrypt` writes the 100 MiB part through it, `victim.txt` is overwritten, and the restore still ends with status 0 and the right image. | `symlink-tests.out` |
| Is a fixed name in the current directory safe? | No. With a member `vm20 -> .` in front, step 7 extracts the following members into the current directory, a planted `private.img.part` link included, and the file behind it was overwritten the same way. | `symlink-tests.out` |
| The chosen form (`mktemp`), same three archives | The other file stays unchanged, the image is right, nothing is left in `/tmp`. | `final-form-tests.out` |
| Does the loop stop when `tar` is gone? | The page's loop: `scrypt` ran once for two parts. The plan's `cat $f_dec; rm $f_dec`: twice (it goes on decrypting). The chosen `&& cat "$tmp" \|\| break`: once. | `design-tests.out` part 2, `consumer-test.out` |
| Can the pipeline exit 0 although a part failed? | Yes, when the failed last part holds no file data: only tar's two end blocks, or only gzip's 8-byte trailer (synthetic archives). The image is then complete and identical; `scrypt` still prints its error. | `design-tests.out` part 3 |
| What does a second `scrypt` run per part cost? | 5.1 s per run whatever the part's size (N = 262144, r = 8, p = 6: key derivation), against 0.4 s more for writing the part to a file and reading it back. | `timing.out` |
| scrypt 1.2.1, the oldest version with `-P` | Built from the upstream source (the RPM link on the page's line 39 answers 404). A modified part: exit 1; a wrong passphrase: <redacted> 1; the changed commands restore the untouched backup to the same image and stop at a modified last part. | `scrypt121/out.txt` |

## GPT 6.3 Astra

| Point | Outcome |
|---|---|
| B1. C leaves unverified plaintext behind, and step 6 leaves its file even on success; clean up both steps on success and failure | Accepted, fixed in the owner without a failure branch. Each step now ends with `rm "$tmp"`, a command of its own that the reader runs after success and after failure alike. Checked in every run: no file left in `/tmp`. |
| B2. Neither `rm $f_dec` nor `rm -f $f_dec` owns the file it removes; step 7 fills `vm123/` from the backup; use a private temporary file outside the extracted directory; quote; stop on read errors | Accepted, after reproducing it (first two rows of the table). The file comes from `mktemp`; `"$tmp"` is quoted, so if `mktemp` fails `scrypt` gets an empty name and fails instead of writing into the pipe; `cat "$tmp" \|\| break` stops the loop on a read error or a dead consumer. Not taken: quotes around the page's existing `$f_enc`. That line's style is the page's, and an odd name can't pass on data: `scrypt` either gets exactly one input file whose name is part of its passphrase, or fails. |
| B3. No instruction about a partial image; replace the failure sentence by "If any command reports an error, stop. Do not mount ``private.img``; it may be incomplete." | Rejected for the page, accepted for the claims. The page's sentence stays: after this change every byte of a partial image is genuine, the page's line 202 already says what a failure means, and step 9 already warns about mounting. The other two critics chose no new prose (Gemini NB4, Opus on question 3); unman on qubes-doc#1676: "Generally we prefer not to duplicate material available elsewhere." Accepted: "exit status 2" is not a guarantee. The commit message says "can still exit with status 0" only about the old pipe and claims no status for the new commands; FACTS.md records the exit-0 case of the table. |
| NB. "when the modified part is the last or only one, the command exits 0" overgeneralizes; lead with the effect | Accepted: "When the modified part is the last one, the pipeline can still exit with status 0." |
| NB. "whatever the reader does", "one part (100 MiB)", "`qvm-backup-restore` is option C" | Accepted: the commit says "pass the file on only if scrypt succeeded, as qvm-backup-restore does" and "one decrypted part on disk at a time"; the plan cites the tool for the order of verify and use, and says where the page differs (no private directory, hence `mktemp`). |
| NB. "the commands work in bash and dash" is too broad (`set +H` fails in dash); record the uncompressed variant separately | Accepted. The claim is limited to the changed commands of step 8, which the run types into dash and into bash. Confirmed: `set +H` in dash gives "Illegal option -H", exit 2; that is step 3 of the page and not part of this change. The uncompressed and the bzip2 variants are their own substitutions, printed at the top of the log. |
| NB. The model compared the page's loop with C, not A's precheck; keep the real-backup tests; check cleanup, missing parts, failed verification, retry; inspect both rendered examples | Accepted: real backups, page as written, changed, reverted (`git revert`, same tree as main); files left in `/tmp` after every run; a mistyped directory; a wrong passphrase; the untouched backup right after the modified one in dash and bash; both code blocks read back from the built HTML. |
| NB. The commit describes A's counter and message | Accepted: the commit message is written again. |

## Gemini 4 Neon

| Point | Outcome |
|---|---|
| B1. No plan for title, commit subject, commit body and description; "verify every part before extracting it" is too broad for per-part verification | Accepted. Subject: "Emergency restore v4: extract only verified parts" (49 characters). The body is new (`PR-1788/commit-msg.txt`). The PR title follows the subject; the PR text is written again from the final diff by the prose step, from FACTS.md (four security grounds, the shortened-image trade-off, the `r4.3` clause, new folds, the `Models used:` line). |
| B2. Say that one commit on main replaces `5a2771e9` | Accepted: "Revision mechanics" in PLAN.md and push.md. |
| B3. "No decrypted part is left after a successful run" is wrong for step 6; the plan claims parity with `qvm-backup-restore` and leaves the failed part | Accepted, resolved without either of the two proposed forms: with `mktemp` and `rm "$tmp"` no file is left after step 6 or step 8, on success or failure, and there is no brace group to type. |
| NB. Test matrix | Accepted: bash and dash; mistyped directory; wrong passphrase; a backup made with `--compress-filter bzip2` restored with the page's note applied to both commands; `--no-compress`; step 6 with 16 flipped bits; restored files compared with the checksums taken inside the qube before the backup. |
| NB. sphinx-lint | Accepted and done: sphinx-lint 1.1.0, "No problems found" on main and on the commit. |
| NB. Sibling pages | Accepted: `scrypt dec` occurs only on this page (steps 3, 6, 8); the v2 and v3 pages verify with `openssl dgst` before they decrypt. |
| NB. No sentence added; step 6's failure bullet unchanged | Accepted. |
| NB. Companion issue and `r4.3` | Checked: no qubes-issues ticket on this (the only close title, #4727 from 2019, is about a decryption error); `r4.3` has the same file (blob `f8f1763e`) and the patch applies. |
| NB. Plan wording not to carry over | Accepted. |

## Claude Opus 5.5

| Point | Outcome |
|---|---|
| B1. The plan leaves out the commit message and the PR body, which describe A; no `Models used:` line | Accepted, see Gemini B1. The "55 of 56" figure is measured again with the new commands; FACTS.md links each number to its log file. |
| NB. C doesn't always exit 2 when a part fails | Accepted and reproduced (table). The texts state what always holds: data from a part that failed verification doesn't reach `gzip` or `tar`. |
| NB. Two commit message lines | Accepted: "scrypt checks a part only after writing out all of its data"; "When the modified part is the last one, the pipeline can still exit with status 0." |
| NB. Three lines of the live PR body | Passed on: FACTS.md, "Notes for the text". |
| NB. Name `ef940956` | Accepted: "ef940956 introduced the pipe in step 8 to save disk space and typing." |
| NB. Use this repository's evidence; `feed_tar2()` | Accepted: PLAN.md cites unman on #1676 and `restore.py` lines 603-613 (`cat filename` into tar) and 804-806 (`os.remove(filename)`), checked at `9bd168a0`. |
| NB. Must-keep list: step 8 only; wrong passphrase; bash and dash; scrypt 1.2.1 from the RPM on line 39 | Accepted, with one change: that RPM link answers 404, so 1.2.1 was built from the upstream tarball (sha256 `4621f5e7...`, in the log). |
| Choice: plain `\|\| break`, leave the failed part's file | Not followed, for the reason in the table: a predictable name is written through a planted link. `mktemp` needs no `{ rm -f ...; break; }`, which was the objection. |

## Choice

E of the revised plan: C with a private temporary file. Recorded at the end of PLAN.md.

## Out of scope, recorded as its own item

Steps 1 and 7 extract the backup's outer tar, which nothing authenticates, with plain `tar`, and step 3 writes `backup-header.verified` under a name that such a backup can plant as a link. Both are the page as it is today and independent of this change. Recorded with the test output in the lane's `TRACKER-NOTES.md` as an unconfirmed lead for the orchestrator; nothing about it is folded into this PR.
