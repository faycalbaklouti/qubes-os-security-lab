# XEN-11325-FOLLOWUP-20261221 notes

skills loaded: none read as files, 2026-12-21T02:05Z. The brief allows reading only the tools' --help output, the queue item field names and two lines of the review file. So the writing rules reached this text through prose_writer.py's writer card, council.py and style-check.

Host and model: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, lane model anthropic/claude-opus-5-5 (PI_MODEL).

## Duplicate check (file names only, no file opened)

No JUDGE-QUEUE file has in_reply_to set to the 10 Dec Message-ID. The only file that names that Message-ID is held/XEN-11325-RFC.md, which belongs to the held xen-devel RFC item and isn't a follow-up to the security team. No item name in items, claimed, done, held, parked, prejudge or the archives matches a follow-up for this report.

## Writer

prose_writer.py ran at 2026-12-21T02:08:40Z with the brief's exact command and no examples. It printed `WRITER-OUT mail.txt model=claude-opus-5-5`. Its output is kept unchanged as mail.writer.txt (sha256 a5eb8ad637fc75c0589d38dc9ed582f9c9ab7b38521d004f5211548998a6c428).

The draft broke three rules of the brief and went beyond the fact sheet in places. So the lane (Claude Opus 5.5, working from FACTS.md only) revised it before the council round:

- Removed the To, In-Reply-To and References lines, so the first line is the Subject; those values go into the queue item.
- Moved the no-embargo sentence and the public links into the first paragraph.
- Cut it from 13 sentences to 8.
- Removed "That lets it reach memory that belongs to other domains", which isn't on the fact sheet.
- Replaced "This is a separate bug from our 16 Dec report" with the fact sheet's "is related: it reaches a freed page that stays mapped through a different path".
- Replaced "today" with "on 21 Dec", because the mail may go out later.
- Removed "before it patches"; the fact sheet only says the Qubes maintainers are waiting for the official Xen fix.
- Replaced "across domains" with the fact sheet's "across qubes".
- Added two facts the draft had dropped: Qubes OS runs every HVM device model in a stub domain and sys-net and sys-usb are HVM qubes; R4.3 and R4.4 are not fixed.
- Dropped the "Faycal" sign-off, which isn't on the fact sheet; the From: header carries the account name.
- Made the voice "we" throughout (the draft mixed "I" and "we").

## Council round 1

council.py ran from 02:13:52Z to 02:15:03Z. openai/gpt-6.3-astra answered both passes: the cut pass applied 8 cuts, and the reader pass left 0 open points. Result: clean. The records are in /srv/lanes/council/XEN-11325-followup-mail/round-1 and /srv/qubes-lab/runs/completion-20261212/COUNCIL/XEN-11325-followup-mail/round-1, with RESPONSES.md in both.

The final text is the cut text with cut 3 reverted. "Can put the legacy ioreq page back in" made QEMU the one that maps the page, while the fact sheet says QEMU triggers it and the page goes back after Xen has freed it. CRITIC_MODEL is GPT 6.3 Astra, now filled in both FACTS.md and the disclosure line. The final mail.txt has sha256 793f36597abba9eacb05656416a768624becab68aed546df245618f89a5f40e6, and FACTS.md ab5fb7c0a1ae1f1407e57813338fa03e452402de1985f146d695e624ef46f0e0.

## Style check

`style-check --kind mail mail.txt`, run again with `--repo xen-project/xen`: 0 failures, 1 warning.

- WARN S6 long_sentence, line 15: the sentence about the 16 Dec report is long because 14 of its 31 words are the quoted report title, and splitting it would push the mail past the brief's limit of 8 sentences.

## Resume (attempt 2, 21 Dec)

skills loaded: none read as files, 2026-12-21T02:55Z, for the same reason as above.

Host and model: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88. The resume session first ran on anthropic/claude-opus-5-5 (11 entries, 02:53:10Z to 02:54:45Z). Then the retry engine moved it to ai-gateway-anthropic/claude-opus-5-5 from 02:54:48Z. Its first tool call ran at 02:55:45Z, so all of the resume's work ran on ai-gateway-anthropic/claude-opus-5-5. Attempt 1's transcript has 18 assistant messages, all anthropic/claude-opus-5-5; the 63 in attempt 1's SUMMARY.md was wrong.

Attempt 1 ended with exit code 143 while watch_review.sh waited for REVIEW.md's first line to start with STATUS. The review lane writes its STATUS to a separate file, so that never happened. No watch_review.sh process was left over, and it wasn't restarted.

### Review gate (step 4)

The two lines read from /srv/qubes-lab/runs/completion-20261212/XEN-RECHECK-20261221-rev/REVIEW.md at 02:57Z:

    VERDICT: changes
    REVIEW ITEM 1: agree

The orchestrator's resume note says the "changes" verdict concerns items 5, 26, 47, 48, 54 and 60, not item 1, and that the review lane's STATUS file reads `done: VERDICT changes, 6 disagreements`. This lane didn't read that file. The ITEM 1 line says agree, so the lane went on to step 5.

### Step 5

- The hashes on aws2 still matched the ones above: mail.txt 793f36597abba9eacb05656416a768624becab68aed546df245618f89a5f40e6, FACTS.md ab5fb7c0a1ae1f1407e57813338fa03e452402de1985f146d695e624ef46f0e0. mail.txt differs from the council's cut-mail.txt only in the reverted cut 3 and the filled-in critic name.
- Copied to the lab host: planned/mail.txt, FACTS.md and the writer's unrevised draft mail.writer.txt (outside planned/). The hashes there match.
- Duplicate check, rerun at 02:57Z with file names and grep -l only: the only JUDGE-QUEUE file that names the 10 Dec Message-ID is still held/XEN-11325-RFC.md, and no item named after this follow-up existed.
- style-check --kind mail, rerun with and without --repo xen-project/xen: 0 FAIL, 1 WARN (the same S6 long_sentence, answered above).
- build_item.py now builds the item only when the ITEM 1 line says agree. Its notes quote that line, give the orchestrator's context for the first line, and record the resume's model route.
- Queued at 03:01Z by an atomic rename: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-11325-followup-mail.json. It is a byte copy of the lane dir's XEN-11325-followup-mail.json, parses as JSON, and its mail_sha256 equals the planned file's sha256.
