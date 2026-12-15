# EXP-U46-PR-REVIEW: second-family review of the openqa-tests-qubesos repo-artifact PR

`VERDICT: confirmed [sec:low] ready`. Reviewer: Claude Opus 5.5, the independent family. The finder and the verifier both ran on Gemini 4 Neon.

The finding holds. When a maintainer comments `openQArun`, a pull request's GitLab archive can make the openQA trigger API move files the service can write into the public asset directory, and publish symlinks to server files. It is a security bug in the project's test server, not in Qubes OS, and its priority is low. The fix f6e79b1d (Python `zipfile`, private staging directory, one rename, only in-tree links to regular files) is correct and applies to current upstream main 75ca7bdb. The verifier's run on a real openQA stack is enough for a ready PR.

| Question | Answer |
|---|---|
| Kind and priority | `sec:low`. Any PR author on a repo in `repo_allowlist` controls the archive, and the routine `openQArun` comment unpacks it on the server. No effect on Qubes users or signed packages. Production layout unverified. |
| Patch | Correct. Absolute paths, `..`, hard links, nested archives, directory links and chains are all handled, and nothing is left behind on failure. Real archives publish the same tree as main, minus the empty `repo/` folder no test uses. About 15 dead lines should go (tested trim diff). |
| Ready or draft | Ready. The changed code has no server-specific logic, and the untested parts (production host, uwsgi, live GitHub/GitLab) can't change what it does. |
| Duplicates | None, upstream or in our tracker and queue. |

Required before posting (details and exact text in VERDICT.md section 6):

- R1: new title and visible PR text (`independent-check/pr-body-visible.md`, 246 words).
- R2: two fold summaries.
- R3: scrub our internal names (`EXP-U46`, `u46-patch-bypass`, "ARM") from the proof folder and drop the section about our withdrawn patch.
- R4: apply `independent-check/suggested-trim-on-top-of-f6e79b1d.diff`, rerun the openQA proof and sign that tree.
- R5: record in the queue item who wrote the patch.

## Outputs

- `VERDICT.md`: the verdict, reasons, line-by-line review and required changes.
- `independent-check/`: my harness (`review_unpack_test.py`) and its logs (`review-run.jsonl`, `review-run-trimmed.jsonl`, `review-run.env`), the trimmed file and trim diff, the replacement PR text (`pr-body-visible.md`), and the main/patched/trimmed sources compared.
- `proof-for-publish/QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack-function-check/`: the same check without lab names, which the judge may add to the main proof folder (optional).
- `earlier-attempt-gemini/`: the previous attempt's VERDICT.md and SUMMARY.md, kept as reading notes. That run fell back to Gemini and is not the independent review.

## Environment

aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`), Python 3.12.3, UnZip 6.00 (Debian); KSM is irrelevant (no timing or memory claim). There were no Qubes hosts, labs or containers to clean up: only local scratch and two public GitLab artifacts were downloaded. I posted, pushed and mailed nothing.

## Not done

- No new run on a real openQA instance. The verifier's container run is the end-to-end proof, and R4 needs it repeated on the trimmed commit.
- I couldn't list the files of the open PRs (GitHub core API quota used up), so I judged them by their titles.
