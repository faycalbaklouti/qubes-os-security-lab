# EXP-U64-F02-WRITER lane notes

Writer: Claude Opus 5.5 (PI_MODEL claude-opus-5-5, provider anthropic; the session fell back to ai-gateway-anthropic/claude-opus-5-5 several times, same model). The writer gate mapped the lane's configured anthropic/claude-fable-5-2 to anthropic/claude-opus-5-5 at 2026-12-15T11:54:51Z (err.log).
Lane host: lanes4 (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330). Lab host aws: hostname <lab-host>, boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725. Transcripts read on aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T13:41:21Z
guide read: qubes-seabios (the Qubes RPM packaging repository; there is no guide for upstream SeaBIOS, so upstream norms come from SeaBIOS docs/Contributing.md, docs/Mailinglist.md, git history and the list archive) 2026-12-15T13:41:21Z

## Model record (counted 2026-12-15T13:41:21Z)
- Finder EXP-U64 (aws2:/srv/lanes/EXP-U64/out.jsonl): 738 assistant events, all ai-gateway/gemini/gemini-4-neon.
- Verifier EXP-U64-ver: attempt-1/out.jsonl 171 anthropic/claude-opus-5-5 + 27 ai-gateway-anthropic/claude-opus-5-5 assistant events; out.jsonl 216 anthropic/claude-opus-5-5 + 135 ai-gateway-anthropic/claude-opus-5-5 + 12 openai/gpt-6.3-astra. The 12 GPT 6.3 Astra events are four turns (assistant messages 268-279, each message_start/message_end/turn_end), every one ended with stopReason=error "This content was flagged for possible cybersecurity risk" and no text or tool call. So the verification was done by Claude Opus 5.5 alone; the verifier's SUMMARY.md says "No other family ran a turn", which is right for turns that produced anything. (My counts differ from the verifier's logs/M1-model-mix.txt because I count message events, not turns; the model mix is the same.)
- Texts here (PLAN.md, the mail, the proof README, RESPONSES.md, the queue item): Claude Opus 5.5.

## Duplicate check (2026-12-15T13:41:21Z)
- SeaBIOS git (https://review.coreboot.org/seabios.git, cloned here): master is 28aa46349b97 (2026-10-22), the commit the verifier tested; no later commit. No commit in the history of src/boot.c, src/fw/coreboot.c or src/tcgbios.c measures CBFS payloads; git log --grep measure/tcg/tpm finds nothing about payloads.
- SeaBIOS list archive (Hyperkitty search, mail.coreboot.org): "measure payload", "payload measurement", "cbfs tpm", "tcgbios cbfs", "cbfs_run_payload", "measured boot coreboot", "unmeasured", "boot_cbfs": no report of this. Dec 2026 has one thread ("[PATCH] pci: map ethernet nics below 4G."), unrelated.
- SeaBIOS Gerrit (project seabios): one open change, 96058 "tcgbios: preserve inherited TPM2 event log under coreboot" (David Hendricks, 2026-10-06): related area, not this bug.
- coreboot Gerrit 77356 "security/tpm/crtm: Add measure additional CBFS files" (NEW since 2023): coreboot would measure a configured list of file names; not a fix for files added under new names; not a report of this bug.
- Tracker (/srv/qubes-lab/tracker at dc221b98): docs/submissions.md has no seabios/coreboot/cbfs/tcgbios line; other mentions of SeaBIOS are lab environment descriptions.
- JUDGE-QUEUE items/claimed/done/held/held-archive/held-released/prejudge/verdicts: only EXP-U64-ver-seabios-cbfs-payload-mail (items/ and held/), which this lane supersedes.

## Upstream norms found
- docs/Contributing.md: patches go to the mailing list; "commits must contain a "Signed-off-by" line using your real name (sorry, no pseudonyms or anonymous contributions)"; the process follows QEMU's.
- docs/Mailinglist.md: the list is "For questions and general information about SeaBIOS"; "It is necessary to subscribe to the list in order to send emails".
- QEMU's LLM policy (https://www.qemu.org/docs/master/devel/llm-usage.html, fetched 15 Dec): cover letters, commit messages and issue texts must be written by humans, with an exception for defects found with LLM-assisted tooling (a human must review, create and communicate). SeaBIOS has not adopted this policy; Contributing.md borrows QEMU's patch mechanics only.
- Authors: Kevin O'Connor wrote boot_cbfs() and cbfs_run_payload() (git blame) and commits every recent patch; Stefan Berger <stefanb@linux.ibm.com> wrote most of src/tcgbios.c (46+5 of 99 commits), last in 2021; no post to the SeaBIOS list since 2021 (archive search). Kevin committed 16 of the last 20 commits, Gerd Hoffmann 4.
- coreboot b141b70b: CONFIG_CBFS_VERIFICATION has no default (src/lib/Kconfig.cbfs_verification) and is selected only by VBOOT_GSCVD and AMD PSP_AB_RECOVERY; TPM_MEASURED_BOOT is default n. Build A had TPM_MEASURED_BOOT=y and CBFS_VERIFICATION unset.
- SeaBIOS: cbfs_run_payload() has one caller, boot_cbfs() (src/boot.c:952). The list prefixes subjects with [SeaBIOS].
