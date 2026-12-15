# Responses to council round 3 (patch), QubesOS/qubes-core-admin#1029

Round 3 reviewed commit 7dfe222f, tree fdbe8d38. RESULT: clean, no blocking point, from two valid critiques (ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes; ai-gateway/gemini/gemini-4-carbon: ready). Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4, checked in the session transcript).

## The two critics that gave no review

openai/gpt-6.3-astra and anthropic/claude-opus-5-5 ended with provider errors, and their reviews count as not done. GPT stopped at 21:10:16 UTC with `OpenAI API error (502): 502 all tunnels failed` after 19 messages; its file holds only its opening line. Opus stopped at 21:11:41 UTC with `401 Invalid API key` on its third message; its file is empty. The tool then asked Gemini 4 Carbon. So both valid critiques of this round come from one other family. The commit that ships goes through round 4, the shape round, where the tool asks GPT, Gemini and Opus again.

## Two points, raised by both critics, change the commit

Both critics name the same test line and the same sentence of the commit message. Carbon calls them optional and would keep the tested commit as it is. I change both, because the sentence claims more than was shown and a commit message lands in history as written. The two files outside the tests don't change, so the installed-package run still applies; see "The live run" below.

1. The unplugged-card step of `test_147` (Neon, Carbon). `vifs.clear()` made the mock answer `None`, a missing directory. A Linux stubdomain leaves an empty directory: its `init` runs `qemu-ifdown` when QEMU reports that `nic0` is gone, and that script runs `xenstore-rm device/vif/0` (qubes-vmm-xen-stubdom-linux 33cfacf, `rootfs/init` line 131 and `rootfs/qemu-ifdown`). The live log shows the same empty directory for the PV-driver HVM. Accepted, fixed in the test: the step sets the stubdomain's `device/vif` entry to an empty list. One line changes, none is added. A new arm shows what this buys: with the check changed to `is not None`, `test_147` now fails at that step (`PR-1029/unit-arms-655b64f8/arm6-not-none-check/`).

2. The sentence "The check reads xenstore, so an HVM whose PV drivers have unplugged the card can still switch while running." (Neon: a nine-word subject, no causal link, no limit to the Linux stubdomain; Carbon: T7, and the capital in XenStore). Accepted. The sentence is now: "The Linux stubdomain removes its vif when PV drivers unplug the card, so such an HVM can still switch while running." It says why the vif is gone and for which stubdomain, as the docstring does. The word xenstore is gone from the message, so its spelling no longer matters; the diff shows where the check looks.

## The other points

- Carbon, where the refusal lives and how it is wired: keep as it is. Kept. The two gate warnings (`size`, `prod-copy`) have their sentences in the lane note: 31 of the 54 changed non-test lines are the existing loop body re-indented, and the `fire_event` call is on `main` in both places already.
- Carbon, detection, helpers, error and the release4.3 cherry-pick: keep, and name the untested MiniOS stubdomain as a limit in the PR text. Kept; FACTS.md has that limit as the one visible limit.
- Neon and Carbon, CHOICE: option B as implemented. Kept.

## Commit message now

```
Refuse netvm change while the stubdomain has a vif

A running HVM keeps using its old net qube after a netvm change if
the guest uses the emulated network card, even when the new value is
none. The stubdomain backs that card with a vif of its own, and the
change moves only the guest's vif.

Until the toolstack moves the stubdomain's vif too, refuse the change
while that vif exists. The error says to shut the qube down first.
The Linux stubdomain removes its vif when PV drivers unplug the card,
so such an HVM can still switch while running. A default_netvm change
checks every qube that uses the default before it detaches any.

QubesOS/qubes-issues#6829
```

`style-check --kind commit-msg --repo QubesOS/qubes-core-admin`: 0 failures, 0 warnings.

## Sizes and checks on the new tree

Commit bb91b99f, tree 655b64f8. `git diff --shortstat` against `main`: 109 insertions and 12 deletions before and after this round (169 and 12 on the PR's head).

- Unit arms on 655b64f8: both new tests fail on the base with only the test files added, pass on the commit, fail with the two non-test files reverted. With only `qubes/app.py` reverted `test_210` fails ("Expected 'detach_network' to not have been called. Called 2 times."). Without the `is_running()` condition `test_147` fails. With `is not None` instead of the truth test `test_147` fails (`PR-1029/unit-arms-655b64f8/`).
- The repository's CI commands on 655b64f8: 1074 passed against 1072 on `main`, the same 50 failing or erroring test ids as `main`, pylint 10.00/10, mypy clean, black unchanged (`PR-1029/ci-655b64f8/`).
- The commit merges into `main` a9419362 without conflict and its two test modules pass on the merged tree (`PR-1029/merge-check-655b64f8/`). It cherry-picks onto `release4.3` d092db8b without conflict, with the same added and removed non-test lines as the tested commit.

## The live run

The live run of round 2's answer used the package built from commit 7dfe222f, tree fdbe8d38. The new commit differs from it in one line of `qubes/tests/vm/mix/net.py` and in one sentence of the message. `qubes/app.py` and `qubes/vm/mix/net.py` are the same git blobs in both trees (ee5cacdc and c15c49d9). So the run is evidence for the code that ships, and it was not repeated. FACTS.md and the proof README say which commit the package was built from.
