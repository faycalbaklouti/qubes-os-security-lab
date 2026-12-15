# Responses, council RCW2B-1016 round 3 (patch, commit cec8ce8a, tree 38da3813)

Written by Claude Fable 5.2 on 2026-12-14. Result of the round: blocking, 3 valid critiques (OpenAI,
Anthropic, Google), 9 blocking points: one from GPT 6.3 Astra on where the tests take the scripts from, eight
from Claude Opus 5.5 that are the items of one request, the live run. Gemini 4 Neon found nothing blocking.
All three confirm option A and the 20 seconds.

The answer is commit e92e5710 (tree a77cfdf7) on `main` 54618967. `git diff --shortstat` against `main`:
+113 -1 before the round, +111 -1 after. The two comments on the limit are one line each instead of two.

Triage (code skill C3.8): fixed in the code that owns the state: the path the tests load the scripts from, the
stub's sleep, three comments. New branch: none. Own tracker items: `qubes.tests.in_git` looks at the working
directory (TRACKER-NOTES.md, note 8). Rejected: a local skip condition on top of `skipUnlessGit`, a fallback
to the installed scripts, closing the stub's pipe, a string for the mock's name.

## openai/gpt-6.3-astra

- BLOCKING, the tests executed scripts from the checkout the run was started in: **accepted, fixed in the
  loader.** `load_script()` now takes the scripts from the test module's own location
  (`os.path.dirname(__file__)`, `"../.."`), the way `rpc_import.py` finds its script. The tests can no longer
  load a script from another checkout. `logs/unit-arms.txt`, last section:
  - the clone's tests, started from inside a qubes-core-qrexec checkout, load the clone's own scripts and
    pass;
  - a copy of only the `qubes/` package, as the installed package has it, skips both tests when started
    outside git;
  - the same copy started from inside a git checkout runs them, and they end in `FileNotFoundError`.
  **Not applied:** a second condition that compares `__file__` with `in_git`. The remaining case is the
  repository's own `skipUnlessGit`: `in_git` is computed in the working directory, and
  `test_900_example_xml_in_doc` behaves the same on `main`. That is a tracker note of its own. No unrelated
  code runs in that case any more.
- Keep the 20 seconds in both scripts; the two handlers stay separate; keep waiting before the read, with
  `read(36)` and the validation; the 26-byte answer; the module, header, loader, registration and package
  entry: kept.
- The comments on the limit overstate the scope: **reworded**, one line in both scripts: "allow for the
  10-second connection timeout of qrexec-client and the answer".
- Commit opening and the sentence on the limit: **reworded.** "qubes.GetDate and qvm-sync-clock wait for the
  clockvm without a time limit." and "qrexec-client already allows 10 seconds to connect, and the clockvm
  gets 10 more to answer."
- Excess output after the date can now end in a timeout; say so in the PR: in FACTS.md, and the live run has
  that case (7b).
- The live proof, and what not to claim (no suspend and resume, no higher concurrency limit): the run's list
  is below under Opus; FACTS.md keeps both limits.

## anthropic/claude-opus-5-5

- BLOCKING (a) to (g), the installed package hasn't been run: **the run follows this round, on the exact
  commit.** The package is rebuilt from v4.3.53 plus e92e5710; both scripts and the test module in it are
  byte-identical to the commit's. Each arm prints the installed version, the boot id and the checksums of the
  two installed scripts. The cases, by the critic's letters:
  - (a) a working clockvm: one call without and one with `+nanoseconds`, and `qvm-sync-clock` after the clock
    of dom0 was set 90 s ahead, with times (cases 1 and 2). The second is the check on whether the
    `qrexec-client` of `qvm-sync-clock` exits by itself.
  - (b) a clockvm-side service that never answers, from a qube (one call, then six) and from
    `qvm-sync-clock`, with exit status, time and the number of `qrexec-client` processes left in dom0 (cases
    4, 5, 6).
  - (c) a date 120 s ahead and then a stall, for `qvm-sync-clock` and for a qube's call, with the clock
    offset of dom0 afterwards (cases 7, 7a), and the same date followed by 200000 bytes (7b).
  - (d) a paused clockvm, with the journal's count of "qrexec connection timeout" and "clockvm timed out"
    lines (case 10).
  - (e) 36 stalled calls and 24 more calls 28 s later, when the clockvm answers again (case 11).
  - (f) 24 calls at once, clockvm unset, clockvm halted (cases 3, 8, 9).
  - (g) the two tests from the installed package with the repository's runner (`installed-tests.txt`).
  The shape round gets the logs. Whether the service left in the clockvm ends when dom0 kills its client is
  recorded as observed (case 4 counts it); the commit doesn't claim it.
- The comment says too much: **reworded**, see above. "and clean up" is gone.
- The sentence on the limit in the commit body: **reworded**, see above.
- Why a leftover client matters: **added.** "each request keeps a qrexec-client and its vchan in dom0".
- The tests depend on a 2 s stub against a 0.1 s limit: **accepted.** Both stubs sleep 30 s. The clean-up
  kill ends them, so the tests still take 0.4 s; only the arms without the fix take longer (60 s).

## ai-gateway/gemini/gemini-4-neon

- The live run and its five observables: covered by the cases above. Its item on a caller qube's own
  `qvm-sync-clock` after `qubes.GetDate` exits 1 is the qube's side (qubes-core-agent-linux) and isn't run;
  the run shows what dom0 answers and with which exit status.
- Commit sentence 1, the heavy subject: **fixed**, see above.
- Sentence 4 and the comments, "there": **fixed**, see above.
- Sentence 2, "it": **fixed.** "If the clockvm accepts the call and never answers".
- Sentence 5 and the comment in `qvm-sync-clock` give only the secondary effect: **accepted.** The comment is
  "wait first: the read below has no time limit", and the commit says "qvm-sync-clock now waits before it
  reads, because the read has no time limit. The date of a call that times out is discarded."
- Running the tests against the installed scripts when not in git: **not applied.** It needs a second set of
  paths in the tests, and the live run exercises the installed scripts.
- The stub's pipe and the mock's name: **not applied.** The `with` block of `qvm-sync-clock` closes the pipe
  on every path of the test, and the other test opens none. The name shows in one line on stderr.
