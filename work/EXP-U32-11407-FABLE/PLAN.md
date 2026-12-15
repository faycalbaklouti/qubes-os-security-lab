# Plan: in-place rewrite of the body of QubesOS/qubes-issues#11407

## Problem
Our open issue #11407 (no comments yet) says the initramfs boots a `qubes_dom0` VG from a second internal disk, frames the attacker as someone who can write that disk or has brief physical access, claims Anti Evil Maid doesn't help, and says USB disks don't work. Since then a PCI SD card reader route was shown live, an independent check found the AEM claim wrong by source and the attacker scope wider (a compromised qube with an attached card crosses into dom0), and #255 is being revised for no-hostonly images; the edit lands with that revision, not before 2026-12-14T20:46Z.

## Facts and where they go (V visible, F fold, P proof folder, X dropped); sources in FACTS.md
- V: the effect, attacker as subject (a malicious qube with an attached card or disk; brief physical access as the second case), boundary (qube to dom0 PID 1 with the LUKS volume unlocked), preconditions and how common, what was shown and on what.
- V: cause in two sentences (devices file not in the initramfs); AEM corrected (should stop it, by source, not tested); workaround (3 commands); fix pointer (#255 covers hostonly, the revision no-hostonly); record links.
- V: one example, the 4 decisive serial-console lines of the stock SD run in Actual behavior.
- F: one `<details>` with the stock and the #255 SD boot excerpts and the initramfs module list before and after the kernel update.
- P: the second independent run (empty slot during the rebuild, no-hostonly image), the qube write run, versions, scripts, screenshots, AEM source excerpt.
- X: dual-boot attacker, the udev-rule arm, the REV-255-UKI option arm (not the design that ships), "nested lab"/KSM wording, lab and lane names.

## Options
A. Rewrite the whole body around the current facts, template headings unchanged: Brief summary opens with the four grounds; Steps for the SD route (a second internal disk works the same without the rebuild step); Expected/Actual from the SD run; Additional information: cause, AEM, workaround, fix, records, one fold. Old second-disk records stay linked.
  For: one current text (D2.9, D3.8); grounds first (D4.1); the steps and trace match the route most users can meet. Against: maintainers who read the old body see different steps; the visible change is large.
B. Patch only the two wrong sentences and append an SD paragraph to Additional information.
  For: smallest diff. Against: attacker framing stays physical-first, the qube-to-dom0 ground ends up at the bottom, steps and trace show only the rarer route; reads like a stacked correction (D3.8, AGENTS rule 4).
C. Leave the body and post a comment (like the held draft).
  For: notifies subscribers. Against: the wrong AEM sentence stays in the body; the issue has no comments, so the rule is to edit in place; the #255 reply already notifies marmarek.

## Title
T1 keep. T2 replace "from any internal disk" with "from a second disk or SD card", keep the rest and `[sec:mid]` (no `component:` prefix). T2: the old title implies removable media is out of scope.

## Kind and priority (D4.1, D4.1a, D4.2, D4.4)
`sec`: a malicious qube that the user gave a card or disk with `qvm-block` gets its init run as dom0 PID 1 with the LUKS volume unlocked; that is qube to dom0 under the threat model, not privileged-by-design (dom0 is meant to ignore such devices, as the running dom0 does). The physical route alone would be out of scope (QSB-111 wording), so it is the second case only. Priority stays `mid` (P: default, already set): it needs a PCI SD reader in dom0, the user attaching the card to the compromised qube, the card left in across a reboot, and an initramfs with the SD driver (a hostonly rebuild after card use, or a no-hostonly image); AEM should stop it; no user reports; maintainers haven't added `security`; fix ready. "A qube harming dom0" is a `high` signal, but the chain of user actions keeps it at mid.

## Maintainers' preference (evidence)
- Edit in place, current state only: qubes-description-quality D2.9/D3.8; maintainer-review section 4 ("Edit in place ... instead of posting follow-ups").
- Grounds in QSB form, attacker as subject ("A malicious qube ..."): security-writing.md sections 2 and 4 (QSB-118, QSB-127 user-action wording).
- Issue stays a pointer when a PR carries the fix: ben's steer (AGENTS 7d, D3.1).
- Untested parts marked as untested: #11250 (security label, fixed in 31 days), issues-qubes.md section 8.
- The fix must cover no-hostonly/signed UKI: marmarek on #255, 2026-12-13.

## Decision before the council
A with T2, `sec:mid`, Bug report template unchanged. Text written by Claude Opus 5.5 (Claude Fable 5.2 declined this turn).

## Decision after council round 1 (answers in COUNCIL/EXP-U32-11407/round-1/RESPONSES.md)
Both usable critics (Gemini 4 Neon, Gemini 4 Carbon) chose A with a shortened T2 and `sec:mid`; GPT 6.3 Astra and Claude Fable 5.2 returned no critique. Chosen: A; title "dom0 boots a qubes_dom0 volume group from a second disk or SD card [sec:mid]"; the trailer after the fold; steps that follow the runs (card prepared outside dom0, rebuild, reboot) with the qube's write access as a separate line; one visible "Not tested" sentence (real hardware, a card written by a qube and then booted); the fold holds only the bug trace; the fix paragraph in current state with the one tested fact (the devices file in the initramfs makes dom0 ignore the card); the updated proof folder published before the edit, and the edit only after the #255 push.

## Decision after council round 2 (answers in COUNCIL/EXP-U32-11407/round-2/RESPONSES.md)
All three usable critics (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon) blocked the claim that #255 covers no-hostonly images: removed, the fix paragraph is a pointer plus the tested fact. Sentence 1 says "could" (the qube-written card wasn't booted); the steps use the script the runs used instead of untested hand commands; the Anti Evil Maid paragraph opens with "I didn't test"; Expected is "dom0 boots its own encrypted root file system"; the title became "dom0 boots an unencrypted root file system from a second disk or SD card [sec:mid]". Kept against the critics: the physical-access sentence (the brief requires both attackers in Brief summary) and the `<PROOF_URL>` placeholder (the lane can't publish; the judge fills it after publishing).

## Decision after council round 3 (answers in COUNCIL/EXP-U32-11407/round-3/RESPONSES.md)
The signed UKI is now "uses no-hostonly mode, but I didn't test the signed image"; the steps say they ran under QEMU/KVM with an emulated reader and that a real reader wasn't tested; `sudo lsinitrd` (the initramfs is mode 0600); step 1 says `OUT` must exist and a static C library is needed; "proposes a fix"; title "dom0 boots an untrusted root file system from a second disk or SD card [sec:mid]" (70 characters before the tag). No critic raised the placeholder in round 3.

## Decision after council round 4 (answers in COUNCIL/EXP-U32-11407/round-4/RESPONSES.md)
Step 1 runs the card script in a throwaway Linux VM; the controller sentence says USB controllers are hidden only with the default `rd.qubes.hide_all_usb` option; the test limits sit in one scope sentence; the Anti Evil Maid paragraph opens with "I didn't test". Still open after four rounds: the physical-access sentence in Brief summary, so round 5 is the arbiter round.

## Decision after council round 5, the arbiter (answers in COUNCIL/EXP-U32-11407/round-5/RESPONSES.md)
The arbiter split on the physical-access sentence; the evidence decides: QSB-111 and D4.2 put physical access outside the grounds, and the clause "matters on systems without Anti Evil Maid" reasoned backwards (without boot-file checks, physical access can change `/boot` anyway). Brief summary now has only the compromised-qube grounds, with what the qube controls stated directly; the physical case is one corrected sentence pair before the Anti Evil Maid paragraph in Additional information. This departs from the lane brief's wish for both attackers in Brief summary (recorded in SUMMARY.md). The placeholder and the verbatim `U32-` lines stay, as both arbiters said. Round 6 confirms body.md v6.

## Decision after council round 6 (answers in COUNCIL/EXP-U32-11407/round-6/RESPONSES.md)
Clean on v6: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon said ready with no blocking point. Their non-blocking points include D0 faults (S2 subject of 15 words, S4 tense, W7 pronoun switch), which the skill doesn't let a text go out with, so v7 applies them and Astra's two scope points ("the boot from such a card", "leaves the installed boot files unchanged") and Carbon's absolute `OUT` path: 8 sentences. Round 7 runs on v7, the text the judge posts. The workaround commands, carried over from the original body, were checked on a bare-metal 4.3.2 dom0 (they put the devices file into hostonly and no-hostonly images); the body doesn't change for that.

## Decision after council round 7 (answers in COUNCIL/EXP-U32-11407/round-7/RESPONSES.md)
Gemini 4 Neon and Gemini 4 Carbon: ready. GPT 6.3 Astra blocked on two points outside the prose, both accepted: the workaround commands must be run as published (`qubes-maintainer-review` 0b.9), and the model line must credit that check. The three commands ran as written, as the dom0 user, on a Qubes OS 4.3.2 dom0 with the issue's packages and the default dracut config: they work, so the paragraph keeps its wording; the log, the script and a "Workaround" section are in the proof folder. The same rule applied to step 2: it now gives the QEMU arguments as the lab ran them and the device id for `blockdev-change-medium`. From this round on the session runs on Claude Fable 5.2, which did the run and these edits; the model line says so. Round 8 judges v8.

## Rounds 8 and 9 (answers in COUNCIL/EXP-U32-11407/round-8/ and round-9/RESPONSES.md)
Round 8 on v8 was incomplete: only Gemini 4 Neon answered (ready, no points); GPT 6.3 Astra and Gemini 4 Carbon returned empty answers during a host-wide fault of the critic runs. Round 9 repeated it on the same files: clean, GPT 6.3 Astra and Gemini 4 Neon ready with no blocking point. The Anthropic slot, answered by Claude Opus 5.5 after both Fable routes failed and so not independent, suggested linking the maintainers' open QubesOS/qubes-issues#2055 (card readers to the USB qube by default), the default the SD card route rests on; accepted as one sentence after the sentence it relates to (D3.7, related issues). That makes v9, which round 10 judges.

## Final decision after council round 10 (answers in COUNCIL/EXP-U32-11407/round-10/RESPONSES.md)
Clean: GPT 6.3 Astra and Gemini 4 Neon said ready with no point; the Anthropic slot (Claude Opus 5.5, not independent) said ready too. body.md v9 and title.txt are final and go to the judge unchanged, apart from the one `<PROOF_URL>` substitution. Option A, T2 title, `[sec:mid]`, Bug report template unchanged.
