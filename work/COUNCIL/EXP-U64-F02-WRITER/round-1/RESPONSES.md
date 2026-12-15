# Responses, council EXP-U64-F02-WRITER round 1 (plan)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Critics with a valid answer: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out after 900 s with no text; it is recorded as not done and nothing is claimed from it. Both valid critics chose option A. PLAN.md was rewritten after this round; the mail and the README were written from the revised plan.

## GPT 6.3 Astra

Blocking

1. QEMU policy rationale omits its condition. Accepted, fixed in PLAN.md ("AI policy"): QEMU's exception for LLM-assisted defect reports still needs a human to review, file and discuss the report, so it does not cover this mail; SeaBIOS has not adopted the policy and publishes none. The mail goes out under the standing rule for verified security issues (normal channel, calm, fully disclosed) and does not claim QEMU allows it.
2. Impact mixes the observed result with the untested hardware assumption. Accepted, fixed in PLAN.md, the mail and the README: the threat model is written as a condition, and the result stands apart ("a payload added without touching the bootblock ran, and all 24 SHA-256 PCRs matched the stock image"), followed by "Real Boot Guard or write-protected flash was not tested". No claim of secret recovery, hardware compromise or a Qubes default setup affected.
3. "CBFS verification plus a working CRTM catches the change" overstates. Accepted, fixed: the B and C runs rewrote the bootblock, so they model a stronger attacker. The limit now rests on the design and on one observed fact: with CBFS verification, cbfstool rewrote the hash anchor inside the bootblock when the file was added (bootblock SHA-256 6dbc3312 to 96dc6a9c in `variants.log`), and the attacker in this model can't write the bootblock. The coreboot CRTM result moves to the README as context and out of the mail.

Non-blocking

1. Channel and precedent. Accepted: A; "Only form SeaBIOS can act on" became "A report avoids submitting a commit we can't sign"; Xen and Linux are marked as analogies.
2. Recipients: list alone or Kevin alone. Partly rejected. Kevin stays (wrote `boot_cbfs()` and `cbfs_run_payload()`, git blame; committer of 16 of the last 20 commits). Stefan Berger stays: he wrote 51 of the 99 commits to `src/tcgbios.c` (git shortlog) and wrote swtpm, which the test used; he hasn't posted to the list since 2021 (archive search), so without a Cc he would likely miss a report about his code. Gemini 4 Neon judged the same pair right. Gerd Hoffmann is left to the list.
3. Subject. Accepted without the tag, changed in form: the list prefixes `[SeaBIOS]` (archive subjects such as "[SeaBIOS] Re: [PATCH] floppy: ..."), so "SeaBIOS runs ..." would repeat the name. Subject: "CBFS payloads run without a TPM measurement".
4. Opening and progression. Accepted: the mail and the README open with the behaviour in plain words; function names come after the evidence.
5. "coreboot's default" and the Qubes context. Accepted. coreboot's `CBFS_VERIFICATION` has no default in `src/lib/Kconfig.cbfs_verification` (b141b70b) and is selected only by two platform options, `VBOOT_GSCVD` and AMD's `PSP_AB_RECOVERY`, so the text says "a build option that is off by default". Qubes OS Anti Evil Maid moves to the README.
6. Implementation advice. Partly accepted. The PCR, event type and hashed bytes are left to the maintainers. The mail keeps one sentence on what a fix has to do and where it could go, because a report that says what the fix must achieve is the form Xen's maintainers asked for and lets a maintainer act without a round trip.
7. Evidence and controls. Accepted: the romstage control is reported as PCRs 2 and 10; the mail says only that the event lists are identical; the README says that SeaBIOS's log doesn't replay PCR 2 on either boot, because SeaBIOS replaces the log coreboot wrote (SeaBIOS change 96058).
8. Proof README. Accepted: tables, folds, versions, limits and file list kept; stock SeaBIOS rows apart from modified coreboot rows; the unrepeated unseal run and the prototype fix left out; one folder name, `seabios__cbfs-payload-unmeasured`.
9. Voice and disclosure. Accepted: test actions are impersonal; the no-patch paragraph says that models run the audit; the two disclosure lines come from the lane and council records.

## Gemini 4 Neon

Blocking

1. QEMU policy misstated. Accepted, same fix as GPT blocking 1.
2. Fix owner and timing. Accepted in substance: the mail suggests `cbfs_run_payload()`, the loader that reads the CBFS file, measuring before it loads the segments, as option ROMs are measured where they are loaded. One fact differs: `boot_cbfs()` is the only caller of `cbfs_run_payload()` (`src/boot.c:952`; `src/util.h:111` is the declaration), so no other caller is missed. Hashed range, event type and PCR stay open.
3. Qubes context in an upstream mail, reproducer facts missing. Accepted: Qubes OS Anti Evil Maid goes to the README's first paragraph; the mail carries the commits, the build and emulator setup, the clean return to SeaBIOS, the identical coreboot file hashes, the 17 identical log entries and the romstage control (PCRs 2 and 10).
4. README opening and model line. Accepted: the README's first paragraph carries the point and all four grounds; the `Models used:` line lists finding, verification, text and review with the models from the records; the prose names no models or internal terms.

Non-blocking

1. Subject without the tag, active voice. Accepted (see GPT non-blocking 3).
2. Cc pair, Kevin's address, "commits every patch". Accepted: `Kevin O'Connor <kevin@koconnor.net>` from git log; wording now "commits nearly all recent patches" (Gerd Hoffmann committed 4 of the last 20).
3. Subscription hygiene. Accepted as a note for the sender in the queue item (this lane has no mail access): subscribe the sending address through the list's normal sign-up, turn regular delivery off, and never get around a CAPTCHA.
4. Boot Guard measured mode. Accepted: "a bootblock that hardware protects or measures (Boot Guard, or a write-protected range)"; the limit reads "a bootblock that nothing protects or measures".
5. First-person voice. Accepted (see GPT non-blocking 9).
6. Word target and unwrapped lines. Accepted: the target is gone; indented command and log lines and `PROOF_URL` stay on one line.
7. Folder name, bootblock rows, scrubbing. Accepted: one folder name; all nine boots are published and the README explains the bootblock rows; host names, internal paths and lane IDs were scrubbed from logs and scripts, and the `img/u64ver` and `[U64-VER]` lines stay verbatim.
8. Identifier density. Accepted: sentence 1 names no code; at most two names per sentence.
9. D0 faults in PLAN.md. Accepted: PLAN.md was rewritten with short sentences, at most one parenthetical each and no chained possessives.
