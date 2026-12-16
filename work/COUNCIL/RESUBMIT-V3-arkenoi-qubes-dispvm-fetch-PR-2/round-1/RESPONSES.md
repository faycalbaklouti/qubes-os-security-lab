# Round 1 (plan) responses: author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (one valid critique, 5 blocking, 9 non-blocking points).

## Blocking

B1 "Anything else rejects the whole transfer before anything is written": accepted, fixed in the plan and the text. `receive()` streams: entries accepted before the offending one are already in the hidden staging directory, and `main()` deletes staging on rejection (`finally: shutil.rmtree(staging)`), so nothing reaches the output directory. The plan, the README bullet and the PR text now say "rejects the whole transfer" (the README's wording for device files) and the text says nothing is kept, never "before anything is written". The README's own intro to that list ("before writing anything:") is the maintainer's existing text, which is just as true or untrue for his existing bullets. Changing it is beyond this bug, so it is out of scope here and not touched.

B2 Both tests use `--sha256`: accepted. Tests are now three cases, each starting with the archive root entry as the real `tar -C out -cf - .` stream does: `download` (`--sha256` of the requested file alone, accepted), `download-extra` (`--sha256`, the requested file and then an extra file, rejected) and `download-renamed` (plain `--file`, one regular file under another name, rejected). A check only when a hash is given fails `download-renamed`. So does a count-only check. A check that rejects every download fails `download`. The README case count becomes 28.

B3 The harness hides the verification line and accepts any nonzero exit: accepted for the proof, rejected for the harness. For the before/after record the e2e run captures the tool's unfiltered output and the output directory listing for each arm, and the suite is judged by its printed totals line (`passed=28 failed=0`), since `hostile.sh` doesn't exit nonzero on failures. The harness itself stays as the maintainer wrote it. Its `check()` (hostile.sh lines 8-21) judges all 25 cases by the exit status and the same invariants, and 878da1a added cases in exactly that form. A crash in the new check would also fail `download`, which expects success. The tool renames staging into place only after every check passed and then exits 0 (`main()`, the block after the SHA-256 check), and `check()` already fails on a leftover staging directory. Per-case message matching would be new machinery for 3 of 28 cases (C3.2, C4.3).

B4 The lead conflates `--file` and `--sha256`: accepted. Grounds now read: during a `--file` download (which `--sha256` implies), a compromised disposable can add files to the new output directory in dom0. With `--sha256`, dom0 hashes only the requested file and still prints "SHA-256 verified in dom0".

B5 "Shown on Qubes OS 4.3.2" in the visible text; one fold for all runs: accepted in part. Testing goes in the bold `Testing and verification` fold (where it ran, the three arms, normal use, the suite, untested scope, proof link), with separate plain folds for runs a reviewer would open, each with its command and decisive lines. Only results recorded against the final tree are claimed. Rejected: dropping "shown on Qubes OS 4.3.2" from the grounds. qubes-description-quality D4.1 requires a `sec` item to state "what was shown, on what", and D2.1 step 2 allows "one short factual clause of what was shown". The clause stays as a clause, with no test narration.

## Non-blocking

N1 Ownership and order: accepted. The check sits in `receive()` after the archive-root `continue` and the entry limit, before `.git` and link handling. The empty-transfer and `O_EXCL` checks stay.
N2 Archive root: accepted (B2). The check runs after the root is skipped, and the fixtures carry the root entry.
N3 README link and `.git` statements: accepted in part. The new bullet says "any other entry rejects the whole transfer", which covers links and `.git`. The other bullets stay as they are, so the README change is one line.
N4 Fixture: accepted. Only the download cases skip the shared `ok/readme.txt` entry. The e2e run records a clean `--sha256` download, an explicit `--git` clone and an auto-detected clone separately.
N5 Wording: accepted, for the stated reason: it names the entry in the existing diagnostic style.
N6 Commits: accepted. Fix plus the README rule, then the tests plus README "Tests". Each commit is tested on its own, with no trailers, and the fix body ends with `Fixes #1`.
N7 Title: accepted. "Accept only the requested file in --file mode [sec:low]".
N8 Scope sentence: accepted. One sentence: git clones and auto-detected downloads are unchanged. No HTML side effect, no version bump.
N9 Disclosure: accepted.

CHOICE: A with the three test cases above.
