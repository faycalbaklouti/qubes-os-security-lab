# EXP-U36-PLAN summary

`NEUTRAL-TEST-PLAN.md` (1,770 lines) covers all six items, EXP-U36-01 to EXP-U36-06. Each item section gives the behaviour to check in functional terms, the preconditions with `e2e-u36v-*` throwaway qubes, the dom0 steps in order, what to record, a decision rule (present, absent, partly present, inconclusive, not applicable) and the cleanup. Every command is in a script: `kit/` has 11 helper files and 19 step scripts with `SHA256SUMS`, and Appendix A of the plan holds the same files byte for byte.

## One change from the brief

The brief asks for runs on the Qubes OS 4.3.2 bare-metal hosts. Most of these behaviours can't be seen there, so the plan has two environments:

| Environment | Runs |
|---|---|
| A: perf3bm (preferred) or perf2bm, stock 4.3.2 (qubes-core-dom0 4.3.53, KSM off) | a presence check for 01, 02 and 06; full runs of 03 (comparison), 04 and 05 |
| B: a private nested lab with the R4.4 development build, an overlay of the existing base image on aws4 | full runs of all six |

The reason, from the sources in `/srv/qubes-lab/repos` and a read-only look at both hosts: on `release4.3`, `qvm-prefs` refuses a template change while the qube runs (`qubes/vm/appvm.py` lines 136-137), there is no `active_template` property, and `qubes-core-agent-linux` has no `qubes.Log` service. The installed `appvm.py` on both hosts has no `active_template` either, and neither host has a Whonix template. Items 03, 04 and 05 use code that exists on both branches in some form, so they run in both environments.

Blocker for the run: at 00:50 UTC on 17 December, aws3, aws4 and e2e1 didn't answer SSH from aws2 (connection timed out), and the aws host couldn't resolve their names. The R4.4 base image is only on aws4. Until aws4 answers, only the A parts can run. The plan says to mark the B parts "not run" in that case and not to install R4.4 packages on the shared 4.3.2 hosts.

## Steps the earlier checks skipped, now in the plan

| Item | Added |
|---|---|
| 01 | policy decisions from a helper tested against qrexec `release4.3` and `main` (the earlier helper failed with a syntax error); the confirmation dialog checked live, with a screenshot and a defined way to close it; tags after a qubesd restart, a second change and a change back while the change is pending; a named-disposable case; a real Kicksecure template when one is installed; whether each allowed service actually answered |
| 02 | each path on its own, each with a baseline restart, a stored-state check, a restart and a recovery step |
| 03 | a 10-trial baseline without a hold; the same sweep on bare metal with KSM off |
| 04 | a fresh qube per case with every exit status recorded; a second control whose start fails for another reason; a run on 4.3.2 |
| 05 | a live `@dispvm` call after the named disposable starts, with the origin of the new disposable; the exact digit limit (4,300 and 4,301) and a non-ASCII digit; a run on 4.3.2 |
| 06 | three repeated runs for line splitting; a full filesystem made with a 64 KiB tmpfs and a control after freeing space; the second sender alone, and journald rate limiting switched off, to tell rate limiting apart from other causes; a real root login on the console for the priority-0 check |

## Checks and limits

- The kit was checked off-host only: `bash -n` on every shell file. `pol.py` ran against qrexec `release4.3` and `main` with the shipped policy files and synthetic system information. `xmlcheck.py` and `xmlfix.py` ran against a synthetic `qubes.xml`, and `con.py` against a stand-in console. The `lib.sh` functions ran with stand-in `qvm-*` commands, and the item-06 helpers on synthetic data. Nothing ran on a Qubes host, as the brief asked.
- Read-only probes made for the plan: the inventory of perf3bm and perf2bm (versions, qubes, prefs, lock files and the SWAP.log tail; no change), the yum.qubes-os.org listings, and source reads in `/srv/qubes-lab/repos`.
- The plan's only outside reference is the password row of `EXP-U34/LAB.md`, for the greeter of the R4.4 lab image. The password itself isn't copied into the plan.
- skills loaded: none (internal test plan; no repository edits, no submitted text), 2026-12-17T01:35Z.
- style-check was not run: the plan is an internal lab document, not a submission, and it names hosts and lab paths on purpose. No duplicate check applied, because nothing is posted or queued.
- Nothing was posted, pushed, mailed or queued. No Matrix post, no subagent.

## Model record

| Step | Model |
|---|---|
| Reading the six reports and the earlier checks, source checks, host inventory | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Plan text, helper and step scripts, their off-host tests, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |

All 295 assistant messages in this lane's transcript are from `claude-opus-5-5`; no refusal fallback answered.
