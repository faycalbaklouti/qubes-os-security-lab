# Round 2 (patch): responses

Author of these responses and of the changes after round 2: Claude Opus 5.5. The round-2 artifact was commit `6057992` (code and tests by Claude Fable 5.2, commit message by Claude Opus 5.5). After this round: commit `fd31f51`, tree `419b1be7`.

`git diff --shortstat main`: before this round `3 files changed, 51 insertions(+), 2 deletions(-)`; after `3 files changed, 51 insertions(+), 2 deletions(-)` (test_090 changed in place, 4 lines in and 4 out). No growth.

## openai/gpt-6.3-astra

| # | Point | Outcome |
|---|---|---|
| B1 | test_090 can pass without running the second `reload` (a failed `ln -sf` gives non-zero and the path on stderr), and the last check accepts an unreachable agent | (a) Fixed in the test: the create step runs on its own with `wait=True` and is asserted, as test_060 does; `split-ssh reload` runs alone; the last check requires "The agent has no identities" on stdout, which only a reachable, empty agent prints. |
| N1 | Keep both hunks | Agreed, kept. |
| N2 | Keep `-L` before `-e`, the quoted paths, the assignment, `set -eu` | Agreed, kept. |
| N3 | The service stops on a read error; say that the unit retries every 5 s and show recovery | Accepted: the commit body's last sentence says it, and the proof run restarts the service with a dangling link, shows it failing, then fixes the file and shows the keys back (scenario steps E2, E3). |
| N4 | Leave labels, unit, packaging, name checks and `ssh-add` error handling alone | Agreed; the reply asks about the labelling. |
| N5 | Keep test_080 as it is | Agreed. |
| N6 | Keep both cases of test_090; DECISION.md wrongly says no service error case fails on the base | Accepted: DECISION.md now says a dangling link is such a case on `main` (the key is loaded without its options), checked by hand in the scenario run (E2), not by a third test. |
| N7 | Package results outstanding; predictions not as observations | Accepted: the proof run on the built packages follows; results go into SUMMARY.md and the proof README, and DECISION.md marks expectations as such. |
| N8 | Commit opening: lead with the consequence, present tense, no incomplete list of callers | Accepted, in Opus's wording: "In a Fedora-based vault the agent service loads every key without the options in its .ssh-add-option file, such as -c." Then "The service and the split-ssh commands read that file only if "[ -r ]" succeeds", which covers `add`, `reload` and `enroll`. |
| N9 | Scope "Under SELinux" to the policy examined | Accepted: the body names the mechanism instead ("Systemd runs start-agent as init_t, because /usr/lib/split-ssh is labelled lib_t, and init_t isn't allowed to read files in ~/.ssh"), in a sentence that follows "In a Fedora-based vault". |
| N10 | "the commands that start-agent runs aren't confined like the script itself" overstates | Accepted in part: the colon sentence is split, and the claim is kept for the commands the script starts from `bin_t` ("The commands start-agent runs, cat included, aren't confined like the script"), which is what `sepol-f44.txt` shows (`type_transition init_t bin_t:process unconfined_service_t`). |
| N11 | Error behaviour sentence | Accepted: "If the file exists but can't be read, cat prints why and set -e stops the script before it loads the key." |
| N12 | Keep the subject, one commit, the `Fixes` line | Subject and one commit kept. The issue line becomes a bare `QubesOS/qubes-issues#11396` (Opus N8 here, Gemini round 1 N2): DemiMarie called the issue "both an SELinux labeling bug and an error-handling bug", and this commit leaves the labelling; the reply asks her about it. |

## anthropic/claude-opus-5-5

