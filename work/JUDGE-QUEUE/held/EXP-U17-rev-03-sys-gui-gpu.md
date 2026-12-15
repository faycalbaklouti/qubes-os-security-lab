# EXP-U17-rev-03-sys-gui-gpu: held

Judge: JQ-EXP-U17-rev, the independent maintainer-view, clarity and priority judge, running on Claude Opus 5.5. I wrote none of the lane's texts or code. Record written 2026-12-13T03:53Z.

Planned title: "sys-gui-gpu: restrict ask input policy target to sys-gui-gpu [sec:low]". Commit a0751b19660513e0fc717023589aa1f1a676dc19 (unsigned; tree 8e48cdd876a0; parent upstream main e0836d5424d9), planned branch fix/sys-gui-gpu-ask-target. Nothing was pushed, opened or posted, so there was nothing to log. The planned companion issue should not be opened either.

## Decision

Held. The [sec:low] claim doesn't meet the claim bar. Without it, this is a policy consistency change found by code analysis, with no user report, so rule 7g keeps it in the tracker. The code itself is correct and small.

## Failed gates

- Gate 2, security claim. Claiming security impact needs a live proof of a boundary break under the Qubes threat model, plus confirmation from a reviewer outside the Gemini family. The proof shows policy evaluation only, and the security rating had no non-Gemini review until this one, which doesn't confirm it (below).
- Gate 1, rule 7g. Rated [bug:low], it is a code-analysis finding with no open user report. #9980 ("The 'ask' policy for qubes.InputMouse for sys-gui-gpu doesn't work", filed by marmarek) closed on 2025-06-07. Its fix 5999317 added the sys-gui-gpu line so that sys-gui-gpu is offered at all. My searches for open sys-gui-gpu mouse or keyboard issues found nothing about the prompt offering dom0.
- Gate 3, PR body. The planned text doesn't say what users lose (below), and Fable asked for that and for the keyboard default to be named.

## Who reviewed what

- The Fable code review ran on anthropic/claude-fable-5-2 with no fallback (/srv/qubes-lab/runs/completion-20261212/EXP-U17-fablecr/SUMMARY.md, "Diff 3"). Verdict: "Correct". The old code behaves as the message says, the two added `target=sys-gui-gpu` keep only sys-gui-gpu as a choice, and the patch applies cleanly to e0836d54. Fable also wrote: "I did not judge priority or the security rating of any item."
- Both earlier security reviews (EXP-U17-ver, EXP-U17-sec2) ran on google/gemini-4-neon. I did the missing security-rating review here, on Claude Opus 5.5, and make no claim that Fable reviewed the security impact.

## Why the security claim doesn't hold

- The live proof is policy evaluation: a Salt render, qubes-policy-lint, FilePolicy and qrexec-policy-exec --just-evaluate on 4.3.19-1 against 4.3.19-2.u17 (tracker proof https://github.com/faycalbaklouti/qubes-os-security-lab/blob/566eec355e9d133cd48085387285a02fb73a6b02/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__sys-gui-gpu-ask-target/README.md). Before the patch, dom0 is in targets_for_ask and a simulated answer of dom0 resolves to dom0. After it, the same answer is refused. No input event was shown reaching dom0, and no effect in dom0 was shown. The lab had no GPU passed through to sys-gui-gpu.
- The answer to an ask prompt comes from the policy agent in the source qube's GUI domain, which for sys-usb is sys-gui-gpu. Qubes trusts the GUI domain to show and answer every ask prompt for the qubes it serves. We already filed this class of claim as our own qubes-issues#11367 ("qrexec: non-dom0 GuiVM can approve ask prompts targeting dom0-managed qubes ..."). marmarek answered that the prompt should include all targets the policy allows, and that a narrower policy is the way to limit them. The issue was closed as not applicable on 2026-12-11. A compromised sys-gui-gpu can already answer any ask prompt among the allowed targets, and it already controls the screen and input of every qube it serves. Adding dom0 as a mouse target adds no demonstrated capability on top of that. marmarek's answer does make a narrower policy, which is what this patch writes, a legitimate change, but as a policy choice, not a security fix.
- The dom0 choice has a legitimate use (Fable, Diff 3 (c)). While 45-sys-gui-gpu.policy exists, picking dom0 in that prompt is the only way to use a USB mouse in a dom0 session: after qvm.sys-gui-gpu is applied and before the reboot, or after qvm.sys-gui-gpu-detach-gpu, which leaves the policy file in place. The patch removes that choice. A maintainer could well call the current lines intended.
- Keyboard input is deny by default in this state (line 63); only an opt-in keyboard-action: ask exposes the keyboard half. Mouse is ask by default (line 55).

## Priority call

[bug:low] (P: minor), not [sec:low]. It's a consistency change: ask mode allows a target that allow mode doesn't. No isolation break was demonstrated, the setup is opt-in, and the change has a usability cost.

## Spacing

Spacing didn't block it. Our only PR in QubesOS/qubes-mgmt-salt-dom0-virtual-machines, #101, opened on 2026-12-11 at 20:40 UTC (more than 24 hours earlier), only touches pillar/qvm/sys-gui-*.sls, and doesn't overlap. No spaced item is queued for this repo.

## Matrix inbox (gate 4)

Read /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl twice: at about 03:47Z, and again at 03:55:45Z right before filing this record. Both times it had 10 rows, the newest from 2026-12-13 00:25:23 UTC. 4 are from invisiblethingslab.com accounts, all @ben, on 2026-12-12 at 15:29Z and 17:58Z (each logged twice). None is after 2026-12-13 00:25 UTC, so there is no stop, pause or slow-down request. The inbox did not cause this hold.

## What would unblock it

- A user report about the sys-gui-gpu prompt offering dom0, or a maintainer asking for the change. Then post commit a0751b19 as is (sign it first; it cherry-picks cleanly to release4.3 823040c, which is what was tested) as "[bug:low]", with a body that names the lost dom0 choice and the workaround (edit or remove /etc/qubes/policy.d/45-sys-gui-gpu.policy), and says keyboard is deny by default.
- Or new evidence for the security angle: a live run in a common configuration where an allow:dom0 answer leads to an effect in dom0 that the GUI domain couldn't already cause, reviewed by a reviewer outside the Gemini family.

## Follow-up for the orchestrator

The tracker's proofs/README.md row for this item still reads "PR planned, [sec:low]". Per this review it should read [bug:low], held, with no security impact demonstrated. I didn't edit the tracker: it's outside this item's scope, and Fable didn't decline (it reviewed the code and left security unrated). The tracker step meant for a declined Fable review doesn't apply.
