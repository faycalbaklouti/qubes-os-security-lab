# qubes-core-admin#997: the default deny for qubes.ConnectUDP, checked with the repository's CI commands

[QubesOS/qubes-core-admin#997](https://github.com/QubesOS/qubes-core-admin/pull/997) adds a default deny for `qubes.ConnectUDP` between qubes, in the form of the `qubes.ConnectTCP` block above it. The service comes from [QubesOS/qubes-core-agent-linux#703](https://github.com/QubesOS/qubes-core-agent-linux/pull/703). The live test of this commit is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13df56b31d1a276b37c2f84d8f671a3e16030b96/proofs/QubesOS__qubes-core-admin__997-revision/README.md), which tested commit `e3e4525e` (tree `0a3e698ab6af4112d8b9b214e3daf44ae83248a9`). The PR branch now has exactly that commit.

## The commit with the repository's CI commands

The commands are the ones the repository's CI file runs: the unit tests, then pylint, mypy and black. They ran on 16 Dec 2026 in a Fedora 41 container with Python 3.13.9, pytest 8.3.4, pylint 4.2.0, mypy 1.16.0 and black 26.12.0.

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| `main` a9419362, the base | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |
| commit `e3e4525e` | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 36 errors | all pass |

The failures and errors are the same 50 test IDs in both runs. They are storage and pool tests that need `mkfs` tools, loop devices or LVM, which the container lacks. The commit changes only `qubes-rpc-policy/90-default.policy`, and the repository has no unit test for the default policy lines. The policy decision itself was checked with qrexec's own policy parser and live, on the page linked above.

## What the policy decision depends on

qrexec in dom0 evaluates the policy before any code of the called qube runs, so the result depends on the service name and its argument. The guest packages of the live test were built from #703. Its page doesn't record which head of #703. #703 at its head `47c7d183`, read on 16 Dec 2026, still installs the service as `qubes.ConnectUDP` and calls it with the port as the argument.

## Files

Each folder in `ci/` holds one run:

- `env.txt` has the commit and tree, the time of the run and the container image.
- `exit-codes.txt` has the exit code of each command.
- `tests-summary.txt` has the short test summary.
- `failed-ids.txt` lists the tests that failed or errored.
- `versions.txt` lists the tool versions.
- Three more files hold the output of pylint, mypy and black.

Written with AI assistance: AI models wrote the policy change and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#997 -->
## Models used for each step of QubesOS/qubes-core-admin#997

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json); the PR is the default policy for our feature PR QubesOS/qubes-core-agent-linux#703, for the user request QubesOS/qubes-issues#11335 |
| verification | Claude Opus 5.5 (earlier live run, lane L4-e2e-net; attribution.json); Claude Fable 5.2 (qrexec parser run and live run of 14 Dec on this commit, lane RESUBMIT-CODE-core-admin-w2a); Claude Opus 5.5 (this lane: CI commands on the commit and its base, 16 Dec) |
| code | Claude Fable 5.2 (this commit and its message, lane RESUBMIT-CODE-core-admin-w2a; the Gemini 4 Neon fallback there ran parser and build scripts only); it replaces the head 6a5c0d0a written by GPT 6.2 Astra (DEEP-ATTRIB) |
| review | Claude Opus 5.5 (JQ22-L4; attribution.json), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (council RESUBMIT-w2a-PR997, rounds 1-4, 14 Dec), GPT 6.3 Astra (this lane: plan round 1, shape round 1 on tree 0a3e698a, prose round 1) |
| text | Claude Fable 5.1 (prose_writer.py in a clean context); cuts by GPT 6.3 Astra; one sentence the round's reader skimmed removed and the disclosure sentence added by Claude Opus 5.5 (this lane) |
| kind judgement | feat:mid as tagged; checked by Claude Opus 5.5 in this lane (default policy for a new service, no applicable deny bypassed); the plan critic GPT 6.3 Astra agreed |
| proof readme | Claude Opus 5.5 (this lane) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#997 -->
