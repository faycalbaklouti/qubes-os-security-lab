# Reply plan for QubesOS/qubes-issues#9849

Ben asks whether the updater still stalls on R4.4 with 300+ qubes and whether a second Next click can slip through. The stall and second activation reproduce on R4.4 when events work. With the event listener broken under `gbulb`, Next appears fast but the restart list can omit newly started qubes.

| Option | What Ben sees | Trade-off |
|---|---|---|
| Short diagnosis and proof link only | Two sentences: reproduced with events working, and a second activation reaches the restart phase | Fast to read, but doesn't answer how much the existing PRs change the delay or explain why this build might look unaffected. |
| Direct reply with a four-row timing table and linked proof | Both answers first, then the stock caveat and warm comparison | Slightly longer, but separates observation from diagnosis and gives numbers a maintainer can use without opening the proof. |
| Full results inline | Versions, scaling, traces, and screenshots directly in the issue | Easy to audit without leaving GitHub, but hides the two answers among benchmark details. |

Choice after council: the middle option. Ben explicitly asked about R4.4 at this size and about repeat input. Start with both answers: no busy indicator, Next stays enabled, and the second activation enters the restart phase before the list is drawn. The Qubes maintainer-review guide calls for a small table instead of dense benchmark prose. The four rows are distinct working-listener configurations; the failed listener is covered separately. State the tested updater and `gbulb` versions, nested virtualization, KSM state and lack of bare-metal comparison. Give timings with sample counts and ranges, including the slower stock set after provisioning and the slower first client-only sample. Keep the RPC counts and qualify PR links by repository. Fold the few decisive trace lines and link to the proof for the full records and screenshots. End with the required AI disclosure naming the source, author and reviewer models.

Describe starting the event listener inside the running loop in plain language. Put the CLI flag, PyGObject scope and a qualified reference to the updater's asyncio migration on the proof page. The test supplied the completed-update state and stopped at entry to the restart phase without restarting the qubes. No new PR, patch or completed package update is part of the reply.
