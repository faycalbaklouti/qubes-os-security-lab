# ISO template-cache signature checks behind qubes-issues#11391

Real qubesbuilder installer Makefile target iso-templates-cache in Fedora 41 and 44 containers against a local repository serving unsigned and wrong-key template RPMs; no full ISO build.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`prefix.log`](prefix.log) | 3931 |
| [`postfix.log`](postfix.log) | 4266 |
| [`prefix-fc44.log`](prefix-fc44.log) | 3738 |
| [`postfix-fc44.log`](postfix-fc44.log) | 4135 |
| [`verify-v2-fc41.log`](verify-v2-fc41.log) | 3209 |
| [`verify-v2-fc44.log`](verify-v2-fc44.log) | 3209 |

<!-- models: QubesOS/qubes-issues#11391 -->
## Models used for each step of QubesOS/qubes-issues#11391

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (no entry in RESUBMIT-ATTRIB/attribution.json or DEEP-ATTRIB) |
| verification | unknown for the original container runs (attribution.json has no entry) |
| review | earlier review: unknown; this rework: GPT 6.3 Astra (this lane's council: round 1 plan critic, rounds 2-4 cuts and readers) |
| text | earlier text: unknown; this rework: Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), cuts by GPT 6.3 Astra, restorations by Claude Opus 5.5; round 4: one restoration by Claude Opus 5.5 ('I reproduced this ... where', the 'what was shown' ground) |
| kind judgement | [sec:high]: Claude Opus 5.5 (SEC-KIND-XFAM, confirmed [sec:high]) matching the maintainers' labels security and P: major; orchestrator decision 2026-12-16T04:26Z |
<!-- /models: QubesOS/qubes-issues#11391 -->
