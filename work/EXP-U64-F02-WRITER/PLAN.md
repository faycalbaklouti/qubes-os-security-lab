# PLAN: report that SeaBIOS runs CBFS payloads without measuring them

## Problem

SeaBIOS runs payloads stored in CBFS (the `img/*` files picked from the boot menu or listed in `bootorder`) without measuring them into the TPM. It measures boot sectors, CD-ROM boot images and option ROMs before they run.

Kind and priority: `sec:low` (verifier). The threat model is conditional. An attacker who can write the flash chip outside a bootblock that hardware protects or measures (Boot Guard, or a write-protected range) adds a payload and a `bootorder` entry for it. If coreboot is built with TPM measured boot and without CBFS verification (a build option that is off by default), the payload runs before the OS. The boundary is measured boot, which should record all code that runs before the OS. What was shown is narrower: on QEMU with swtpm, a payload added without touching the bootblock ran, and all 24 SHA-256 PCRs matched the stock image (coreboot main `b141b70b`, SeaBIOS master `28aa4634`). Real Boot Guard or write-protected flash was not tested. Low because the combination is narrow; a bootblock that nothing protects or measures gives the attacker nothing new; and with CBFS verification, adding a file means rewriting the hash anchor inside the bootblock, which this attacker can't do.

## Channel options

| Option | For | Against |
|---|---|---|
| A. Bug report in words to seabios@seabios.org: what breaks and for whom, the reproducer, where the code is, what a fix has to do, proof link | A report avoids submitting a commit we can't sign; maintainers write the few lines themselves | They must write the fix; QEMU's AI policy would not allow a report filed without a human |
| B. `[RFC PATCH]` without Signed-off-by, asking a maintainer to take it over | Gives code to copy | Can't be committed: docs/Contributing.md asks for a real-name Signed-off-by, "sorry, no pseudonyms or anonymous contributions"; more to review; adds AI-written code a maintainer would have to vouch for |
| C. Keep it in the tracker only | No load on anyone | Leaves a verified measured-boot gap unreported; the list is the only SeaBIOS channel |
| D. Report it to coreboot (Gerrit, or on change 77356) | coreboot owns its measured boot policy | Wrong owner: coreboot never sees files SeaBIOS reads itself; 77356 measures a fixed list of names, so a file added under a new name stays unmeasured |

Evidence for the maintainers' preference. SeaBIOS takes patches only with a real-name Signed-off-by (docs/Contributing.md). Its list is "For questions and general information about SeaBIOS" (docs/Mailinglist.md). Kevin O'Connor answers questions about this code there, for example on "What do I pass to cbfs_run_payload() after finding the payload with romfile_find()?". The closest statement on our constraint comes from Xen, not SeaBIOS: Stefano Stabellini asked for "Bug reports without a patch, ideally with a short description and a reproducer" (xen-devel, 15 Dec). Linux answered our anonymous RFC series with "Again, no, please stop." (13 Dec). Both are analogies only.

AI policy. docs/Contributing.md points to QEMU for the patch process and has no AI policy of its own. QEMU's policy (docs/devel/llm-usage) says issue descriptions must be written by humans. Its exception for defects found with LLM-assisted tooling still needs a human to review, file and discuss the report, so it does not cover this mail. SeaBIOS has not adopted that policy. The mail goes out under our standing rule that a verified security issue is sent through the project's normal channel, calmly and fully disclosed. It says before the trailer that models found, tested and wrote it, and it claims nothing a person did.

## Text decisions (mail)

- Recipients: To `seabios@seabios.org`; Cc Kevin O'Connor `<kevin@koconnor.net>` (wrote `boot_cbfs()` and `cbfs_run_payload()`, commits nearly all recent patches) and Stefan Berger `<stefanb@linux.ibm.com>` (51 of the 99 commits to `src/tcgbios.c`, author of swtpm, which the test used; no list post since 2021, so he'd likely miss the report without a Cc). New thread. The sending address must be subscribed first, with list delivery off.
- Subject: `CBFS payloads run without a TPM measurement`. No `[sec:low]` tag: that tag labels GitHub issues and PRs, the list has no labels, and none of our earlier list mails carried one. The list adds `[SeaBIOS]` itself, so the subject doesn't start with "SeaBIOS".
- Order: the point in plain words; the security grounds, written as a conditional threat model; what the test showed, kept apart, with the one hardware limit; two limits (unprotected bootblock, CBFS verification); where in the code, at most two names per sentence; the reproducer (versions, three commands, three serial lines, the PCR result, the romstage control with PCRs 2 and 10); what a fix has to do; why there is no patch; `PROOF_URL`; `Models used:`; `Written with AI assistance.`
- The fix in words: measure the payload before any of its code runs, as boot sectors are measured; `cbfs_run_payload()` could do it before it loads the segments, since it already reads the CBFS file. PCR, event type and hashed bytes are left to the maintainers.
- Left out of the mail: Qubes OS Anti Evil Maid (it goes in the README's first paragraph), the coreboot CRTM bug and the runs with CBFS verification (README only, as context).
- Voice: no `I` for test actions, since models ran them; plain present tense; no rating words. Plain text wrapped at 72, except the indented command and log lines and `PROOF_URL`. Length is information only.

## Text decisions (proof README)

Fresh README in `proof-for-publish/seabios__cbfs-payload-unmeasured/` (the only folder name; the verifier's folder is not published). Title with `[sec:low]`. The first paragraph carries the point and all four grounds (attacker, what they control, the measured-boot boundary, what was shown). Then: who is affected and the limits (Qubes OS default Anti Evil Maid is not affected); where the bug is; the test setup table, with KSM state; the result table, with the stock SeaBIOS rows apart from the modified coreboot rows; verbatim serial lines, PCR lists, event log and file hashes in folds; the event-log replay note (SeaBIOS change 96058); what a fix needs; what was not tested, with no model names or internal terms; the file list, explaining the bootblock rows; the `Models used:` line with finding, verification, text and review. Evidence: all nine boots of the verifier, scrubbed of host names, paths and lane IDs; the `img/u64ver` and `[U64-VER]` lines stay verbatim. The finder's Anti Evil Maid unseal run and its prototype SeaBIOS change are left out: neither was repeated.

## Choice

Option A, chosen in council round 1 by both valid critics (GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out). Round 1 also changed the rationale for the AI policy, the separation of threat model and result, the CBFS verification limit, the subject, the voice, the place of the fix and of the Qubes context; every point is answered in `round-1/RESPONSES.md`.
