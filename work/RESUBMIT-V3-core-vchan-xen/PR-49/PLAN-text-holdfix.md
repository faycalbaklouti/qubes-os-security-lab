# PLAN: text fix for QubesOS/qubes-core-vchan-xen#49 after the pre-judge hold

Problem. The queued body didn't match the round-1 cut text: two edits had no recorded reason
(the `#48's` cut reverted, and the RFC sentence the reader skipped was kept). The title also
describes the earlier design, "vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs". Today's
builds compile the ioctl out, and the one commit's subject is "Defer opening libxenctrl outside
dom0". The code and tree 4871cd11 don't change.

## Title

Options:
1. Keep "vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs [bug:low]". It's the title
   maintainers have seen since 11 Dec, but it names the ioctl, which no upstream kernel has and
   which today's headers compile out. A reader would expect the ioctl to be the change.
2. "Defer opening libxenctrl outside dom0 [bug:low]": the commit subject plus the tag.
3. A symptom title, "qrexec doesn't start in qubes with restricted privcmd [bug:low]". D3.3
   wants symptom titles only for issues.

Choice: 2. The description skill's D2.1 says the title of a one-commit PR is the commit subject
plus the tag, and final check 11 says "a PR title is the commit subject". The repository guide
says titles equal the commit subject in 7 of 13 merged PRs, and its subjects are short
capitalised sentences ("Support changed libxenctrl API in Xen 4.18.0"). The pre-judge asked for
the same title. The tag stays `[bug:low]`: there's no security claim, and nothing hits it on a
default install. It goes in as a title_file, and it gets read in body round 2 as a one-line
artifact.

## Body

Options:
1. Post the round-1 cut text as it is (control_d sentence cut too).
2. Round-1 cut text, plus only the facts a cut must not remove, then one more cut-only round on the
   result (round 2 of the body council, with the title), and post round 2's cut text.
3. Keep the queued body and just record reasons for its differences.

Choice: 2, because the judge checks that the posted text is the last round's artifact byte for
byte (submission council). Option 3 would keep a sentence the reader skipped, and it has no
reason that meets the cut rules. Option 1 would drop the one visible statement of which domains
keep #48's dom0 path.

Round-2 input (work/holdfix/body.md), compared with round-1 `cut-body.md`:
- restore "dom0 is detected by "control_d" in /proc/xen/capabilities." (a behaviour change: which
  domains keep the old path. The e2e run found a bug exactly there);
- drop "I sent it to xen-devel as an RFC on 11 Dec and have had no reply." (the reader skipped it.
  The lore link and the no-reply note are on the proof page);
- PROOF_URL -> the published proof permalink (e6bda3776427); double spaces -> single.
Everything else is the round-1 cut text, `#48's` included. style-check --kind pr-body with the new
title: 0 failures, 0 warnings.

After round 2, I take its cut text, restore only a required fact that a cut removed (with the reason
in round-2/RESPONSES.md), drop the reader's answer-6 sentences unless they hold such a fact, and
keep the disclosure sentence. If round 2 still blocks, round 3 is the last. If round 3 blocks too,
the item stays held and the reason is recorded.

Item: body_file -> the round-2 result, title_file added, council_record + the plan round and body
round 2, models.text gains the round-2 critic. tree_hash, head_commit and the bundle stay the same.
No reply file: no maintainer asked for anything (#49 has no reviews or comments).

Decision recorded after the plan round: see the end of this file.

## Decision (after body-plan round 1, GPT 6.3 Astra, 4 blocking points, all answered in its RESPONSES.md)

Title 2. Body option 2, amended: FACTS.md is corrected first (the RFC-header result needs the
ioctl kernel too, the open failure is kept apart from the hypercall Xen refuses, the default-config
wording, and one plain fold per run with the verbatim lines from the proof logs, replacing the
7-row table). prose_writer.py then writes the body again in a clean context. Author restorations
are made only before body round 2. The posted text is round 2's cut text, byte for byte. style-check
runs on the exact final title and body.
