# Round 1 (plan): answers to every point

Item: rewrite of `advisories/WORKAROUNDS.md` in the audit tracker, base `32f9e19e`. Author: Claude Fable 5.2.
Critics with a valid answer: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The Claude Opus 5.5 critique came back empty (1 byte) and counts as not done.
Result of the round: blocking. The plan was changed as recorded at the end of `PLAN.md`, and the page was written to the changed plan.

Evidence named below: `check.py` and `check-report.json` (preservation and link check), `render_md.py --check`, `phone_tables.py` (table widths in a 390 px browser), `style-check`, and the run log of the undo steps in `proof-for-publish/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/`.

## GPT 6.3 Astra

Blocking

1. Decision 5, choose C for new undo commands; don't treat "restore a saved value" and "remove an override" as the same; say where reversal is impossible. Accepted. Every new undo that has a reversal was run on test qubes on Qubes OS 4.3.2: the original state was recorded, the page's workaround commands were applied, the undo was run, and the same probes were compared with the original state (0A, 4, 8, 9, 10.2, 17.2, 18.1, 21.1, 21.2, 23.2, 24.5). Each Undo part says whether it was run, in its own section. 0A and 4 tell the reader to write the old value down first, and say when a reset to the default is not the same thing. Sections 8 and 21.2 say before the commands that they replace the existing firewall rules. Section 20 says before the commands that the old keyring is destroyed for good, and 25.1 that the qube is removed. One-shot actions say in one line that nothing persists.
2. Decisions 1, 6, 9: limit each update claim. Accepted. "The only complete fixes" is gone. The table "Install the official updates first" has the columns Update, Fixes and Still open (QSB-129: the other two bugs of 0A stay open; QSB-126: 0G and the other Xen items; QSB-127/128: 18.2 and one clipboard case). The 18.2 exception stands in the Undo part of section 2.
3. Decisions 3, 4: unrelated instructions still together. Accepted. Split: 10.1/10.2, 14.1/14.2, 24.5/24.6, 25.2a/25.2b. Parent numbers and anchors are kept.
4. Decision 9: evidence for each corrected claim in the section itself; distinguish reproduction, workaround, patched build and released package. Accepted. Each corrected statement names its record in the same paragraph and says what that record covers (for example 17.3: stand-in programs, no physical token, the screen locker and LightDM untouched; 18.4: the bare-metal record covers the bug and the PR, the manual flush was run in network namespaces; 18.5: under KVM; 20: R4.3 on bare metal, R4.2 only under plain KVM, no `pacman -Syu` in that run). The summary tables that contradicted sections 6 and 18 no longer exist. Sources per correction are in SUMMARY.md.
5. Decisions 2, 8, 10: rendered navigation check. Accepted. `check.py` computes GitHub slugs for the old and the new page and checks that every old slug, the two older aliases and both section 24 slugs are an id in the new page (0 unresolved), that all 76 links from 32 other tracker files resolve (0 unresolved), and that every in-page link resolves (0 unresolved). `render_md.py --check` reports 0 errors. Numbered references in prose ("Step 1 of section 8", "Check 4", "item 4 of the advisory") were read against their targets by hand. The 85 original command blocks are byte-identical and each is still in its original top-level section.

Non-blocking

- 1B, open with the action. Accepted: the first sentence is "Install the three official updates below first." Disclosure link, withdrawn-patch warning and evidence key are kept.
- 2B, lead with symptom and configuration; put historical IDs beside the evidence link. First half accepted. Second half rejected: the two other critics and `style-check` (46 FAILs before) block internal audit IDs anywhere in the visible text. Old links still work through the kept anchors, and the IDs remain in the advisories each section links.
- 3, 4: 0G added; "no tested workaround" said where that is the finding; read-only checks set apart from tests that change the system. Accepted. Each check says "It changes nothing" or what it changes (section 9, Step 1: "This test changes your system").
- 6, fold history, keep conditions that change the decision. Accepted: the stopped/restarting distinction in 9, the false positives in 11, the broken menus in 2 and 18.2 and the model-only results in 21 are visible.
- 7, XSA table only if it fits a phone. Accepted: it became a two-column table, measured at 390 px.
- 8, 10: keep path, numbering, command text; drop the promise that every check is read-only. Accepted: "Each step says where to run its commands ... and whether it changes your system."

## Gemini 4 Neon

Blocking

