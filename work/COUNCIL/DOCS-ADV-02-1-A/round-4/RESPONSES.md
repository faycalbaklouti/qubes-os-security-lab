# Round 4 answers, part A (pages 01 to 11), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon, C = Gemini 4 Carbon; B = blocking, NB = non-blocking. A first run of round 4 on all 22 pages (item DOCS-ADV-02-1) ended `incomplete` (all three critics hit the 900 s limit), so round 4 ran in two halves.

## Points raised by several critics

- Fable 5.1 missing from the text credits (G-B15, N-B9, C-B3): fixed. Every page that embeds the shared control-flow text now ends "text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5" (01 to 08, 10, 11). Page 09 embeds no shared block (its control-flow text is its own, which Fable 5.1 did not edit), so its text credit stays; it now names GPT 6.2 Astra among the reviewers, because the page cites that model's cross-component review (verification/adversarial-review/06-master-adversarial-synthesis.md lists it). Rejected sub-point (C): a "patch by" step. The patches were written in other lanes and their records name their authors; this lane has no reliable per-patch model record, and the line describes the page.
- `[sec:...]` tags read as upstream labels (N-B2, C-B4): fixed on 02 (lead and table), 03 (lead, table, two report sentences) and 07 (lead and table): "This audit reports ... tagged ..." with the maintainer status (no answer on #1032, #11408, anaconda-addon#30; #11398 without a `security` label on 15 Dec, snapshot).
- The Whonix pair on page 03 (G-B3, N-B3, C-B2): fixed. "whonix-workstation-18 is a template and whonix-workstation-18-dvm its disposable template, an app qube", run with qubes of the same kinds and name lengths (proofs/t6-live__mgmt-salt-disp-mgmt-name-collision, paragraphs 2-3).
- Page 08 item 1 (G-B11, N-B6, C-B7): fixed. Heading "Writes to a shared USB debug controller can land at the wrong register"; boot options `console=xhci` and `dbgp=xhci` with `share=yes`, documented as debug-only; the boot test is "a minimal test dom0 and an HVM test domain using an emulated USB3 debug controller"; Intel VMX wrote at offset 0 and the protected registers kept their values, AMD SVM crashed; the overwrite of a protected start is marked as source reading. Table row changed to match.
- Page 11 upstream row and the `nan` attribution (G-B14, N-B7, N-B8, C-B1): fixed. Upstream row: "Pull request #250 covers the "not a number" item. The two patches of this repository were not sent." The item now separates the terminal crash on `nan` from the line of spaces that made the GUI feed report failure, introduces the two templates, and says the run used `vmupdate` modules from built packages through `PYTHONPATH`, with a test hook, and no updater GUI or real update (proofs/QubesOS__qubes-core-admin-linux__250).

## GPT 6.3 Astra

- G-B1 (01, ping direction and backport): fixed: the stale preload sent 3 pings and got 3 replies with stock 4.3.53; with a backport of #1015 to the 4.3 branch the replacement got none (proof table row "qvm-run --dispvm=<template> ping (3 sent)").
- G-B2 (02, #1010 note attributed to the wrong proof): fixed; it now cites the earlier tag-protection proof and says the revised #1032 proof doesn't test that combination.
- G-B3: see above.
- G-B4 (03, shared check coverage): fixed in the shared lane-15 sentence ("The fold lists the components it covered. Findings in other components were not part of it.") and a page note: "On this page the check covered the qubesctl Salt code only."
- G-B5 (05, label date): the label was re-read through the anonymous API on 15 Dec (open; P: default, needs diagnosis, C: networking, affects-4.3). No change needed.
- G-B6 (06, Part 1 stated as observed): fixed in title (old anchor kept inline), lead, explanation, impact row ("Inferred from the installed calculation and the source, not observed: ... would ..."), and recovery ("should ... This was not tested.").
- G-B7 (06, error answer vs #88): fixed; Verified fix separates the repository patch from #88 and states the #88 result: dom0 refused writes at the quota while qubesdb-write in the qube still reported success and the qube kept all 40,000 entries.
- G-B8 (07, vault prompt): fixed; the lead says the vault must accept requests from that client (it asks the user, then allows the client for 5 minutes) and that the live test approved both clients beforehand (proof: "The backend's 5-minute prompt was pre-accepted").
- G-B9 (07, forged email): fixed: "A signature that the attacker makes with that key can then look like it comes from a trusted signer in another qube. The test showed the change of the trust level, not a forged signature passing verification."
- G-B10 (07, 2.4.5/2.4.7 sourced to the wrong file): fixed; the sentence links proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/tracker-correction.md, which records the runs "by the judge with GnuPG 2.4.5 and 2.4.7".
- G-B11: see above. G-B12 (08 item 7 heading): fixed ("Two array lookups in Xen lack protection against speculative execution").
- G-B13 (10, "No qube can trigger any of these"): fixed in lead and table; a guest can trigger the PCI write-back bug of its helper domain, affecting only its own device; a new section describes that bug from proofs/t6-live__stubdom-xen-pt-patch0005 (memory decoding on, 4-byte write, 1- and 2-byte read-back).
- G-B14, G-B15: see above.
- G-NB (01 S2, 02 wording, 03 Devices Widget and tested `main`, 04 lead and terms, 05 crash wording, 06 check order, 07 hardened builds and sops arms, 08 report IDs and "4.20", 09 merge, 10 pronouns, 11 terms, shared folds): fixed 01 lead, 02 "list all qubes and create one" and the read-only check first, 03 "Devices Widget" and "The tested main revision failed", 04 lead order, "interface qube" and the possessives, 05 crash sentence ("stay in place only when the service dies unexpectedly"), 06 check order (memory manager first) and the page-18 pointer, 07 "On the hardened Fedora builds tested", 08 "with the report IDs where they exist" and "According to the audit, upstream Xen fixed this in 4.20", 11 terms; shared lane-09 "structurally absent" replaced. Kept: 09's two sections (they answer different questions and keep their anchors); 10's pronouns (each has a nearby noun).

## Gemini 4 Neon

- N-B1 (01 ping): fixed, see G-B1. N-B2, N-B3: see above.
- N-B4 (07 Technical details): fixed: "Line numbers refer to the audited commit 36bffc2", past tense for the header bug, fixed in 2.0.88.
- N-B5 (07 sops arms and the two patches): fixed: the direct-call failure names 2.0.87, upstream 2.0.89 and the patched build, "Through the wrapper sops works with all three"; Verified fix says the live test used a single-commit form of the --trusted-key change on 2.0.89 (tree 507bee8, the patch in the proof folder) and did not test the --trust-model limit of the two-commit patch.
- N-B6, N-B7, N-B8, N-B9: see above.
- N-NB: 02 #1010 link and signature wording: fixed (all four pull requests' commits were shown as verified on 15 Dec, anonymous API `commit.verification`). Legacy GUI-qube wording on 01, 04, 11: fixed. Bare "Qubes": 23 occurrences of "Qubes 4.x"/"Qubes R4.x" in prose became "Qubes OS ..." (code blocks and headings untouched), and the sentences the critique quotes were fixed where "Qubes" meant the OS (04, 05 "In Qubes OS", 09) or the qubes (05 "The qubes behind it", 11 "Calls between qubes"). 03 tense: fixed. 04/05 possessives: fixed. 05 crash wording: fixed. 05 first person: the discussion table and the correction now name this audit. 06/07 section openers: narrowed. 06 #88 vs commits 7/8 and 8/8: fixed (see G-B7). 09 duplicate verb and table semicolon: fixed; the two v4.3.21 mentions answer different questions and stay. 10 the 0005 item: added; semicolon in the shared fold: split; "This page does not claim": reworded. W11 in fix sections: kept as answered in round 3 (identifiers a maintainer must find or type).

## Gemini 4 Carbon

- C-B1, C-B2, C-B3, C-B4: see above.
- C-B5 (02 #1010 note and Fix mapping): fixed; the note cites the tag-protection proof, and Fix adds "Upstream, this audit split that work into pull requests: #1032 lets only dom0 change the backup-restore-* tags, #1010 skips protected tags in tag-created-vm-with, and #543 drops the restore-only tags in the client" (snapshot commit headlines). 11317a does cover the backup-restore-* tags (patches/verified/core-python/README.md row 11317a), so the base sentence stays.
- C-B6 (06 Part 2 fix section ignores #88): fixed, see G-B7; "In this repository, the Part 2 limit commits ... have no verified successor."
- C-B7: see above.
- C-NB: 01 "upstream fix" in the table: fixed ("pull request #1015 backported to 4.3.53"); 01 heavy subjects: fixed in the lead; 03 synthetic device entry and backport: fixed; 04/11 GUI-qube wording: fixed; bare "Qubes 4.3": fixed (see N-NB); first person: fixed on 04, 05, 07, 09, 11; 07 sops and Technical details: fixed; 09 verb: fixed; 10 0005 item and its precondition: added; W11 and long sentences in fix sections: kept, as above.

## Checks after the revision

All 22 pages: fact check OK (page 18 keeps its corrected anchor), no old anchor lost, render check 0 errors, style check 0 FAIL.
