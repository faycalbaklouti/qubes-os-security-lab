# A net qube forwards new connections between two interfaces that don't lead to a qube (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11320](https://github.com/QubesOS/qubes-issues/issues/11320). The proposed fix is [QubesOS/qubes-core-agent-linux#705](https://github.com/QubesOS/qubes-core-agent-linux/pull/705), which carries its own before and after runs.

The steps of the issue added a dummy interface `wg_test0` and a packet counter to sys-firewall, then sent three pings from sys-net to an address behind that interface. With the stock package `qubes-core-agent-networking-4.3.48-1.fc44` in sys-firewall, the counter shows that sys-firewall forwarded all three pings out on `wg_test0`. The last two commands removed the test setup, and a check afterwards found nothing left in either qube.

The commands ran once, on 14 Dec 2026, from a script run as the desktop user in dom0 of Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`) in a virtual machine. sys-net was the net qube of sys-firewall, and no package was changed. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0) and on in the host below it. Nothing here depends on memory sharing. [run.txt](run.txt) is the complete output.

Models used: finding by an unknown model (no record of that session), earlier verification by Gemini 4 Neon, this run of the issue's steps by Claude Fable 5.2, issue text and this page by Claude Opus 5.5, review of the issue text by GPT 6.3 Astra.

Written with AI assistance: AI models ran these commands and wrote this page, with no step done by hand.

<!-- models: QubesOS/qubes-issues#11320 -->
## Models used for each step of QubesOS/qubes-issues#11320

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no session record) |
| verification | Gemini 4 Neon (earlier); the stock run of these steps on 14 Dec by Claude Fable 5.2 |
| review | unknown (earlier); text review GPT 6.3 Astra (council rounds 1 to 3) |
| text | Claude Opus 5.5 (prose_writer.py writer, plus lane edits by Claude Opus 5.5 after each council round) |
| plan | Claude Opus 5.5 (PLAN.md); plan critique GPT 6.3 Astra (council round 2) |
| cuts | GPT 6.3 Astra (council cut passes) |
<!-- /models: QubesOS/qubes-issues#11320 -->