| # | Point | Outcome |
|---|---|---|
| N1 | Open the body with the user-visible effect | Accepted (see GPT N8). |
| N2 | `enroll` missing from the callers | Accepted: "the split-ssh commands". |
| N3 | Present tense for `main`'s behaviour | Accepted. |
| N4 | "may not read" is ambiguous and hides the labelling cause | Accepted: "because /usr/lib/split-ssh is labelled lib_t, and init_t isn't allowed to read files in ~/.ssh". |
| N5 | "-c, -h or -t set for it" | Accepted: "the options in its .ssh-add-option file, such as -c". |
| N6 | Split the colon sentence | Accepted. |
| N7 | Say what the hard failure means for the service | Accepted: "For the agent service this means it fails and restarts every 5 seconds until the file is fixed." |
| N8 | Bare issue line instead of `Fixes` | Accepted. |
| N9 | test_090's setup step and the second iteration | Accepted (see GPT B1). |
| N10 | test_080 passes a shell redirection through `ssh_add()` | Rejected: `ssh_add()` builds a shell command line (`"SSH_AUTH_SOCK={} ssh-add {}"`), so its argument is shell text by design. Polling with `-L > /tmp/agent.pub` reuses the helper and writes the key that `-T` then signs with; the alternative copies test_030's command line into a second test (C3.7). |
| N11 | Round 1's "if the experiment shows no difference, -L goes" is wrong | Accepted: `-L` stays whatever the experiment shows, because test_090's dangling-link case needs it on every template, as the vault user, without SELinux. The `exp-eonly` arm is evidence only for a linked option file in the Fedora service. |

## ai-gateway/gemini/gemini-4-neon

Answered in session 5 (2026-12-15, Claude Opus 5.5); the earlier session ended before this section was written. No point needed a code change beyond what fd31f51 already has; the commit message is reworded in answer to N4 (tree unchanged).

| # | Point | Outcome |
|---|---|---|
| N1 | test_090 chains the setup and `reload` with `&&` and discards the exit status of `ssh-add -l` | (a) Fixed in fd31f51, as GPT B1: the create step runs alone with `wait=True` and is asserted, `split-ssh reload` runs alone, and the last check requires "The agent has no identities" on stdout, which only a reachable, empty agent prints. |
| N2 | test_080 uses a regular option file only, so dropping `-L` from `start-agent` alone leaves both tests green; the poll's failure message has no reason when the agent is empty | Rejected for the test, with the gap recorded. A link instead of the regular file would leave the reported case (a regular file in a Fedora vault) untested, and a second pass is a second scenario in a test named for one behaviour (C4.3); GPT's round-2 N6 asked to keep the service's linked-file check in the package run. The same expression sits in both loops, and test_090 turns red when `-L` goes from the CLI loop. The service with a linked option file is shown on the built packages instead: scenario key `linked-options` on the fix and on the plain-`-e` experiment build (Fedora, enforcing). DECISION.md and FACTS.md name the gap. The empty-agent message: `ssh-add -L` prints "The agent has no identities." on stdout, which goes to the file; a dead socket prints its error on stderr, so the message carries the reason when there is one. No change. |
| N3 | Paragraph 1 of the old message: `enroll` missing, `add` scans only without arguments, W11, S2, W12 | Accepted in fd31f51 (GPT N8, Opus N1 and N2): "The service and the split-ssh commands read that file only if "[ -r ]" succeeds". The sentence gives the condition for reading the file; it doesn't say every subcommand reads it, so `add <args>` needs no mention. |
| N4 | "cat's error" (W12), and paragraph 2 doesn't say why `cat` may read what the script can't | W12 fixed in fd31f51 ("cat prints why"). The reason is added now: "SELinux allows init_t to check that the file is there. The cat command runs as unconfined_service_t, which is allowed to read it." Both facts are in `sepol-f44.txt` (`allow init_t file_type:file { getattr ... }`, `type_transition init_t bin_t:process unconfined_service_t`, the `read` rule for `unconfined_service_t`). This replaces fd31f51's broader "The commands start-agent runs, cat included, aren't confined like the script". |
| N5 | `Fixes` closes the issue though the labelling part stays open | Accepted in fd31f51: a bare `QubesOS/qubes-issues#11396` line, and the reply asks DemiMarie about the labelling. |