1. "Only complete fixes" is false; state per bulletin what stays open; show merged non-QSB fixes in their sections. Accepted, as Astra 2. Section 12 gives the 11 December result (8 of the 13 applicable cases pass on 4.3.20, a reply one hour late is still accepted). Section 11 says 2.0.88 fixes the memory bug, 17.1 that `qubes-core-admin#1009` is merged and in 4.3.54, 24.3 that `qubes-core-wg#2` is merged.
2. Audit IDs in opening lines, anchor inventory, duplicate IDs, lab qube name, model names. Accepted. No audit ID, lab qube name or model name is left in the prose (`style-check`: 0 FAIL, was 122). An anchor is emitted only where the slug changed, inside the heading; `check.py` reports 0 duplicate ids, and the inventory is 76 inbound links in 32 files.
3. Undo forced onto irreversible or one-shot actions; untested undo commands under one caveat at the top. Accepted, as Astra 1. `qvm-prefs -D kernelopts` is given only for the case that the value was the default before. Sections 8 and 9 disable the unit, remove the files and restart the qube, and the run showed the tables gone afterwards. GRUB reversals (15.3, 16.1) are described in words and marked untested in place.
4. Sections 10, 14 and 24.5 unsplit; section 21 has two parts. Accepted, as Astra 3.
5. The byte-for-byte rule contradicts the planned changes. Accepted: the invariant covers the original command blocks, link targets and anchors. Removed IDs, added links, restructured tables and new blocks are itemized in SUMMARY.md.
6. Decision 9 misses the clipboard result and several stale items, and blurs four evidence bounds. Accepted for 12, 23.3 (`#239`, our closed `#242`, the maintainer's `#244` and the record for `#243`/`#244`), 0F (`#11330`, `qubes-gui-daemon#191`, bare-metal record), 10 (`#11372`), 3 (`#11317` closed by us, four open PRs), 0A (`#11328` closed by us), the dated repository statements (each now carries "On 14 December 2026"), and the bounds of 17.3, 18.4, 18.5 and 20. Rejected for 18.8 and `Whonix/whonix-firewall#23`: that PR fixes the lockdown after a failed service restart, which is not the `timesync-fail-closed` item of 18.8, and the page has no section for it (SUMMARY.md lists it as a candidate for a new section). The `onion-grater#16` record is cited in 16.2, which 18.8 links.

Non-blocking

- Keep operational caveats visible; "do not" warnings in 6, 18.4, 24.2; cap alerts; strip diary labels; blank lines in folds. Accepted. No GitHub alert blocks are used. Nine short quoted notes remain, none next to another. The words "saturation", "frontier" and "pass" survive only inside link targets.
- Mobile density of the contents table; keep the three opening links; visual checks. Accepted: 2 columns, measured at 390 px; the three links are in paragraph 3.
- Cross-link 16.2 and 18.8; 18.6 points to 10.1; 18.9 is for developers. Accepted.
- Glossary, American English, one flag style. Accepted for the glossary and the spelling. The flag style is rejected for existing commands: the old page's `--unset` and `-D` commands are kept exact, and `qvm-features --help` on 4.3.2 lists them as one option (`--unset, --default, --delete, -D`). New text uses `-D`.
- D0 faults in PLAN.md. Noted. PLAN.md is an internal note; the page itself passes the checker.

## Gemini 4 Carbon

Blocking

1. Audit IDs in first lines; no `style-check` gate. Accepted, as Neon 2. "Nested lab" became "under KVM", the `Models used:` line and `Written with AI assistance.` end the page, bold-label lists and dashes are gone. Gates: `style-check` 0 FAIL, `render_md.py --check` 0 errors.
2. Mechanical freeze too wide. Accepted, as Neon 5.
3. Blanket Undo; irreversible steps; one-shot actions; run the reversals in one batch; mark untested in place. Accepted, except one point. Carbon asks to omit Undo for one-shot actions. The brief asks for the same four parts in every workaround section, and Neon allows one clause. So a one-shot action keeps a one-line Undo part ("There is nothing to undo", with the reason). Sections without any change to the system have no Undo part.
4. Split 10 and 14; give `qubes.StartApp` its own check. Accepted: 10.2 has its own check, workaround, Verify and Undo, and the run confirmed all four on a test template.
5. Operational caveats must stay outside folds. Accepted, as Neon's first non-blocking point.
6. Corrections (a) to (i). Accepted: (a) 12, (b) 18.5 (the sentence "The effect is small" is gone; the live result is stated), (c) 13 (`qubes-core-qubesdb#88`, bare-metal record), (d) 0F, (e) 22 (`tasket/wyng-backup#311`), (f) 23.3 for `#239`, `#242`, `#244` and the record, (g) 24.4 (`/home` already had `nosuid,nodev`; the clean-stop case that still forwards 5 of 5 packets is now stated with its record), (h) links to `#11318` to `#11321` in sections 4 to 7, (i) sections 2, 3, 5, 10, 17.4, 18.4, 18.5, 16.2, and the credit note for the XSAs in 0D, 0E and 18.1. Rejected, each with its reason: `#11379` belongs to another bug (the `usb-proxy` extension on `main` only; its issue text says released R4.3 packages are not affected), so 18.7 doesn't cite it. `mirage/qubes-mirage-firewall#238` has no section on this page (23.3 is `#239`). `Whonix/anon-gw-anonymizer-config#11` concerns local clients of `onion-grater`, which the shipped Qubes-Whonix setup doesn't have (its PR text). `Whonix/whonix-firewall#23`: see Neon 6.
7. No D0 rules in the plan. Accepted: every section opens with the user-visible problem in a main clause, sentences carry at most two identifiers where the content allows it, possessives on identifiers and capitals for emphasis are gone. `style-check` reports 0 FAIL and 2 warnings, both answered in SUMMARY.md.

Non-blocking

- 1B wording, where commands run, phone check of the contents table. Accepted.
- 2B anchors inside headings; check all inbound links. Accepted.
- 0G first under Xen in the contents; 0B, 0C, 24.2 and 18.9 stay short notes. Accepted.
- Alert fatigue; fold patch lineage. Accepted: no alert blocks; lineage paragraphs are short or folded.
- Move the XSA-545 command and the XSA-547 option out of the table. Accepted: both stand below the table.
- Full glossary. Accepted. Class names inside commands and command comments are unchanged.

## What the undo run changed on the page

- Section 4: a named disposable has its own `netvm` value, so `qvm-prefs -D` does not restore it. The page now says to write the value down and set it again.
- Sections 8 and 21.2: `qvm-shutdown` refuses to stop a VPN qube while a qube that uses it runs. The page now says to shut those down first.
- Section 21.2: a new qube has no `/rw/config/qubes-firewall.d`. The page now says to create it.
- Sections 9 and 21.1: an empty directory stays behind after the undo. The page says so.
