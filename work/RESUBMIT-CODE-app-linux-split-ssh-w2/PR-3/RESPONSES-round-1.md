# Round 1 (plan): responses

Author of these responses: Claude Opus 5.5 (the lane's writer since the writer gate moved it from Claude Fable 5.2 at 2026-12-15T10:12:52Z). The plan and the commit `28bf64a` were written by Claude Fable 5.2. Choice recorded at the end of `PR-3/PLAN.md`: B' (`[ -L FILE ] || [ -e FILE ]` in both loops).

Outcomes: (a) fixed in the code that owns the state, (b) fixed with a new branch only when reproduced on the built package, (c) out of scope as its own tracker item, (d) rejected with reason.

## openai/gpt-6.3-astra

| # | Point | Outcome |
|---|---|---|
| B1 | `-e` treats a linked option file as missing when the shell can't follow the link (`init_t` lacks `read` on `ssh_home_t:lnk_file`) | (b) `[ -L FILE ] || [ -e FILE ]` in both loops, no other change. Reproduction on the built package is part of the proof run: an experiment build with plain `-e` (`exp-eonly`, never submitted) on enforcing Fedora with a linked option file, and test_090's dangling-link case on both templates. If the experiment shows no difference, `-L` goes. |
| B2 | The service test doesn't show why signing failed | (a) test_080 waits until the client's forwarder lists the key (`ssh-add -L` exit 0, which also writes the public key it signs with), then requires `ssh-add -T` to fail with "agent refused operation" on stderr; a dead socket or a missing key gives a different error. The same key signing without an option file over the same path is `test_030_forwarded_sign` in the same fixture, so no copy of it is added. |
| N1 | Keep both readers in scope | Accepted (B'). |
| N2 | Error, but say the availability trade-off; check the other keys and recovery | Accepted. PLAN.md decision 2 states it. The proof run restarts the service with a dangling link, shows it failing and restarting, then fixes the file and shows the keys back with their options. |
| N3 | D duplicates diagnostics | Accepted, D dropped. |
| N4 | Keep labelling separate, ask a direct question | Accepted; the reply asks which of the two she prefers. Nothing claims the labelling is fixed. |
| N5 | "root reads every regular file" overstates | Accepted. PLAN.md now says only what the checks show: mode 000 doesn't stop the root service from reading a regular file. |
| N6 | Service error coverage | Accepted as a manual check in the proof run (dangling link in the service, before and after). No third integration test: test_090 covers the shared two lines, and C4.3 asks for one test per behaviour named in the commit message. |
| N7 | Baseline and lint comparison | Accepted. Each arm prints the installed script's test line; the full suite runs on 1.1.0 and on the build, the two new tests again on 1.1.0; `shellcheck -x src/* qubes-rpc/qubes.SshAgent` on both trees; Fedora and Debian logged apart. |
| N8 | Predictions written as observations | Accepted; PLAN.md says "I expect". Results go into SUMMARY.md and the proof. |
| N9 | Opening sentence starts with the configuration | Accepted for PLAN.md; the PR text is written later from FACTS.md, consequence first. |
| N10 | "With B the service is already correct, because `init_t` may stat every file type" | Accepted; reworded to what the policy allows (stat of regular files and links), with links needing `-L`. |
| N11 | "C is put to DemiMarie as a question" hides the decision | Accepted; the reply has the direct question. |
| N12 | Negative subject | Accepted: `Read .ssh-add-option whenever the file exists` (Opus's suggestion; it names the symptom fix and the error together). `Fixes QubesOS/qubes-issues#11396` kept. |

## ai-gateway/gemini/gemini-4-neon

| # | Point | Outcome |
|---|---|---|
| B1 | `-e` alone skips linked option files under SELinux and dangling links everywhere; a dangling link also loads the key on `main` in the service | (b) as GPT B1. The note on linked private keys (`[ -f "$key" ]` false for `init_t`, so such a key isn't loaded at all) is in PLAN.md's facts; it fails closed and belongs to the labelling bug, so it goes into the labelling question and a tracker note (c), not into this PR. |
| B2 | Tests could pass vacuously; Debian, links, must-keep-working list, lint missing | (a) test_080 as GPT B2; test_090 asserts the exit status, the option file's path on stderr and that the key isn't loaded, for mode 000 and for a dangling link. Debian 13 runs every arm. The must-keep-working list and the lint commands are in PLAN.md. A valid linked option file in the Fedora service is shown in the scenario run, not in a new test (test-ratio, C4.3). |
| N1 | Negative subject | Accepted, as GPT N12. |
| N2 | Cite the issue comment; `Fixes` or a bare reference; single commit; `[sec:mid]` | Cited in PLAN.md. `Fixes` stays: the issue reports keys loaded without their restrictions, which this fixes. If DemiMarie wants the issue open for the labelling, the judge switches to a bare `QubesOS/qubes-issues#11396`. One commit, amended; the title takes `[sec:mid]` from SEC-KIND-XFAM. |
| N3 | Hard failure: say that `main` already fails on `cat` errors and that the unit retries forever | Accepted into PLAN.md decision 2; the unit stays untouched (C1.6). Rejected in part: `ssh-agent` isn't orphaned, because `runuser` keeps it in the service's cgroup and systemd stops it with the script; the proof run shows the service state. |
| N4 | Labelling options: `qubes-core-agent-selinux` isn't a dependency; `/usr/libexec`; `enroll` uses `load_from_dir()` | Accepted: `enroll` is in the facts; the dependency gap is in option C; the reply asks between a file context in qubes-core-agent-linux and moving the helpers to a `bin_t` directory. |
| N5 | Test size budget and the opening sentence | Accepted: 49 added test lines, under 60. The opening sentence was rewritten. |

## anthropic/claude-opus-5-5

| # | Point | Outcome |
|---|---|---|
| N1 | Subject | Accepted: `Read .ssh-add-option whenever the file exists`. The body gives both causes. |
| N2 | Labelling question, keep `Fixes` | Accepted; no mention of `SELinuxContext=`. |
| N3 | test_080 as the negative twin of test_030 with a bounded poll and a stderr check | Accepted; done that way (the poll is on `ssh-add -L` through the client, the repository's `wait_for_socket` pattern). |
| N4 | test_090 as the default user; `reload` runs `ssh-add -D` first | Accepted; done that way. |
| N5 | Names and size | Accepted: `test_080_agent_applies_add_options`, `test_090_cli_reload_fails_on_unreadable_options`, 49 lines, no new helper. |
| N6 | Three arms on Debian too | Accepted. |
| N7 | Keep the hard failure | Accepted. |
| N8 | No code comment; the body says why not `-r` | Accepted. |
