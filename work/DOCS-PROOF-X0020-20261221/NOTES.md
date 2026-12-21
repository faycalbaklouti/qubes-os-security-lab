# DOCS-PROOF-X0020-20261221 lane notes

skills loaded: clear-human-communication, qubes-description-quality, qubes-code-quality (+ references/repos/xen.md), qubes-submission-council 2026-12-21T10:47Z
writer: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 -> Opus 5.5, family.note 2026-12-21T10:42:42Z)
host: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
base: tracker clone of ssh://aws/srv/qubes-lab/tracker at 6395a7678ea9f858fbbacefe4b89eefb7089a2fe (2026-12-21T10:11:32Z); GitHub main at 5b54687a3200 (10:58Z) has 2 more commits (ops sync, work mirror), none under proofs/xenproject__xen__*

## Facts checked (2026-12-21 ~10:50-11:10Z)
- work/XL-003/ has no PAE run logs at any commit: `.gitignore` line 14 `*.log` (only `proofs/**/*.log` re-included); `.console`/`.stream`/`.xl-dmesg` are not in work_mirror.py's TEXT list. So the logs go into the proof folder.
- work/XL-003/LAB.md at 5d6126390 = lab LAB.md except 3 heading lines (`## LAB ...` -> `LAB ...`, a later Gemini 4 Neon format-only run, out.jsonl 12 msgs); at GitHub main 5b54687a3 it matches the lab copy.
- Upstream (git ls-remote xenbits, 21 Dec ~11:00Z): staging 28bd01fa26a3 (moved since the judge's 4d908c5ec815; 4 new commits, none in the walker), master 4d908c5ec815, stable-4.19 f671f965a517, stable-4.20 fd2ecf4e2b7b, stable-4.21 5304bfb1577b, stable-4.22 59e7e3917930. guest_pt.h at all of them: GUEST_L3_PAGETABLE_ENTRIES 4 and `guest_l3_table_offset(a) l3_table_offset(a)`; guest_walk.c unbounded read at 225 (stable) / 229 (staging).
- qubes-vmm-xen (lab clone fetched 10:30Z): main 9b0525df4bcc, release4.3 60777e871b5a; no patch mentions guest_l3_table_offset or guest_walk. QubesOS/xen dev-qubes clone: macro at guest_pt.h:174 unchanged.
- xenbits gitweb is behind a bot challenge: not used (git smart HTTP used instead).
- Duplicates: no proof page, advisory, docs/submissions.md row, JUDGE-QUEUE item or GITHUB-SNAPSHOT item (taken 10:52Z) for this finding.
- Logs: all four PAE runs (smoke on boot 1, run1, run2, run3) print the same 5 arm lines; header `dom0_ksm_run=0` in each; boot_ids 722eb38e (smoke, run1), 4b2211e3 (run2), 0acc5d7b (run3).
- Model mix from transcripts on aws2 (assistant message_end): XF44-0020 Gemini 4 Neon 38; XV-002 Opus 57 -> Neon 58 -> Carbon 8; XV-002B Opus 127; XL-003 Opus 97 + ai-gateway-anthropic Opus 14, Neon 23, Carbon 8 (Neon/Carbon msgs 20-39 of attempt-3 read inputs/sources and closed "Plan smallest test per lead"; out.jsonl = later Neon format fix of LAB.md headings); triage Opus 13 + 15 -> Neon 21; triage review Neon 29; judge Opus 65.

## Decisions
- Slug: proofs/xenproject__xen__pae-pdpt-page-overrun (pattern of gnttab-cache-flush-page-overrun).
- Publish the 4 PAE logs (not the serial log: SSH host-key fingerprints and a LUKS UUID; not lab-boot-1.log: private host name). Scrub in the published copies only: `xl003-` -> ``, `/root/xl003/` -> `/root/test/`, `XL-003 X44-0020-01 / V-002-01: ` -> ``. Fold lines are quoted from the published copies.
- Lab record linked once at a fixed commit for setup facts (banner debug=n, KSM on the KVM host, CPU, normal use).
- Brief beats the fact sheet's "test program and its dom0 script go on the proof page": no reproduction code on the page.
