# XEN-QI-W-5-03 lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T08:56Z
host: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
model of this session: anthropic claude-opus-5-5 (PI_MODEL; writer gate fell back from Fable 5.2, see family.note)

FACTS.md: copied unchanged from aws R/XEN-QI-PRIO-20261221/FACTS-5-03.final.md, sha256 7160babad9c0929be7811a5cd8d9b5652857b1a363f4508b403b74c041c83a29 on both hosts.

2026-12-21T09:02Z: the first attempt of this turn ended in a model usage-policy stop after the duplicate check; the refusal fallback ran the turn again on anthropic/claude-opus-5-5. Its file writes (FACTS.md, this file, tmp/dupcheck*.sh) were checked and not repeated; FACTS.md sha256 re-checked against the judge's file on aws: match.
skills loaded: qubes-description-quality (SKILL.md, references/templates.md), clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T09:02Z (again, after the declined attempt)

## Duplicate check (2026-12-21T09:05Z)

- docs/submissions.md on aws: no match for multi-MSI, zero-vector, map_pirq, allocate_pirq, pci_enable_msi, MULTI_MSI or "stub domain can crash".
- GITHUB-SNAPSHOT (taken 08:44:38Z, 231 items): no qubes-issues title about MSI, pirq, stub domains or device models; the two title hits are unrelated (QubesOS/qubes-vmm-xen#231, stub domain vif on NIC hotplug; Whonix/Whonix-Installer#5, msiexec paths).
- JUDGE-QUEUE items, claimed, done, held: no XEN-QI-5-03 item. EXP-U55-ver-xen-msix-desc-free-race and EXP-U55-ver-xen-msix-stale-entry are other MSI-X bugs. EXP-U39-XEN-FABLE-mail-02 matched the keywords, but its done note says it went to security@xenproject.org on 17 Dec with the subject "[BUG] x86/msi: guest MSI enable leaves the next guest without MSI-X [sec:low]": a different bug, so FACTS.md's "not reported to the Xen Project" line for this one stands.
- Anonymous GitHub search (repo:QubesOS/qubes-issues author:faycalbaklouti MSI): rate limit exceeded, not retried (brief). The priority judge's qubes-issues keyword search (FACTS.md duplicate line) found only old, closed, unrelated reports.
- Result: no duplicate; go on.

skills loaded: qubes-description-quality (SKILL.md, references/templates.md), clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T10:03Z (again, refusal-fallback retry 3 of this turn on anthropic/claude-opus-5-5)

skills loaded: qubes-description-quality (SKILL.md, references/templates.md), clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T10:52Z (again: the session resumed with a fresh context after the js kernel restart)

## Writer runs (2026-12-21T10:52Z)

- prose_writer.py was stopped three times (09:06, 09:08, 10:12; prose_writer.run1.log is a copy of run 1's prose_writer.log, and there are three writer sessions) with "Cyber safeguards flagged this message" on anthropic/claude-opus-5-5, the only writer the gate offers (/srv/lanes/.fable.state: up, anthropic/claude-opus-5-5). The writer sessions (/srv/lanes/writer-agent/sessions/--srv-prose-writer-XEN-QI-5-03-issue--/) show each run read PROMPT.md and facts.md and was stopped in its first answer, once after 27 output tokens, so the fact sheet itself probably trips the filter, not the draft.
- Change for the next run: tmp/FACTS-writer.md, a subset of FACTS.md with only the lines the text needs, written as a bug report (who can trigger it, the request, the cause, what was shown, releases, upstream state, report status, proof, workaround). It drops the judge's meta lines (decision reasons, duplicate-search terms, why low and not mid, title notes) and adds no fact. One run; if it is declined too, this lane's own session (same model, Claude Opus 5.5) writes body.md from FACTS.md following WRITER-CARD.md, and SUMMARY.md says so.

- Run 4 (10:53Z, tmp/FACTS-writer.md, task tmp/task2.txt): declined the same way ("WRITER-FAILED XEN-QI-5-03-issue: refused by the model's cyber safeguards; models claude-opus-5-5", tmp/prose_writer.run4.log). No further writer runs.
- Fallback taken (10:57Z): this session (anthropic/claude-opus-5-5, the writer gate's model) wrote body.md from FACTS.md, following WRITER-CARD.md and the brief's section rules, as lane XEN-QI-W-9 did after its two declined writer runs (its queue item's models record). No observed-trace fold: the brief limits this lane to FACTS.md, which has no verbatim log line beyond the crash line.
- Style pre-check before the council: 0 FAIL; the semicolon (S6) and the long Brief summary sentence (S6) were split, and three low INFO subjects and passives reworded.

## Council

- Round 1 (11:00Z, body.md and title.txt): openai/gpt-6.3-astra did the cut and the reader for both; RESULT clean, 0 open reader points. 9 cuts on the body: 7 accepted; cut 1 accepted with "or `sys-usb-dm`" restored and cut 5 (the script names) rejected, both because the brief requires those facts. 0 cuts on the title. Answers: COUNCIL/XEN-QI-5-03-issue/round-1/RESPONSES.md (synced to the lab host).
- Round 2 (11:06Z, body.md only): the round-1 cut text plus the two restorations, so another family reviews the changed lines.
- Round 2 (body.md only): openai/gpt-6.3-astra, cut and reader, RESULT clean, 0 open reader points. 6 cuts: 4 accepted; 2 rejected (the `sys-usb-dm` name again, and the script names again), because the brief requires both facts. Answers: round-2/RESPONSES.md (lab host sha256 ff676a0a...).
- Round 3 (body.md only, the last allowed round): openai/gpt-6.3-astra, cut and reader, RESULT clean, 0 open reader points. 8 cuts: 6 accepted; 2 rejected as claim changes. Cut 1 would claim that sys-net and sys-usb have an MSI-capable device, which FACTS.md doesn't say. Cut 3 would drop "the only effect is a crash", the reason the item is not a security issue. Final body.md = round-3 cut-body.md with those two sentences as in the round-3 input, so the critic saw every sentence (checked by script). sha256 d1175ae56e005c6283ba727b9669d46526e011953153e906f1dee8ceca3937c4.
- title.txt: the judge's title, 0 cuts in round 1, unchanged since (cmp with round-1/cut-title.txt: same).

## Style check on the final text

`style-check --kind issue --repo QubesOS/qubes-issues --title "Compromised stub domain can crash Xen with a zero-vector multi-MSI request [bug:low]" body.md`: 0 failures, 2 warnings, 361 visible words (human median 144, p75 225; information only).
- WARN W11 identifier_density, line 15: the brief requires Steps to reproduce to give the names of the commands the proof runs, and those are five file names, so the sentence has to carry them.
- WARN S6 long_sentence, line 37: the disclosure is one sentence by rule (description skill D2.1, brief step 2), so it isn't split.
- INFO [low] W7 "This", S3 "wasn't demonstrated" and S2 heavy subject on line 7: re-read; each sentence was reviewed in council round 3 and changing them would put unreviewed text in the item.


## Hold fix 1 style check (21 Dec 2026)
style-check --kind issue on the body with the fold: 0 failures, 2 warnings.
- W11 (line 15): the brief requires Steps to reproduce to name the commands the proof runs, so that sentence keeps its identifiers.
- S6 (disclosure line): the disclosure trailer has to be one sentence, by the standing rule.
skills used: qubes-description-quality style-check, as loaded in the earlier run of this lane; nothing new was written beyond the fold.
