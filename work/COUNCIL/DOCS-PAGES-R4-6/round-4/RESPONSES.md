# DOCS-PAGES-R4-6 round 4: responses

Writer of the changes: Claude Opus 5.5 (writer gate of 15 Dec; Fable 5.2 and Fable 5.1 unavailable). Every point was checked against the page and the source it names before the change. All changes are in the combined docs.patch.

Valid critique: GPT 6.3 Astra, 4 blocking and 5 non-blocking points. Gemini 4 Neon and Gemini 4 Carbon timed out.

## Blocking

1. Devuan "Am I affected?" and "Verify after hardening" checks. Accepted. On this host `passwd -S root user` exits 2 with a usage error and `findmnt -no OPTIONS / /home` exits 1 with no output, while the one-argument forms work. These lines were in base blocks. Fixed: one command per account and per mount point, with the same comments. This is the one change inside those base blocks.
2. Devuan "A clean stop leaks the same way on upstream Linux templates". Accepted. Advisory 05 was corrected on 14 December: for upstream it is a mismatch with the documentation, not a leak. Fixed: the clean-stop row says "passed", and the sentence says that upstream templates also keep forwarding after a clean stop, which advisory 05 calls a documentation mismatch. The measured counts are unchanged.
3. "users only need to install updates" on the live-chain and m401 pages. Accepted. Advisories 01 and 06 say "install the update, then restart dom0". Fixed on both pages.
4. `h10-lab` in prose. Partly accepted. The result sentence now says "the test qube". In the setup the name stays, because the runner and the recorded command use a qube of that name: "a dedicated app qube, which the scripts call `h10-lab`". The command block is unchanged.

## Non-blocking

1. Devuan lead. Accepted: "The audit found no unexplained additions in this community template." The repository names stay in the title, which is the base title.
2. trace42 spelling and heading. Accepted: "colored" and "color", and the heading "Set up the test qube, run the binary, and remove the qube" (old anchor kept).
3. trace43. Accepted: "with the eight kinds of lab help listed below", the repeated introduction is removed, and the patch is named by its linked file and date. The revision it carries is described in one sentence.
4. trace44. Accepted: "The run also compared two proposed follow-up patch sets with the unmodified 4.3.4", and the heading now says what the check covered: "The six checked packages matched their installed versions before and after".
5. m401. Accepted: the retracted statement is dated 2 December, "the machine ID of the test qube", and the heading "License, and why there is no automatic runner".
