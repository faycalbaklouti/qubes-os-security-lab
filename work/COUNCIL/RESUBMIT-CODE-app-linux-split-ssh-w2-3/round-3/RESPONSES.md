# Round 3 (patch): responses

Author of these responses and of the changes after round 3: Claude Opus 5.5 (session 5 of the lane). Round-3 artifact: commit `f9f8bc95`, tree `419b1be7`. After this round: commit `527089fb`, tree `d63c4ac4` (commit message revised; one line of test_090 changed in place).

`git diff --shortstat main`: before this round `3 files changed, 51 insertions(+), 2 deletions(-)`; after `3 files changed, 51 insertions(+), 2 deletions(-)`. No growth. `style-check --kind shape`: 0 failures, 0 warnings (4 changed non-test lines, 36 test code lines); `--kind commit-msg`: 0 failures, 0 warnings.

Gemini 4 Carbon timed out after 900 s and counts as not done. The round has two valid critiques from two families other than the author's.

## openai/gpt-6.3-astra

| # | Point | Outcome |
|---|---|---|
| N1 | Keep both hunks | Agreed, kept. |
| N2 | Keep `-L` before `-e` | Agreed, kept. |
| N3 | Keep the `cat` assignment, `set -eu`, the restart consequence in the message | Agreed, kept. |
| N4 | Leave labelling, unit, packaging, name checks and `ssh-add` handling alone | Agreed; the reply asks DemiMarie about the labelling. |
| N5 | Keep test_080 as it is | Agreed, kept. |
| N6 | Keep both cases of test_090 and its separate setup assertion | Agreed, kept. |
| N7 | Dropping `-L` from `start-agent` alone leaves both tests green; the package runs must actually show the linked file and the recovery | Agreed, as in round 2. Shown on the built packages: the plain `-e` experiment build on Fedora signs with the key whose option file is a link (2 AVC denials, `tclass=lnk_file`), and the scenario's E2 and E3 steps run on the fix build of both templates. Recorded in DECISION.md and FACTS.md. |
| N8 | Keep the subject, one commit, the bare issue line | Agreed, kept. |
| N9 | First sentence: lead with the effect, scope it to SELinux enforcing | (a) Accepted: "The agent service ignores per-key options such as -c in Fedora vaults with SELinux enforcing." |
| N10 | `"[ -r ]"` lacks an operand; don't suggest every subcommand scans the directory | (a) Accepted: "It loads a key without its .ssh-add-option file when the shell's -r test on that file fails. The split-ssh command does the same when it scans the key directory." |
| N11 | Name the labelled executable and the file type | (a) Accepted: "The start-agent script has the lib_t label, so the service runs as init_t, which can't read ssh_home_t files." |
| N12 | Delete "Only test that the file exists, and let cat read it." (the subject says it) | (a) Accepted, deleted. |
| N13 | Restrict the transition to the service | (a) Accepted: "When start-agent runs cat, cat runs as unconfined_service_t and can read the file." |
| N14 | Split the error sentence and keep absent apart from unreadable | (a) Accepted in substance: "If the file is there but can't be read, cat prints the error and set -e stops the script before it loads the key." The condition names the existing file; the `-L`/`-e` sentence before it covers the absent one. |
| N15 | `RestartSec=5` is a delay after a failure, not an interval | (a) Accepted: "For the agent service, systemd starts it again 5 seconds after each failure, so its keys stay unavailable until the file is fixed." |
| N16 | Built and reverted results, linked-option experiment, regression and recovery must be recorded before publishing; Debian lifetime result open until the longer check | Accepted. Plain `-e` arm done on both templates (test_090 fails on the dangling link on both). The fix arm and the reverted arm are running; the stock scenarios run again with the 130 s check; the final tree's two new tests run again on the fix and the shipped package (only test_090's last assertion message changed since the tested commit). Results go into SUMMARY.md and the proof README. |

## ai-gateway/gemini/gemini-4-neon

| # | Point | Outcome |
|---|---|---|
| N1 | First sentence fronts the configuration (S1, T1) | (a) Accepted, as GPT N9. |
| N2 | Four identifiers in "Systemd runs start-agent as init_t, because /usr/lib/split-ssh is labelled lib_t." and a sentence starting "And" (W11) | (a) Accepted, as GPT N11: one sentence with the script, its label and the domain, no path. |
| N3 | test_090's last `ssh-add -l` drops stderr, so an unreachable agent fails without its reason (guide, section 2: decoded stderr in the message) | (a) Fixed in the test: `_, out, err = self.ssh_add(...)` and `self.assertIn("The agent has no identities", out, err)`. Same two lines, no new line. The tested commit had the old form; the final tree's test_080 and test_090 run again on the fix and the shipped package. |
| N4 | The three arms must finish before the shape review and the push | Accepted for the push and the queue item. The shape round runs on tree `d63c4ac4` now; if a lab result changes the code, it runs again on the new tree. |
