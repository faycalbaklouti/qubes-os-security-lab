# IF10-3437-comment: done (JQ-IF10 judge, 2026-12-13 02:31 UTC)

Posted once as faycalbaklouti: https://github.com/QubesOS/qubes-issues/issues/3437#issuecomment-7664436710 (comment id 7664436710). Logged in ACTIONS.md. Posted text: `/srv/qubes-lab/runs/completion-20261212/JQ-IF10/comment-3437-posted.md`.

## Gates

- #3437 is a user report (zander, 2018). It's open and unassigned (DemiMarie unassigned herself in March 2024), labelled security, P: major and diagnosed, with no PR or claimed work and no earlier comment from us. On 2026-06-21 the bot asked for "Affects 4.3" (eol-4.2-candidate) and nobody had answered. marmarek's last word (2024-11-21) was that #9325 would solve it, and the comment answers that directly with a live result.
- Claim checked against upstream: `BlockDevice.device_id` and `_get_possible_partition_number` in qubes/ext/block.py are identical on main d6f47cb4 and release4.3 d092db8b. A block device without a parent gets the identity `:<trailing digits of the port name>`.
- Evidence: the lane's live run on stock qubes-core-dom0 4.3.53-1 and qubes-core-admin-client 4.3.36-1 (nested Qubes OS 4.3.2 lab, KSM on at L0), with the log published at tracker commit 2cfcba11.
- Matrix inbox, read right before posting: no message from an `:invisiblethingslab.com` account after 2026-12-13 00:25 UTC.

## Changes from the planned text

- "Affects 4.3." is now the first line, since that's what the bot asked for and what the triager scans for. In the planned text it was the second-to-last line and repeated the opening sentence.
- The planned visible block was a condensed transcript with added `$` prompts and reworded lines ("stored in qubes.xml: ...", "inside test-pvh, /dev/xvdi starts with: ..."), although the manifest called it verbatim. It's now two short blocks whose lines were copied from the published log and checked one by one against it, and the full log is folded in `<details>` (rule 6a).
- Dropped `sdX` from the list of affected top-level devices, since that case wasn't run. The list keeps `loopN` (run) and `dm-N` (from reading the code, stated as such; it's the original report's case).
- The opening sentence now speaks to marmarek's "will be solved by #9325" directly.

## Check after posting

The stored body is identical to what was sent, and its last line is "Written with AI assistance.". The rendered HTML has 1 `<details>`/`<summary>` and 3 code blocks, #9325 and #2272 are auto-linked, and the proof permalink is present.
