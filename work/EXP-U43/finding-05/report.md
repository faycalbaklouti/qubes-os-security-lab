# finding-05: fleet.outside_dependants() omits qmcp-hubblind on hub qube-manage proposals

- Target: `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7df5118df678fe6c02333120580f17542f5`)
- Component: `dom0/qmcp/fleet.py` (`outside_dependants`, line 2484)
- Evidence tier: live bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1`, Xen 4.19.6, KSM off) + 3-arm offline harness

## What breaks

`qubes-mcp` refuses a hub `qube-manage` proposal (`qmcp.SubmitProposal` with `type="qube-manage"`) for any template that qubes the hub does not operate depend on, because removing `qmcp-guarded` from the template hands the hub root in every qube built on it (`CLAUDE.md`, "Proposals"; `fleet.py:2465`).

`fleet.outside_dependants()` checks each dependant VM's tags at line 2484:

```python
if core.UMBRELLA not in tags or core.GUARDED in tags:
    out.append(n)
```

A hidden anonymous project's lead and workers wear `ai-managed` (`core.UMBRELLA`) and `qmcp-hubblind` (`projects.HUBBLIND`), not `qmcp-guarded`. Because `projects.HUBBLIND` is omitted, `outside_dependants()` returns `[]` for a guarded template whose dependants are only hidden-project qubes. Consequently, `qmcp proposal show` reports `plan=None` (no refusal) and `qmcp proposal accept` succeeds, stripping `qmcp-guarded` from the hidden project's template instead of refusing as it does for outside-AI or guarded dependants. (If the hidden project is currently not GREEN, `fleet._would_stop()` skips it too, suppressing even the second-tick anonymity-gate warning.)

## Threat model

- Attacker: a compromised hub (`mcp-control`) submitting a `qube-manage` proposal for a guarded template used by a hidden anonymous project.
- Precondition: the operator accepts the proposal with its second tick (after which the anonymity gate stops the hidden project if it was running).
- Boundary crossed: proposal safety gate meant to prevent an operator accept from accidentally handing the hub root over a template that qubes the hub does not operate run on. Because operator confirmation is required and the anonymity gate stops the project afterwards, framed honestly as a low-priority hardening/bug fix (`[bug:low]`).

## Fix

Patch: `patch/0001-fleet-count-hidden-project-qubes-in-outside_dependan.patch` (based on `9bf3b7d`).

One-line change at `dom0/qmcp/fleet.py:2484`:

```python
if core.UMBRELLA not in tags or core.GUARDED in tags or projects.HUBBLIND in tags:
```

## Three-arm proof (live bare-metal Qubes OS 4.3.2, KSM off)

A hidden anonymous project (`p03`, lead `ai-wpeomtoz-lead`) was created on a guarded template (`e2e-u43-tpl-hid`) used by no other qube, and the hub submitted `qube-manage` for it. Full raw logs: `live-proof/04-arm1-before.txt`, `live-proof/05-arm2-after-and-regression.txt`, `live-proof/06-arm3-reverted.txt`, and `poc/harness-{before,after,reverted}.txt`.

| Arm | `qmcp proposal show` `plan` | `qmcp proposal accept` result & template tags |
|---|---|---|
| Before (`9bf3b7d`) | `None` (no refusal) | `rc=0` (`proposal 1: accepted`), `qmcp-guarded` stripped from template |
| After (patched) | Refuses (`template of qubes the hub does not operate ...`) | `rc=1` (`proposal 2: failed`), `qmcp-guarded` preserved |
| Reverted (`9bf3b7d`) | `None` (no refusal) | `rc=0` (`proposal 4: accepted`), `qmcp-guarded` stripped again |

Normal-use regression check after patch: submitting and accepting `qube-manage` for an unused guarded template (`e2e-u43-tpl-unused`) still succeeded (`rc=0`, `proposal 3: accepted`).
