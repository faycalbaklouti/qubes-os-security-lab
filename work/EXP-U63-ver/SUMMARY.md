# EXP-U63-ver | 15 December 2026 | private review

The verifier's R4.4 run supports the narrow security claim in 01. An untrusted process in the qube controlled its own RPC requests. The test required an administrator to change the running qube's template across trust roles. The guest kept its old system while dom0 applied different permissions. A previously denied time request returned a timestamp.

The review is incomplete. Only 01 has a live run by this verifier. For 02-06, "confirmed" means the cited earlier records support the stated observation. It does not mean a new reproduction.

| Finding | Verdict | Evidence tier | Proposed kind:priority | Destination | Proof folder or record |
|---|---|---|---|---|---|
| 01. Policy tags change before the running system changes | Confirmed for the recorded RPCs | Verifier live, nested R4.4; original lane only for the cancelled prompt | `[sec:low]` | Issue proposed; no queue item | [Verifier logs](logs/), [original prompt records](../EXP-U63/logs/); see [01](evidence.md#01) |
| 02. Invalid disposable state prevents qubesd from restarting | Confirmed for both recorded paths | Original live traces; test change and revert for the direct path | `bug:high` | Tracker only | [Original logs 30-36](../EXP-U63/logs/), [02](evidence.md#02) |
| 03. A halted qube still appears to be running | Confirmed with forced timing only | Original live trials with assisted shutdown timing | `bug:mid` | Tracker only | [Original log 60](../EXP-U63/logs/60-f03.py.log), [03](evidence.md#03) |
| 04. Oversized configuration values fail to apply and can leave a paused qube | Confirmed; manual cleanup worked | Original live error and recovery traces | `bug:mid` | Tracker only | [Original log 40](../EXP-U63/logs/40-f04.py.log), [04](evidence.md#04) |
| 05. Stale default disposable and rejected update counts | Confirmed; no delivery to the wrong qube shown | Original cached data, policy evaluation and live call results | `bug:low` | Tracker only | [Original log 50](../EXP-U63/logs/50-f05.py.log), [05](evidence.md#05) |
| 06. Optional logging accepts records it fails to store intact | Downgraded; file errors supported, journal cause unproven | Original opt-in tests and earlier conflicting journal results | `bug:low` | Tracker only | [Original logs 70-72](../EXP-U63/logs/), [06](evidence.md#06) |

The URL prompt was cancelled in the original run. No automatic URL opening, Tor bypass, IP leak, gateway control or code execution was demonstrated. The verifier's policy helper failed 25 times. Its output is excluded from the verdict.

No issue, PR, mail or other posting job was queued. The existing issue draft still has an unresolved proof link. The independent check did not cover the prompt. The five reliability findings already have tracker notes in the original lane.

Claude Opus 5.5 ran EXP-U63. In EXP-U63-ver, `ai-gateway/gemini/gemini-4-neon` performed the earlier checks and launched the live test. The initial declined attempt made no tool calls. After the checkpoint, `openai/gpt-6.3-astra` reviewed the records, archived the evidence, removed the lab and wrote this report. It did not run a second live test.

All 19 entries in [the checksum manifest](logs/SHA256SUMS) passed. [Cleanup](logs/cleanup.log) records the private VM's exit, the stopped transport, removal of the overlay and scratch files, and the base image size and modification time.
