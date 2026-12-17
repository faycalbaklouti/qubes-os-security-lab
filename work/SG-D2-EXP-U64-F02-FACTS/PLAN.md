# PLAN: SeaBIOS bug report for EXP-U64-F02 (no patch)

## Problem

When SeaBIOS runs as the coreboot payload, it boots CBFS payloads (files named `img/...`) without measuring them into the TPM. Boot sectors, CD-ROM images and option ROMs are measured before they run. So an attacker who can write the flash but not a protected bootblock can run code before the OS that no PCR reflects. Verified in QEMU with swtpm on current master; rated `sec:low`.

## Reader

Kevin O'Connor wrote `cbfs_run_payload()` and `boot_cbfs()` and commits nearly every patch. Stefan Berger wrote most of `src/tcgbios.c`. They need what goes wrong and when, the security grounds, what a fix has to do and where, and how to check it. They don't need Qubes OS explained.

## Options

A. A new plain-text thread on <email>: a bug report in words, no patch. Cc Kevin O'Connor and Stefan Berger, and link the published proof page.
B. The same mail with an `[RFC PATCH]` that has no Signed-off-by.
C. A private mail to Kevin O'Connor.
D. A change on review.coreboot.org (Gerrit).

## Trade-offs

- A uses the only channel SeaBIOS documents (`docs/Mailinglist.md`: the list, and posting needs a subscription). It leaves the change to a maintainer. The cost is the subscription step before sending.
- B: `docs/Contributing.md` requires a real-name Signed-off-by, which we can't give. Kevin also said he isn't comfortable with changes a tool creates (below). Rejected.
- C: SeaBIOS publishes no security contact. Our research is public with no embargo, and a private mail hides the report from others who might fix it. Rejected.
- D: needs an account and a signed-off change. Rejected.

## Maintainers' preference, with evidence

- `docs/Mailinglist.md`: the list is the place for questions, and "It is necessary to subscribe to the list in order to send emails".
- `docs/Contributing.md`: commits need a real-name Signed-off-by, "sorry, no pseudonyms or anonymous contributions".
- Kevin O'Connor on the list, 16 Nov 2026 (thread "My SeaBIOS patches were written with AI assistance"): "The SeaBIOS project does not have a stated policy for the use of AI tools", and "if a tool is creating a change and a person is just a proxy between the maintainers and that tool then I'm not comfortable with that." A report in words with a plain disclosure fits this. A tool-written patch doesn't.
- Human bug reports on the list are short: the symptom first, the few lines that show it, then a question or the bisect result (the three examples given to the writer).

## Text decisions

- Order: the behaviour in plain words, with the four security grounds in the first paragraph; the limits; where the code is and what a fix has to do; how to check it, with a two-row result table and the proof link; why there is no patch; the disclosure sentence.
- Leave out: Qubes OS and Anti Evil Maid, the coreboot CRTM bug, SeaBIOS change 96058 (event log), the first run, the unpublished prototype, the choice of PCR, internal run names, and the probe's serial line (it carries an internal audit ID).
- Claims: only what the proof README or the advisory it links says. Keep the wording the earlier critics settled: "all 24 SHA-256 PCRs matched", nothing about attestation or unsealing results, "cbfstool rewrote the bootblock in these tests", and the fix in `cbfs_run_payload()` before the jump.
- Subject: `CBFS payloads run without a TPM measurement [sec:low]`. The list adds `[SeaBIOS]` itself. The tag is our title suffix (precedent: the EXP-U35-F07-MAIL subject), and style-check fails a title without it.
- Disclosure: one last sentence naming the model of each step and saying that no person re-ran the steps (the wording of qubes-issues#11320 and #11321).

## Recipients

- To: <email>.
- Cc: Kevin O'Connor <email> (git log: 25 of 28 commits to `src/fw/coreboot.c`, 44 to `src/tcgbios.c`, 19 of the commits since 2024).
- Cc: Stefan Berger <email> (51 commits to `src/tcgbios.c`; the address of his latest commits).
- Gerd Hoffmann is left to the list.

## Process

The brief asks for one cut-only council round on the mail (`--kind mail`), then style-check `--kind mail`, then the queue item. The options above were already critiqued in `COUNCIL/EXP-U64-F02-WRITER/round-1` (GPT 6.3 Astra and Gemini 4 Neon; both chose A), and this plan keeps the points that round accepted.

## Choice

A.
