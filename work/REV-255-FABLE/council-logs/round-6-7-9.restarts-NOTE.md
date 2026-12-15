# Rounds 6, 7 and 9: runs that were stopped early (14 Dec 19:34-20:45 UTC), not counted

All critic slots on the host were taken for most of this time, so runs waited in the queue for 10 to 30 minutes. Each run listed here was stopped while it was still waiting, the text was improved with what a finished round had just shown, and the round was started again under the same number. With one exception (round 7, attempt 6) no critique had been written, and the set-aside folders hold only the prompt and the inputs.

| Round | Stopped runs (folder `round-N.attemptK-...`) | Why each was restarted | The run that counts |
|---|---|---|---|
| 6, patch | attempt2 (19:34-19:57), attempt3 (19:59-20:02) | two wording fixes that round 8 showed the commit message needed too; then a line wrap in the message | 20:02, commit 969492e6, complete |
| 7, reply | attempt2 (19:34-19:57), attempt3 (19:59-20:06), attempt4 (20:07-20:13), attempt5 (20:14-20:21) | the same wording as the commit message after each fix; the points of round 6 on the reply; the points of arbiter round 10 on the reply | see the next two rows |
| 7, reply | attempt6 (20:22-20:40), one critique | GPT 6.3 Astra answered with two blocking points, both right. The reply was corrected at once; the critique and its answers are in `round-7.attempt6-one-critique/` (`RESPONSES.md` there). Claude Opus 5.5 had just started and Gemini 4 Neon was waiting; neither had written anything | |
| 7, reply | attempt7 (20:41-20:44) | the first critique of round 9 showed that the failing layout ran as a direct QEMU boot, and the reply now says so | 20:45 |
| 9, PR title and body | attempt3 (19:59-20:06), attempt4 (20:07-20:13), attempt5 (20:14-20:21), attempt6 (20:22-20:28) | the open question added to the text; the wording of round 6; the question taken out again and the notices sentence reworded, as arbiter round 10 asked; the observed case and "LVM scans as before", as the round 7 critique asked | 20:32 |

- In `round-9.attempt3-not-started/` one critic (Claude Opus 5.5) had just started and had written nothing.
- Round 8 (PR title and body), round 10 (arbiter on the patch) and round 11 (shape) ran once each.
- The earlier note `round-6-7.attempt1-NOTE.md` covers the runs of 17:51-18:10 UTC (attempt 2 of this lane).
