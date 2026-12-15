# RESUBMIT-CODE-unman-shaker: SUMMARY

This lane checked our open PR unman/shaker#36 against the rules of 14 Dec 2026, as its code author. The result: the
code stays as it is, the shape round on its exact tree is clean, a new end-to-end proof is ready to publish, and a
pr-keep item is queued so the body can be written again from FACTS.md. The lane was configured for Claude Fable 5.2
and ran on Claude Opus 5.5, the writer gate's choice while Fable 5.2 access is constrained.

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [unman/shaker#36](https://github.com/unman/shaker/pull/36) | keep: head `45a0870`, tree `bf2de57`, no new commit | `1 file changed, 3 insertions(+)` before and after (same commit) | The repository has no tests or CI. `sh -n`, `dash -n` clean; shellcheck shows the same two infos on `main` and the PR, nothing for the new line. Script-level check under dash: `main` and revert serve the stdin name in all 4 argument cases, the PR only the matching one. Live, three arms each (`main`, PR, PR reverted) on Qubes OS 4.3.2: A1-A3 (read and overwrite `secret` through a `public` grant) refused only with the PR; B1-B3 (default `ask` rule, real dom0 prompt allowed, bare metal) serve `secret` except with the PR; C1-C5 must-keep-working pass on all three, C5 (a call with no argument) refused only with the PR, by design. | New: `proof-for-publish/unman__shaker__git-repo-argument-debian/` (README by Claude Opus 5.5, style-check 0/0, render check 0/0). The 12 Dec Fedora proof stays valid for this tree. | `JUDGE-QUEUE/items/RESUBMIT-CODE-unman-shaker-36.json` (kind pr-keep) |

## Why keep

`git/qubes.Git`, the qrexec service in sys-git, owns the state: it turns the request into a repository path, and the
name on its stdin comes from the untrusted client. The PR adds one check there, after the two format checks and in
their `|| exit 1` style: the stdin name must equal `QREXEC_SERVICE_ARGUMENT`, the name dom0 policy checked and the
prompt showed. No second place does the same job (`QREXEC_SERVICE_ARGUMENT`: 0 places on base, 1 on head), and no
smaller change fixes the bug. Written again from `main` before comparing, the fix came out as the same line in the
same place; only the comment differed, which isn't worth a force-push. Nobody has commented or reviewed, so no reply
is owed and there is no `reply_file`. Details: `PR-36/DECISION.md`.

## Council

`COUNCIL/RESUBMIT-CODE-unman-shaker-36`. Round 1 (plan): GPT 6.3 Astra, Gemini 4 Neon and the Fable slot (ran on
Claude Opus 5.5) all chose keep; their six blocking points were about the proof's scope and the review and
disclosure steps, all answered in round-1/RESPONSES.md, and the Debian and bare-metal runs are the answer to the
proof points. Round 2 (`--kind shape` on tree `bf2de5749eca4d585f9f6fac39f383ead6e1a239`): RESULT clean, 0 blocking
points, `ship` from GPT 6.3 Astra and Gemini 4 Neon (two families other than the author's) and from the Fable slot
(ran on Claude Fable 5.1 and Claude Opus 5.5, the author's family, an extra read only). round-2/RESPONSES.md answers
the three notes; TREE.txt holds the hash. `style-check --kind shape` and `--kind commit-msg`: 0 failures, 0 warnings.

## Who wrote what

| step | model |
|---|---|
| finding | not recorded (`RESUBMIT-ATTRIB/attribution.json`) |
| patch `45a0870`, 12 Dec | not recorded; Claude Opus 5.5 wrote the same check again from `main` on 15 Dec and kept the posted commit |
| verification | Claude Opus 5.5 (12 Dec lane SG; this lane's runs on 15 Dec), Claude Fable 5.2 and Gemini 4 Carbon (advisory 56 reviews) |
| decision, facts, push.md, queue item, proof README and scripts, this summary | Claude Opus 5.5 |
| plan and shape review | GPT 6.3 Astra, Gemini 4 Neon, plus Claude Opus 5.5 and Claude Fable 5.1 in the Fable slot |
| PR body | to be written by the prose step from `PR-36/FACTS.md` |

## For the judge and the orchestrator

- Publish the proof folder first; FACTS.md marks the link with PROOF_URL. It holds three full-screen PNGs of the dom0
  prompt (LFS).
- New result: the bug also affects the formula's default `ask` rule, where the prompt names the repository in the
  call and allowing it served another one. The title still ends with `[sec:mid]`; the judge re-judges the tag with
  this result (FACTS.md).
- What the body now on the PR lacks is listed in FACTS.md: the model line, one example instead of a table and a
  second code block, role names for the qubes, and the default-rule case.
- perf2bm: xfce4-screensaver had been active since about 14 Dec 16:14 UTC and held the keyboard and pointer grabs,
  which silently blocks GUI input for every lane there. This lane deactivated it for its run and activated it again,
  as the host notes say (SWAP.log display notes 12:05:20Z and 12:06:16Z). Four earlier tries of the ask run failed on
  it; their prompts were closed (denied), so nothing was served. Details: NOTES.md.
- Duplicate check: #36 is our only submission for this fix; nothing else for shaker in JUDGE-QUEUE. Our #38
  (`git-qrexec` logging) and #37 (GitHub CLI key) are separate.

## Hosts, qubes and cleanup

- `aws3-lab-dom0` (nested lab, boot_id ad2c0b25): `e2e-rcus-git`, `e2e-rcus-gitc`, `/srv/salt/git` and
  `29-e2e-rcus-git.policy` removed (SWAP.log NOTE END 11:38:42Z); `/root/e2e/RCUS` removed.
- perf2bm (bare metal, boot_id 2b9452b8): five ask runs under `LOCK` and `LOCK.display`, 11:31-12:06Z; `test-sys-git`,
  `test-client` and `29-e2e-rcus-ask.policy` removed after each (SWAP.log START and END lines); `/root/e2e/RCUS` and
  `/tmp/rcus-*` removed; no package change; screensaver active again, as found.
- perf3bm: read-only checks; `/tmp/rcus-grab_probe.py` removed.
- No VM, qube, lock or background job is left. No GitHub API call beyond the snapshot and `git ls-remote`.
