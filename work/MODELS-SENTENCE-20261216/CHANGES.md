# Lists that differ from the generated phrase

Each entry: generated phrase, our list, and the table cells that justify the change. Proof pages are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<commit>/proofs/<folder>/README.md.

## arkenoi/qubes-dispvm-fetch#2

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-dispvm-fetch__2-r2`
- generated: code by Claude Opus 5.5 and Gemini 4 Neon; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Code drops Gemini 4 Neon: "it replaces the first head 76afb78, which Gemini 4 Neon wrote (attribution.json, DEEP-ATTRIB)", and the code row says the revision has "none Gemini or GPT". Review order follows first appearance, so Claude Opus 5.5 from the verification row comes first.

## arkenoi/qubes-win-idd-driver#11

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/arkenoi__qubes-win-idd-driver__11-r2`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: review order only: Claude Opus 5.5 comes first because the verification row lists it before the councils: "Claude Opus 5.5: the first end-to-end run of 12 Dec".

## BawdyAnarchist/quBSD#14

- proof: `41496d654fc5c0b4c01e80d49f2f5bc85ae57d26/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Claude Fable 5.2 removed from code: the cell names only Opus and mentions Fable as unavailable ("Claude Opus 5.5 (this lane, 16 Dec: the two lines and the commit message written again on ff1a077 ...; writer gate pick while Fable 5.2 access is constrained ...)"). Code and text now have the same model and are merged.

## ben-grande/qusal#148

- proof: `83fd2d5a8f96a93ace0ff0e9cb964a57db52dc87/proofs/ben-grande__qusal__148-v3`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra and Gemini 4 Neon
- why: review: Claude Fable 5.2 and Gemini 4 Carbon added, they reviewed the finding, which is still the live claim ('Claude Fable 5.2 and Gemini 4 Carbon (review field of tracker advisory 56)', verification row); order by first appearance (verification row before review row).

## codewhitesec/qubes-keepass#14

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/codewhitesec__qubes-keepass__xfce-window-id-recheck`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- why: review: Claude Fable 5.2 and Gemini 4 Carbon added, their test run covers the live content because the rewrite gives the same tree ('earlier real-hardware end-to-end run: Claude Fable 5.2 and Gemini 4 Carbon (RESUBMIT-ATTRIB)'; code row: 'although the rewrite gives the same tree'); order by first appearance.

## freedomofpress/securedrop-workstation#2071

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/freedomofpress__securedrop-workstation__2071-split`
- generated: code by Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Carbon; review by Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Dropped Gemini 4 Carbon from text and merged code and text as Claude Opus 5.5 because the text row puts Gemini 4 Carbon only under 'earlier bodies: Gemini 4 Neon (first body), Gemini 4 Carbon (12 Dec edit, lane L8)...' (replaced by 'this rework: drafted by Claude Opus 5.5'). Dropped Claude Fable 5.2 from review (reviewed only 'original head: Claude Fable 5.2 (C1-review-fable)' before the 15 Dec revision) and ordered review by table appearance.

## Gizooyx/qubes-os-helper#2

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/Gizooyx__qubes-os-helper__2-r3`
- generated: code by Gemini 4 Carbon and Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Neon; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Dropped replaced non-Claude versions and merged code and text as Claude Opus 5.5: Gemini 4 Carbon wrote only 'first version patch replaced' (every changed line was written again from main on 16 Dec by Claude Opus 5.5), and the title row says Claude Opus 5.5 'Replaces the live title written by Gemini 4 Neon'. Added Claude Opus 5.5 to review for its 12 Dec and 16 Dec verification/live runs.

## Kicksecure/open-link-confirmation#6

- proof: `9b41a9e6afd4939d905a273b448df098d1013b75/proofs/Kicksecure__open-link-confirmation__6-v3`
- generated: (none: the generator could not read the proof link)
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Generator gave no phrase (header: 'generated phrase: None'); list taken from the table. Fable 5.2 appears only as 'writer gate pick while Fable 5.2 access is constrained'; Gemini 4 Carbon's run was 'superseded and not reused'; the Gemini 4 Neon and Gemini 4 Carbon bodies were 'replaced'.

## Kicksecure/systemcheck#8

- proof: `83fd2d5a8f96a93ace0ff0e9cb964a57db52dc87/proofs/Kicksecure__systemcheck__8-v3`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5; text by Gemini 4 Carbon and Claude Opus 5.5; review by Gemini 4 Neon, GPT 6.3 Astra and Claude Opus 5.5
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and GPT 6.3 Astra
- why: Gemini 4 Carbon comes out of text. Its 13 Dec body edit and the original Gemini 4 Neon body were replaced by "this rewrite: Claude Opus 5.5 (prose_writer.py, clean context", so code and text merge. Review adds the verification row: "Gemini 4 Carbon (lane L5b, 13 Dec Qubes-Whonix 18 end-to-end run)", which ran on the tree that ships (the code was rewritten "(same tree)"), and "Claude Fable 5.2 and Gemini 4 Carbon (advisory review, attribution.json)". The order follows first appearance.

## nil0x42/qubes-screenshooter#4

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/nil0x42__qubes-screenshooter__unstripped-send-v3`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- why: Review adds Claude Fable 5.2 and Gemini 4 Carbon from the verification row: "Claude Fable 5.2 and Gemini 4 Carbon (earlier: tracker advisory 56 review field, per attribution.json)". They reviewed the advisory for the finding, which is still the live claim, so this counts as verification of the finding. Review order follows first appearance.

## QubesOS/openqa-tests-qubesos#70

- proof: `5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks`
- generated: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; code by Claude Fable 5.2; text by Claude Opus 5.5 and Claude Fable 5.2; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2
- ours: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; code by Claude Fable 5.2; text by Claude Opus 5.5; review by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Carbon
- why: text: Claude Fable 5.2 dropped, its body is replaced ('It replaces the body of 14 Dec by Claude Fable 5.2 and Claude Opus 5.5.'); review: same five models, reordered by first appearance (verification row first: 'Gemini 4 Neon (59 messages)', 'proof of the shipped tree e407fbde by Claude Fable 5.2', 'compile and pyflakes ... by Claude Opus 5.5').

## QubesOS/qubes-anaconda#43

- proof: `02d6acfdd854769f33924c4d2caf77fbdb4248fa/proofs/QubesOS__qubes-anaconda__43`
- generated: finding by Claude Fable 5.2; code by Gemini 4 Carbon and Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon
- ours: finding and code by Claude Fable 5.2; text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- why: Gemini 4 Carbon comes out of code: "its hunks were written again, see code", and Claude Fable 5.2 wrote "the two deletions written again from the stock scripts (byte-identical to the first version)". Finding and code are then both Claude Fable 5.2 alone, so they merge. Review adds Claude Fable 5.2 for its tests ("15 boots of the R4.3.2 ISO's Xen, kernel and initrd in KVM"). Gemini 4 Carbon moves to the front of review because its first verification (12 Dec) appears first in the table, and the content it checked is byte-identical to what ships.

## QubesOS/qubes-anaconda-addon#30

- proof: `03021317d3860b313dcf6cf8de0c866aaa9fde6d/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Finding left out as unknown: "a source-audit lane configured for Gemini 4 Carbon (30 Nov); answering model not recorded". Text: rule 3 counts the PR body and proof page only; "PR body unchanged (Claude Opus 5.5 via prose_writer.py, cuts by GPT 6.3 Astra); reply drafted by Claude Fable 5.1" - the reply is a thread comment, so Claude Fable 5.1 is not named. Code order: "Claude Fable 5.2 rewrote it from main with the same bytes" (the live commit), then "the one-line amend of 16 Dec by Claude Opus 5.5".

## QubesOS/qubes-ansible-collections#5

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-ansible-collections__5-rev`
- generated: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon
- ours: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: review: Gemini 4 Neon and Gemini 4 Carbon dropped, they only reviewed replaced versions ('Earlier code and text, lane EXP-U45-02-FABLE council ...', 'Earlier text, lane EXP-U45-02-FABLE-A2 council ...'); live review is 'Claude Opus 5.5 confirmed the finding' (verification row, first) and 'This lane, COUNCIL/...-PR-5: GPT 6.3 Astra for round 1 ... round 3 (shape, ship)'.

## QubesOS/qubes-antievilmaid#49

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-antievilmaid__49-rework`
- generated: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Claude Fable 5.2 and Gemini 4 Carbon come out of review. They reviewed only the earlier head ("Claude Fable 5.2 (C1-review-fable, earlier head), Gemini 4 Carbon (C2-review-carbon, earlier head)"), and that head is gone: "the earlier head bb057f9 by Gemini 4 Neon is fully replaced, no line reused". Claude Opus 5.5's verification row comes first, so it leads the review list.

## QubesOS/qubes-antievilmaid#50

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-antievilmaid__grub-version-sort`
- generated: finding and code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: finding left out because a maintainer reported it: "ben-grande reported the symptom (QubesOS/qubes-issues#11415)"; review adds Claude Fable 5.2 for its re-check of the finding: "Claude Fable 5.2 (BEN-11415-FIX attempt 3: root-cause re-check"; review order follows the table (verification row first).

## QubesOS/qubes-app-linux-img-converter#27

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir-v3`
- generated: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Claude Opus 5.5, Gemini 4 Neon and GPT 6.3 Astra
- why: review: Gemini 4 Neon added, verification of the finding counts as review ('Claude Opus 5.5 and Gemini 4 Neon (lane EXP-U13-ver, 12 Dec live run, per attribution.json)').

## QubesOS/qubes-app-linux-pdf-converter#67

- proof: `9a6b3483864333de18368c838907fdddb780de9e/proofs/QubesOS__qubes-app-linux-pdf-converter__archive-exdev-revision`
- generated: code by Claude Opus 5.5 and GPT 6.3 Astra; text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and review by Claude Opus 5.5 and GPT 6.3 Astra; text by Claude Opus 5.5
- why: code and review have the same set {Claude Opus 5.5, GPT 6.3 Astra}, so they merge (rule 4); review order follows the table, with Opus first from the verification row: "Claude Opus 5.5 (live RPM runs of 12 Dec".

## QubesOS/qubes-app-linux-split-gpg2#43

- proof: `92943ad75c003518a35a496ffb53ff4a47a30490/proofs/QubesOS__qubes-app-linux-split-gpg2__43-revision`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5 and GPT 6.3 Astra; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Code drops GPT 6.3 Astra, which only did "review of the plan, the patch and the final tree by GPT 6.3 Astra (16 Dec)" and the "cuts and a reader check"; it wrote none of the code. A text role is added ("PR description by Claude Opus 5.5") and merges with code. Review order follows first appearance: "end-to-end runs on Qubes OS 4.3.2 by Claude Opus 5.5 (15 Dec)" comes before the reviews.

## QubesOS/qubes-app-linux-usb-proxy#66

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-app-linux-usb-proxy__66-commit-split`
- generated: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra
- why: finding left out because a person reported the bug: "reported by a person, librootorg (QubesOS/qubes-issues#11339, 4 Dec)"; Gemini 4 Carbon moves to review because it reproduced the report (verification of the finding): "reproduced by Gemini 4 Carbon"; review adds Claude Fable 5.2 and Claude Opus 5.5 from the verification row; order follows the table.

## QubesOS/qubes-app-yubikey#25

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-app-yubikey__empty-key-login`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: review adds Claude Fable 5.2, which ran the 12 Dec end-to-end test of the unchanged tree: "end-to-end run of 12 Dec on real Qubes OS 4.3.2 hardware: Claude Fable 5.2 per RESUBMIT-ATTRIB"; review order follows the table (verification row first).

## QubesOS/qubes-builder-archlinux#83

- proof: `6e1542b97af7992145d867685eb3b37bf7f53218/proofs/QubesOS__qubes-builder-archlinux__83`
- generated: finding by Claude Fable 5.2 and Gemini 4 Carbon; code and text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- why: Finding role dropped and its two models moved to review: the row names no finder model and says they reviewed the findings ("finding (9 Dec) | an AI audit lane (E4); findings reviewed by Claude Fable 5.2 and Gemini 4 Carbon"). Claude Opus 5.5 added to review for the test runs ("... builds, boot tests, proof page | Claude Opus 5.5 ..., this lane").

## QubesOS/qubes-builder-gentoo#15

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-builder-gentoo__15-detached-signature`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1, Claude Opus 5.5 and Gemini 4 Carbon; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Text drops Gemini 4 Carbon: "Replaces the earlier body by Gemini 4 Neon (11 Dec), Gemini 4 Carbon (12 Dec) and Claude Opus 5.5 (security-grounds paragraph, 14 Dec)." Review order follows first appearance, so Claude Opus 5.5 from the verification row comes first.

## QubesOS/qubes-builderv2#272

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-builderv2__272-r3`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- why: Claude Opus 5.5 added to review for the test runs, which wrote nothing of the PR (rule 3, as the verification runner in the worked example): "tests | Claude Opus 5.5, this lane: per-commit CI checks and the signing end-to-end run (qubesos-ci container) on 16 Dec".

## QubesOS/qubes-core-admin#1000

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1000-r3`
- generated: code by Claude Fable 5.2; text by Claude Fable 5.1; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Added Claude Opus 5.5 to code from 'split and tests message | Claude Opus 5.5 (this lane, 16 Dec)'; added Claude Fable 5.2 to review from live test ('Claude Opus 5.5 (first run scripts and execution) and Claude Fable 5.2 (second run, log reading, r2 proof README), 14 Dec') and unit arms ci ('Claude Fable 5.2 (14 Dec, same tree); Claude Opus 5.5 (16 Dec, per commit)'); ordered review by table appearance.

## QubesOS/qubes-core-admin#1011

- proof: `7493ef3f4dee0ac6e666f96201d047be5ef2911d/proofs/QubesOS__qubes-core-admin__1011-revision`
- generated: code by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: code drops Gemini 4 Carbon: "The PR head's patch by Gemini 4 Carbon doesn't survive"; review adds Claude Fable 5.2 from verification: "Claude Fable 5.2 and Claude Opus 5.5 (lane w2a: unit arms and mutations"; review order follows the table.

## QubesOS/qubes-core-admin#1014

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1014-r2`
- generated: code by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Neon; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Neon
- why: Code drops Gemini 4 Neon: "the Gemini 4 Neon fallback there only swapped files for test arms", a fallback turn that wrote nothing that was kept (Gemini 4 Neon stays in review through council RCW2B-1014). Review adds Claude Fable 5.2 from the verification row: "Claude Fable 5.2 (live run of 14 Dec on this tree and unit arms, lane RESUBMIT-CODE-core-admin-w2b)". Review order follows first appearance.

## QubesOS/qubes-core-admin#1015

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1015-r2`
- generated: code by Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: code: added Claude Opus 5.5 ('split and tests message | Claude Opus 5.5 (this lane, 16 Dec)': live commit split and tests commit message); review: added Claude Fable 5.2 ('live test | Claude Fable 5.2 (live runs of 14 Dec)', runs of the shipped patch) and put in table order (live test, unit and kind rows come before the review row).

## QubesOS/qubes-core-admin#1016

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1016-r2`
- generated: code by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Gemini 4 Carbon comes out of code: "It replaces the PR's commits, which Gemini 4 Carbon wrote". The review set is unchanged but the order isn't. The reviews of the first version are left out ("reviews of the first version, C1-review-fable and C2-review-carbon"), so the list starts with the verification row (Claude Fable 5.2, Claude Opus 5.5) and then the council. Gemini 4 Carbon stays in review for the council rounds.

## QubesOS/qubes-core-admin#1017

- proof: `5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__qubes-core-admin__1017-r2`
- generated: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5 and GPT 6.3 Astra; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: GPT 6.3 Astra removed from text (rule 3, cut-only): "cuts and reader check by GPT 6.3 Astra"; "hold answer (16 Dec): cuts of prose round 3 by GPT 6.3 Astra" - it stays under review. Claude Fable 5.2 added to review: "Claude Fable 5.2 (14 Dec live run of this tree and unit arms ...)". Review order follows the table (verification row first; the 12 Dec run of the replaced original commit is not counted).

## QubesOS/qubes-core-admin#1018

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__1018-r2`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Carbon
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Carbon
- why: Removed Claude Fable 5.2 from code and merged code and text as Claude Opus 5.5: the code row says 'Claude Opus 5.5 (12 Dec...); kept unchanged by Claude Fable 5.2 (14 Dec) and by this lane' (Fable wrote no code). Added Claude Fable 5.2 to review from verification ('Claude Fable 5.2 (14 Dec Sphinx and docutils three-arm builds...)').

## QubesOS/qubes-core-admin#1019

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1019-commits`
- generated: text by Claude Opus 5.5 and Claude Fable 5.2; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon, Gemini 4 Carbon and GPT 6.3 Astra
- why: The generator read the older page (issue table only). PR's own table: code row names "Claude Opus 5.5 (the two production lines ...); Claude Fable 5.2 (the firewall test and the fix commit's message ...)"; text is Opus only ("its writer gate chose Opus 5.5 because Fable access is constrained"; "cuts by GPT 6.3 Astra"); review adds verification "Claude Fable 5.2 (unit arms and lint, 14 Dec ...)" and the council of the live code "Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon, GPT 6.3 Astra (... rounds 1-4, 14 Dec; shape round 4 all ship)".

## QubesOS/qubes-core-admin#1021

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__1021`
- generated: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Review adds Claude Fable 5.2 from the verification row: "Claude Fable 5.2 (lane EXP-U2-ver, 12 Dec; attribution.json); Claude Fable 5.2 (14 Dec lab run of this fix and unit arms, lane RESUBMIT-CODE-core-admin-w2c)". Review order follows first appearance, and the verification row comes before the review row.

## QubesOS/qubes-core-admin#1022

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1022-commits`
- generated: finding by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, Gemini 4 Neon, Gemini 4 Carbon and GPT 6.3 Astra
- ours: finding by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Neon, Gemini 4 Carbon and GPT 6.3 Astra
- why: Review adds Claude Fable 5.2 from the verification row: "Claude Fable 5.2 (unit arms and lint, 14 Dec, lane RESUBMIT-CODE-core-admin-w2c)". It comes second, after Claude Opus 5.5 ("live run of 12 Dec, lane EXP-U5-ver").

## QubesOS/qubes-core-admin#1023

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__1023`
- generated: finding by Claude Fable 5.2; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: finding by Claude Fable 5.2; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: review: Gemini 4 Carbon and Claude Fable 5.2 added from the verification row ('Gemini 4 Carbon (lane EXP-U7-ver, 12 Dec; attribution.json)', verification of the finding; 'Claude Fable 5.2 (14 Dec lab run of this tree and unit arms ...)'), order by first appearance.

## QubesOS/qubes-core-admin#1024

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1024-commits`
- generated: finding by Claude Opus 5.5 and Claude Fable 5.2; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon and GPT 6.3 Astra
- ours: finding and text by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon, Gemini 4 Carbon and GPT 6.3 Astra
- why: Claude Fable 5.2 moves from finding to review. It reproduced the hang Claude Opus 5.5 had seen ("the full-queue hang seen by Claude Opus 5.5 (12 Dec) and reproduced live by Claude Fable 5.2 (14 Dec)"), and it ran the live tests of the fixes that ship ("Claude Fable 5.2 (live run of the two fixes, the probe and unit arms, 14 Dec"). Finding and text are then both Claude Opus 5.5 alone, so they merge. Review now follows first appearance.

## QubesOS/qubes-core-admin#1025

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1025-commits`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Gemini 4 Carbon
- ours: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Added Claude Fable 5.2 to review and ordered review by table appearance: verification lists 'Claude Opus 5.5 (lane L1-e2e-dom0, first version...); Claude Fable 5.2 (unit runs, CI commands and the live run on Qubes OS 4.3.2, 14 Dec, lane RESUBMIT-CODE-core-admin-w2d); Claude Opus 5.5 (this lane: CI on main and each commit, unit arms, tests on the merge with main)' ahead of the review row.

## QubesOS/qubes-core-admin#1026

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy`
- generated: code by Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Code adds Claude Opus 5.5: "the two rule lines equal those of the first version, whose patch RESUBMIT-ATTRIB gives to Claude Opus 5.5", while Claude Fable 5.2's own part is "policy comment, test, both commit messages". Review adds Claude Fable 5.2 from the verification row: "Claude Fable 5.2 (lane w2d: policy evaluation, CI commands, live runs, integration test runs)". Review order follows first appearance, and the verification row comes before the review row.

## QubesOS/qubes-core-admin#1029

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1029-r3`
- generated: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Added Claude Fable 5.2 to review and reordered review by table appearance: live test ('Claude Opus 5.5 (scripts, first run...) and Claude Fable 5.2 (cause found, second run on the final code...)') and unit arms ci ('Claude Fable 5.2 (14 Dec); Claude Opus 5.5 (16 Dec, per commit)') precede the review row's 14 Dec council.

## QubesOS/qubes-core-admin#1030

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__dom0-home-chown`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon
- ours: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: review: Claude Fable 5.2 added (verification of the live code counts as review: 'Claude Fable 5.2 (lane w2d: unit arms, CI commands, live run, screenshots)'), and order follows first appearance (verification row before review row).

## QubesOS/qubes-core-admin#1032

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1032-r3`
- generated: finding by Claude Opus 5.5 and Gemini 4 Neon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: finding by Claude Opus 5.5 and Gemini 4 Neon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Neon
- why: Review adds Claude Fable 5.2 for its 14 Dec test runs on the fix that ships: "Claude Fable 5.2 (second run, log reading, r2 proof README), 14 Dec" and "| unit arms ci | Claude Fable 5.2 (14 Dec)". Review now follows first appearance, so the live-test row (Claude Opus 5.5, Claude Fable 5.2) comes before the council row. Code is reordered the same way, with no change to who is named: "Claude Opus 5.5 (the changed line of qubes/ext/admin.py, which ships)" comes before the patch row.

## QubesOS/qubes-core-admin#1036

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1036-r3`
- generated: finding by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Gemini 4 Neon, GPT 6.3 Astra and Claude Opus 5.5
- ours: finding by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, Gemini 4 Neon and GPT 6.3 Astra
- why: Reordered review to follow first qualifying table appearance: Claude Opus 5.5 appears first in live test ('Claude Opus 5.5 (this tree, 16 Dec, this lane)') and unit arms ci, ahead of Gemini 4 Neon (kind and priority) and GPT 6.3 Astra (16 Dec council and cut-only round). Excluded Claude Fable 5.2's 14 Dec live test of the replaced first form ('first head replaced') and the 14 Dec shape rounds on that head.

## QubesOS/qubes-core-admin#1041

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-admin__deferred-template-tags`
- generated: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5
- why: Added Claude Fable 5.2 to review: the verification row records 'live end-to-end runs and unit/CI runs by Claude Fable 5.2' on the unchanged live branch.

## QubesOS/qubes-core-admin#1042

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1042-commits`
- generated: finding by Claude Opus 5.5 and Gemini 4 Neon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: finding by Claude Opus 5.5 and Gemini 4 Neon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Carbon
- why: Review adds Claude Fable 5.2 from the verification row: "Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5 (lane EXP-11352-F2-FABLE: live runs of 15 Dec on bare-metal Qubes OS 4.3.2)"; that lane's patch is the live code. Review order follows first appearance, and the verification row comes before the review row.

## QubesOS/qubes-core-admin#997

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__997-commits`
- generated: code by Claude Fable 5.2 and Gemini 4 Neon; text by Claude Fable 5.1; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: code by Claude Fable 5.2; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Dropped Gemini 4 Neon from code ('the Gemini 4 Neon fallback there ran parser and build scripts only'); added Claude Opus 5.5 to text ('one sentence the round's reader skimmed removed and the disclosure sentence added by Claude Opus 5.5 (this lane)'); added Claude Fable 5.2 first in review from verification ('Claude Fable 5.2 (qrexec parser run and live run of 14 Dec on this commit...)'; earlier L4-e2e-net run on replaced head 6a5c0d0a excluded).

## QubesOS/qubes-core-admin#999

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__999-commits`
- generated: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Kimi K3, Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Neon
- why: Review adds the verification row, which the generator skipped: "Kimi K3 and Claude Opus 5.5 (earlier verification, attribution.json)", and "Claude Fable 5.2 (live run on bare-metal Qubes OS 4.3.2, lane REV-999-DEDUP, 14 Dec", the live run of the fix that ships. That row comes first, so the order changes. Gemini 4 Neon only packaged logs in that row ("its logs packaged afterwards by Gemini 4 Neon with Fable's scripts"), so its place comes from the shape rounds.

## QubesOS/qubes-core-admin-addon-whonix#32

- proof: `714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/QubesOS__qubes-core-admin-addon-whonix__32-v3`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Carbon
- why: Review adds the tests row: "16 Dec end-to-end run and lint: claude-opus-5-5 (this lane); 13 Dec run: google/gemini-4-carbon (lane L5b)". The 13 Dec run tested the original patch, which the code row says was "re-derived identical", so the code it tested is still what ships.

## QubesOS/qubes-core-admin-client#543

- proof: `55e5176f4c3de4e5ec8eab63bb9b2514f0ba7bad/proofs/QubesOS__qubes-core-admin-client__543-rework`
- generated: finding by Claude Opus 5.5 and Gemini 4 Neon; code and text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- ours: finding by Claude Opus 5.5 and Gemini 4 Neon; code and text by Claude Opus 5.5; review by Claude Opus 5.5, Gemini 4 Carbon and GPT 6.3 Astra
- why: Reordered review to follow first qualifying table appearance: verification lists 'Claude Opus 5.5 (L1-e2e-dom0, 12 Dec live run; second-pass hostile review 30 Nov with Gemini 4 Carbon); Claude Opus 5.5 (16 Dec: bare-metal live run, unit test arms and CI jobs)' before the review row's GPT 6.3 Astra.

## QubesOS/qubes-core-admin-client#544

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__544-rework`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Only the review order changes. Claude Opus 5.5's verification row ("Claude Opus 5.5 (L2-e2e-gui, bare-metal live run, 12 Dec)") comes before GPT 6.3 Astra's review row.

## QubesOS/qubes-core-admin-client#546

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin-client__546-r3`
- generated: finding by Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5; code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: finding by Gemini 4 Carbon and Claude Fable 5.2; code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: finding: Claude Opus 5.5 dropped, it only reproduced the gap ('first recorded by lane RESUBMIT-CODE-core-admin-client on Claude Fable 5.2 ... and reproduced in this lane by Claude Opus 5.5'); reproduction is verification, and Opus is already under review.

## QubesOS/qubes-core-admin-linux#250

- proof: `63cb7368974f9739e8d33f257709637af897c0e6/proofs/QubesOS__qubes-core-admin-linux__250-progress-values`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Review adds Claude Opus 5.5 for the test run noted in the code row: "the live run of 15 Dec by lane RESUBMIT-CODE-core-admin-linux, Claude Opus 5.5, tested the byte-identical vmupdate/qube_connection.py". That is a test run that wrote nothing of the PR, on a file the row calls identical to the live one. The code row comes first in this table, so Claude Opus 5.5 comes before GPT 6.3 Astra.

## QubesOS/qubes-core-admin-linux#251

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Gemini 4 Carbon, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra and Gemini 4 Neon
- why: Critic round 1: the earlier reviews were of the same tree. Code row: "the change written again with the edit tool, byte-identical to the PR head tree 5ba87bf2"; review row: "Gemini 4 Carbon and Claude Opus 5.5 (10 Dec; attribution record), GPT 6.3 Astra and Gemini 4 Neon (council RCALW2-251, 15 Dec)". Reviews of a byte-identical tree reviewed the live code, so Gemini 4 Carbon and Gemini 4 Neon are added. Finding "unknown": left out.

## QubesOS/qubes-core-admin-linux#255

- proof: `41496d654fc5c0b4c01e80d49f2f5bc85ae57d26/proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly`
- generated: finding and code by Claude Fable 5.2; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- ours: finding and code by Claude Fable 5.2; text by Claude Fable 5.1 and Claude Opus 5.5; review by Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Added Claude Fable 5.2 to review and reordered review by table appearance: verification lists 'Gemini 4 Carbon (first reproduction, lane EXP-U9-ver, 12 Dec...); Claude Fable 5.2 (every boot and check of this commit, lane REV-255-FABLE attempt 1, 14 Dec) and Claude Opus 5.5 (its test record, attempt 2)' before the review row's council.

## QubesOS/qubes-core-agent-linux#703

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-core-agent-linux__703`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra
- ours: (no list; see NOTES.md)
- why: No list possible. The live code started as a first version by a GPT model ("code first version | GPT 6.2 Astra (3 Dec)") and went through revisions with no recorded author ("code revisions 4 9 dec | unknown (not in our records)"). Claude Opus 5.5's 16 Dec revision was only a "commit split, test rewrite, two redundant lines removed". The generator's 'code by Claude Opus 5.5' leaves out both.

## QubesOS/qubes-core-agent-linux#704

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-agent-linux__704-conntrack`
- generated: finding by Gemini 4 Carbon; code by Gemini 4 Carbon and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: code drops Gemini 4 Carbon, whose patch was replaced: "first patch replaced | Gemini 4 Carbon"; code and text then merge; review adds Claude Opus 5.5 for the checks and live runs: "CI on every commit and both control arms".

## QubesOS/qubes-core-agent-linux#705

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-agent-linux__705-v3`
- generated: code by Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: code: dropped Gemini 4 Carbon ('every changed line written again; the posted commit 64d6fd7d was by Gemini 4 Carbon'), so code and text merge.

## QubesOS/qubes-core-agent-linux#707

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-agent-linux__707-v3`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: review: added Claude Opus 5.5 from 'verification | Claude Opus 5.5 (live Debian 13 run ... same drop-in bytes); Claude Opus 5.5 (./run-tests, shellcheck and three test arms, this lane, 16 Dec)', as in the worked example; it comes first in table order.

## QubesOS/qubes-core-agent-linux#710

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-agent-linux__710-v3`
- generated: code by Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon and GPT 6.3 Astra
- why: code drops Gemini 4 Carbon, whose posted commit was retyped: "every changed line written again, fix and test commits; the posted commit a70960a7 was by Gemini 4 Carbon"; code and text then merge; review adds Claude Fable 5.2 and Gemini 4 Carbon as reviewers of the finding: "reviews named Claude Fable 5.2 and Gemini 4 Carbon (tracker advisory 49)"; order follows the table.

## QubesOS/qubes-core-agent-linux#711

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-agent-linux__711-dns-conntrack`
- generated: code by Claude Fable 5.2 and Gemini 4 Carbon; text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- ours: code by Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Code drops Gemini 4 Carbon: "the posted commit 672cdac4 was by Gemini 4 Carbon" names the earlier posted head, while the live commit is Claude Fable 5.2's d11c2dec, "reused unchanged". Review adds Claude Fable 5.2 from the verification row: "Claude Fable 5.2 (bare-metal live runs, packages, lane RESUBMIT-CODE-core-agent-linux-w2b, 14 Dec)". "Claude Opus 5.5 (judge JQ22-L4, 12 Dec)" reviewed the replaced head and is left out, but Claude Opus 5.5 stays through the verification row. Review order follows first appearance.

## QubesOS/qubes-core-agent-linux#712

- proof: `9a3e2a986031826bc0e40f162281a3b30f06cbbe/proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring`
- generated: code by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: code drops Gemini 4 Neon, whose patch was replaced: "first patch replaced | Gemini 4 Neon"; review adds Claude Fable 5.2 from verification: "Claude Fable 5.2 (until 14 Dec 22:05 UTC)"; review order follows the table (verification row first).

## QubesOS/qubes-core-agent-linux#714

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-agent-linux__714-ipv6-l4proto-v3`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Kimi K3, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Dropped Claude Fable 5.2 from code because this lane's Claude Opus 5.5 rewrote the five lines ('Claude Opus 5.5 (this lane: the five lines written again, tree ed6659f6...)'), replacing lane w2b's earlier rewrite; added Kimi K3 first in review from verification ('Kimi K3 (verifier verdict, 1 Dec)' verifying the finding).

## QubesOS/qubes-core-agent-linux#715

- proof: `a52df0c745beb47f70c1f49f78bbd99cfa4c237c/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: Claude Fable 5.2 moves from code to review: it only kept the patch and ran checks ("kept by Claude Fable 5.2 (14 Dec)", "repository checks | Claude Fable 5.2 (14 Dec)"); code and text then merge; review order follows the table (live tests and repository checks rows first).

## QubesOS/qubes-core-agent-windows#19

- proof: `c8453a7d314619bae0d60d4b63a8cef6f766a0db/proofs/QubesOS__qubes-core-agent-windows__19-rev`
- generated: code by Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Gemini 4 Carbon comes out of code: "the posted commit it replaces was partly written by Gemini 4 Carbon". Code and text are then both Claude Opus 5.5 alone, so they merge. Review adds Claude Opus 5.5 for verification and the live tests: "verification | Claude Opus 5.5 (RESUBMIT-ATTRIB)" and "Claude Opus 5.5 (this lane, EWDK build and five arms on Qubes OS 4.3.2)".

## QubesOS/qubes-core-agent-windows#20

- proof: `edd0cfe75e344f59c93dd857b931d0d70ee4e2ff/proofs/QubesOS__qubes-core-agent-windows__20`
- generated: code by Gemini 4 Carbon and Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Carbon; review by GPT 6.3 Astra
- ours: code by Gemini 4 Carbon; text by Claude Opus 5.5 and Gemini 4 Carbon; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Removed Claude Opus 5.5 from code and added it first in review: the patch row names only 'Gemini 4 Carbon (first version eedc8c3, 10 Dec...)' (plus human maintainer omeg's one-line suggestion); Claude Opus 5.5 only ran 'build and live tests' and 'defect check of approved code', writing no code.

## QubesOS/qubes-core-qrexec#256

- proof: `5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__qubes-core-qrexec__256`
- generated: finding by Gemini 4 Neon; code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: finding by Gemini 4 Neon; code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, Gemini 4 Neon and GPT 6.3 Astra
- why: review: added Gemini 4 Neon ('verification | ... Gemini 4 Neon (fourth-pass hostile verifiers, 2 Dec; attribution.json)', a check of the finding, which is still the live claim), in table order after Claude Opus 5.5.

## QubesOS/qubes-core-qrexec#257

- proof: `56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-core-qrexec__257-v3`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Only the review order changes. Claude Opus 5.5's verification row ("Claude Opus 5.5 (lane L3-e2e-ipc, bare-metal run of 12 Dec, per RESUBMIT-ATTRIB)", run on code that is "kept byte for byte") comes before GPT 6.3 Astra's review row.

## QubesOS/qubes-core-qrexec#262

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-qrexec__262-v3`
- generated: code by Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5 and Gemini 4 Neon; review by Claude Opus 5.5, Gemini 4 Neon and GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon, Gemini 4 Neon and GPT 6.3 Astra
- why: code: dropped Gemini 4 Carbon ('the posted commit b63afa9a was Gemini 4 Carbon's ... and is replaced'); text: dropped Gemini 4 Neon ('The posted text (Claude Opus 5.5 and Gemini 4 Neon ...) is replaced'); review: added Claude Fable 5.2 and Gemini 4 Carbon ('verification | ... Claude Fable 5.2 and Gemini 4 Carbon (advisory record)', a check of the finding, which is still the live claim).

## QubesOS/qubes-core-qrexec#263

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-qrexec__263-v3`
- generated: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Review adds Claude Fable 5.2 from the verification row: "Claude Fable 5.2 (lanes ADV20-REMOTEVM and RESUBMIT-CODE-core-qrexec, live runs on bare-metal Qubes OS 4.3.2, 14 Dec)"; it tested tree ce404c67, the live tree, and comes first in review.

## QubesOS/qubes-core-qubesdb#89

- proof: `83fd2d5a8f96a93ace0ff0e9cb964a57db52dc87/proofs/QubesOS__qubes-core-qubesdb__89-rev2`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Added Claude Opus 5.5 first in review from verification: 'anthropic/claude-opus-5-5 (this lane, 16 Dec: scratch three-arm check, gcc/clang builds, RPM/make all/fuzz builds, bare-metal Qubes OS 4.3.2 live run)'.

## QubesOS/qubes-core-vchan-xen#49

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-vchan-xen__49-rev-866285a`
- generated: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon; code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Gemini 4 Neon
- ours: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon; code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Neon
- why: Claude Opus 5.5 added to review for the test runs, which wrote nothing of the PR (rule 3): "tests | anthropic/claude-opus-5-5 (bare-metal Qubes OS 4.3.2)"; it sits between the review row (GPT 6.3 Astra) and the text review row (Gemini 4 Neon) in table order.

## QubesOS/qubes-desktop-linux-common#84

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-desktop-linux-common__84-revision`
- generated: code and text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: review drops Gemini 4 Carbon, which reviewed only the replaced old head: "earlier reviews of the old head: Gemini 4 Carbon and Claude Opus 5.5 (two sessions)"; review order follows the table (verification row first).

## QubesOS/qubes-desktop-linux-manager#368

- proof: `56781a775c8319190b30d95b70f4d8878af8d86f/proofs/QubesOS__qubes-desktop-linux-manager__368-r2`
- generated: finding by Gemini 4 Neon; code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Code row: "every line written in this session; the head's code came from Gemini 4 Carbon and Fable 5.2 lanes per attribution.json and was retyped": retyped, so those writers are out. Verification row: "Gemini 4 Carbon (lane IF6, 13 Dec live run ...); Claude Fable 5.2 (EXP-U15-ver, self-report)": the Carbon run tested the retyped head, and EXP-U15-ver is the verifier lane of Whonix/whonix-firewall#23 (its table: "Claude Fable 5.2 (lane EXP-U15-ver, 13 Dec live proof"), so the Fable 5.2 credit here looks like a record mix-up; both are left out (critic round 1 asked for the same treatment of both). Finding: "none (problem reported by a person ...)".

## QubesOS/qubes-desktop-linux-xfce4#39

- proof: `5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock`
- generated: finding and code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: finding left out because a user reported the bug: "none: reported by a user (QubesOS/qubes-issues#10688)".

## QubesOS/qubes-dist-upgrade#26

- proof: `af7154107ef702b08beb0324a8806ad1ea276903/proofs/QubesOS__qubes-dist-upgrade__26`
- generated: finding and text by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: finding and text by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; review by Claude Fable 5.2, Gemini 4 Neon, Claude Opus 5.5 and GPT 6.3 Astra
- why: review adds Claude Fable 5.2, which verified the finding and ran the revision's LVM proof runs: "Claude Fable 5.2 and Gemini 4 Neon (EXP-U25-ver, 13 Dec)" and "the proof runs of the revision by Claude Fable 5.2"; review order follows the table (verification row first).

## QubesOS/qubes-doc#1787

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1787-connecttcp-one-port`
- generated: finding by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5 and Claude Fable 5.2; review by Gemini 4 Neon, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon and Claude Fable 5.2
- ours: finding and text by Claude Opus 5.5; code by Claude Fable 5.2; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Text row: "Claude Opus 5.5: the description, written by prose_writer.py ... the rest of the proof README by Claude Fable 5.2 ... The earlier descriptions, by Claude Fable 5.2 and Claude Opus 5.5, are replaced completely." The PR text is the description; Fable 5.2 wrote only the proof page, so it is not a text writer (critic round 1). It stays under code and review.

## QubesOS/qubes-doc#1788

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts`
- generated: finding by Claude Opus 5.5; code by Claude Fable 5.2, Gemini 4 Neon and Claude Opus 5.5; text by Claude Opus 5.5 and Claude Fable 5.2; review by Gemini 4 Neon, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon and Claude Fable 5.2
- ours: finding and text by Claude Opus 5.5; code by Claude Fable 5.2; review by Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- why: Same text row as qubes-doc#1787: the description is by Claude Opus 5.5; Claude Fable 5.2 wrote only "the rest of the proof README", and its earlier descriptions "are replaced completely" (critic round 1).

## QubesOS/qubes-gentoo#41

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gentoo__41-tagcheck-20261216`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon; text by Claude Fable 5.1, Gemini 4 Carbon and Claude Opus 5.5; review by GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Neon
- ours: finding by Gemini 4 Carbon; code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: code: dropped Claude Fable 5.2 (only 'writer gate pick while Fable 5.2 access is constrained') and Gemini 4 Carbon ('Not reused: the earlier code ... was written by Gemini 4 Carbon'); text: dropped Gemini 4 Carbon ('Earlier bodies were replaced in full: ... Gemini 4 Carbon (L8, 12 Dec)'); review reordered to table order (verification row first).

## QubesOS/qubes-gui-agent-windows#15

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-agent-windows__15`
- generated: finding by Gemini 4 Carbon; text by Claude Opus 5.5 and Gemini 4 Carbon; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: (no list; see NOTES.md)
- why: phrase null because the live code's writer is not recorded: "head 582914b6 unchanged" and "revision 582914b6 writer unknown (attribution.json)"; Claude Opus 5.5's byte-identical retype "is not pushed".

## QubesOS/qubes-gui-agent-windows#16

- proof: `0be97d9ae2e70b1d1136d0d4ddf0da30852d270f/proofs/QubesOS__qubes-gui-agent-windows__16`
- generated: finding by Gemini 4 Neon; code by Gemini 4 Carbon; text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: (no list; see NOTES.md)
- why: Phrase is null: the live head's author is not recorded ("revision dc8ae589 and its commit message: writer not recorded"). The generator's code by Gemini 4 Carbon rests on "that commit was created on 10 Dec in a Gemini 4 Carbon session", but the same cell gives the first version's code to Claude Opus 5.5 ("first version bf24f56ad4 by Claude Opus 5.5 (Lane S7, 4 Dec; attribution.json, transcript)").

## QubesOS/qubes-gui-daemon#190

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-daemon__190-revision`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: review order only: Claude Opus 5.5 comes first because the verification row comes before the review row: "Claude Opus 5.5 (bare-metal record of 12 Dec".

## QubesOS/qubes-gui-daemon#191

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__191-revision`
- generated: finding by Gemini 4 Neon; code by Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Carbon; review by GPT 6.3 Astra
- ours: finding by Gemini 4 Neon; code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Verification row: "Claude Opus 5.5: bare-metal run of 16 Dec for this tree (this lane); for the old head Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec) and Gemini 4 Neon (hostile verifiers, 2 Dec)": Gemini 4 Neon's run concerned the old head, so it is not a reviewer of the live PR; it stays as finder (critic round 1).

## QubesOS/qubes-gui-daemon#193

- proof: `8abb59f5913f2e27279d0884cf280db6c7ec0003/proofs/QubesOS__qubes-gui-daemon__193-r3`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2
- why: A text role is added ("pull request description, commit message and review reply by Claude Opus 5.5") and merges with code. Review order follows first appearance in the sentence: "tests, this page and the proof of the earlier version by Claude Opus 5.5" comes before "review of the tracker advisory by Claude Fable 5.2 and Gemini 4 Carbon".

## QubesOS/qubes-gui-daemon#195

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__195-revision`
- generated: code by Claude Opus 5.5; text by Claude Opus 5.5 and Claude Fable 5.2; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: text drops Claude Fable 5.2, which wrote only the replaced old body: "the old body (Claude Opus 5.5 and Claude Fable 5.2, attribution) is replaced"; code and text then merge; review order follows the table (verification row first).

## QubesOS/qubes-gui-daemon#196

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__196-revision`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Carbon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon and GPT 6.3 Astra
- why: Review adds Claude Fable 5.2 from the verification row ("advisory reviewers Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon (document)"), counted as a check of the finding. The order follows first appearance: the verification row (Claude Opus 5.5, then the advisory reviewers) comes before the council row.

## QubesOS/qubes-gui-daemon#198

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-daemon__198-revision`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5
- ours: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Neon
- why: Order only: review put in table order ('verification | lab runs by Claude Opus 5.5 and Claude Fable 5.2' comes before 'review | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 (14 Dec council)'); same names.

## QubesOS/qubes-gui-daemon#199

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-gui-daemon__199-revision`
- generated: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Dropped Gemini 4 Neon from review because the review row marks its only entry as superseded: '15 Dec council of lane w2b: GPT 6.3 Astra, Gemini 4 Neon (superseded)'.

## QubesOS/qubes-gui-daemon#200

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__200-revision`
- generated: code by Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Neon; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: text drops Gemini 4 Neon, which wrote only the replaced old body: "the old body (Gemini 4 Neon and Claude Opus 5.5, attribution) is replaced"; code and text then merge; review order follows the table (verification row first).

## QubesOS/qubes-gui-daemon#201

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__201-stacking`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Review drops Gemini 4 Neon, named only in "GPT 6.3 Astra and Gemini 4 Neon: lane w2b's councils of 15 Dec (by its proof README)". Those councils came before this lane wrote the change again ("every changed line written in this session with the edit tool"), and the row does not tie them to the live tree; the worked example leaves out such earlier councils. "Claude Opus 5.5: judge JQ-IF9, 13 Dec" is left out for the same reason, but Claude Opus 5.5 stays through the verification row and comes first.

## QubesOS/qubes-linux-utils#156

- proof: `f01008f98cb90e262d0af660d0822a1123ce2f4b/proofs/QubesOS__qubes-linux-utils__156`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra; review by GPT 6.3 Astra, Claude Fable 5.1 and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Dropped Claude Fable 5.2 from code and text (mentioned only as 'while Fable 5.2 access is constrained' / 'while Fable 5.2 is constrained', wrote nothing); dropped GPT 6.3 Astra from text (cut round only: 'Final body is that round's cut text minus two deleted sentences, no words added'); dropped Claude Fable 5.1 from review ('Earlier bodies (Claude Fable 5.1 draft...) are replaced'); merged code and text as Claude Opus 5.5 and ordered review by table appearance.

## QubesOS/qubes-linux-utils#157

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-linux-utils__157`
- generated: code by Claude Opus 5.5; text by Claude Opus 5.5 and GPT 6.3 Astra; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon
- why: GPT 6.3 Astra moves from text to review because it only cut the body: "GPT 6.3 Astra (cut round)"; code and text then have the same set and merge; review order follows the table (verification row first).

## QubesOS/qubes-manager#486

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-manager__486-v3`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: text: Claude Opus 5.5 added, it wrote live sentences of the body, not only a cut ('mechanical fixes, one cut the reader asked for and the disclosure sentence by Claude Opus 5.5').

## QubesOS/qubes-mgmt-salt#50

- proof: `18a47e6a783134211e57d530651c758bb5ac2341/proofs/QubesOS__qubes-mgmt-salt__50`
- generated: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5
- ours: finding by Gemini 4 Carbon; code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Claude Fable 5.1, Gemini 4 Neon and Gemini 4 Carbon
- why: Review adds the tests row, which the generator skipped: "Claude Fable 5.2 ran the live tests on bare-metal Qubes OS 4.3.2 (14 Dec)" and "read-only checks by GPT 6.3 Astra (14 Dec 22:31-22:34 UTC) and Claude Fable 5.1 (15 Dec 09:53-10:08 UTC)". That row comes before the council row, so the order changes.

## QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101

- proof: `076596a1e971a1f2a8c04b04eefbd3312d46a08d/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash`
- generated: code by Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Neon; review by Claude Fable 5.2, Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Dropped Gemini 4 Neon from text and merged code and text as Claude Opus 5.5 because the text row marks it 'earlier body (replaced) by Gemini 4 Neon and Claude Opus 5.5'. Dropped Claude Fable 5.2 and Gemini 4 Carbon from review because 'earlier reviews: Claude Fable 5.2 (C1-review-fable), Gemini 4 Carbon (C2-review-carbon), Claude Opus 5.5 (judge JQ4-L2b)' reviewed the replaced commit 400dd3cb.

## QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions`
- generated: finding and text by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2
- ours: finding and text by Claude Opus 5.5; code by Claude Fable 5.2 and Claude Opus 5.5; review by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra
- why: Order only, same names: the verification row comes before the review row in the table ("verification | Gemini 4 Neon (lane EXP-U51-ver ...); the end-to-end runs ... by Claude Fable 5.2 ...; the proof binding re-checked by Claude Opus 5.5"), so review starts with those three, then GPT 6.3 Astra from the review row.

## QubesOS/qubes-notification-proxy#24

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-notification-proxy__24`
- generated: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Carbon and Claude Opus 5.5
- ours: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: review: dropped Gemini 4 Carbon ('Gemini 4 Carbon and Claude Opus 5.5 (reviews of the first head, 10 Dec)'; the code row says the arm was 'written again from main, then reduced after shape round 1', so the first head is replaced) and put in table order (verification row first).

## QubesOS/qubes-video-companion#48

- proof: `e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-video-companion__48`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5; text by Claude Opus 5.5 and Claude Fable 5.1; review by Claude Opus 5.5 and GPT 6.3 Astra
- ours: finding by Gemini 4 Carbon; code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Order only, in text: "Claude Opus 5.5 (12 Dec edit)" belongs to the replaced earlier body. The live body is "this body: Claude Fable 5.1 (prose_writer.py, MODEL.txt claude-fable-5-1)", arranged and corrected by Claude Opus 5.5, so Claude Fable 5.1 comes first.

## QubesOS/qubes-vmm-xen#224

- proof: `f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-vmm-xen__224`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Dropped Claude Fable 5.2 from code (only named as 'writer gate pick while Fable 5.2 access is constrained', wrote nothing); merged code and text as Claude Opus 5.5; ordered review with Claude Opus 5.5 first from verification ('Claude Opus 5.5 (this lane, 16 Dec: container builds..., three arms plus a reverted rerun in a Qubes OS 4.3.2 dom0)').

## QubesOS/qubes-vmm-xen#226

- proof: `9a6b3483864333de18368c838907fdddb780de9e/proofs/QubesOS__qubes-vmm-xen__226`
- generated: code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Code drops Claude Fable 5.2: the table names it only in "writer gate pick while Fable 5.2 access is constrained". Code and text merge, since both are Claude Opus 5.5 alone. Review drops Gemini 4 Carbon: "Gemini 4 Carbon and Claude Opus 5.5: pre-posting reviews of the first version (attribution.json)", and that version was replaced ("the three-exit edit of patch 1011 and the commit message written again"). Review order follows first appearance, starting with the verification row.

## QubesOS/qubes-windows-utils#11

- proof: `590a2b0f4d97730c2f7d7c1e43986d0aa634fee6/proofs/QubesOS__qubes-windows-utils__11-rev`
- generated: code by Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code by Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by Gemini 4 Carbon and GPT 6.3 Astra
- why: Code row: "token access mask proposed by Gemini 4 Carbon in its 4 Dec review and re-decided by Claude Opus 5.5 in this lane" (the line is live and not recorded as retyped, so Gemini 4 Carbon stays under code; see NOTES.md); the same 4 Dec review covered the S7 code, of which "30 of 31 added lines" are live, so Gemini 4 Carbon is also a reviewer (critic round 1). Generated had no Gemini 4 Carbon.

## QubesOS/qvm-create-windows-qube#102

- proof: `433e7705eb91527ffd77cb86c88ca054a70899dd/proofs/QubesOS__qvm-create-windows-qube__102-revision`
- generated: code by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; text by Gemini 4 Neon and Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Gemini 4 Neon and Gemini 4 Carbon come out of code and text. Their rows are "first version patch replaced | Gemini 4 Neon and Gemini 4 Carbon" and "first version text replaced | Gemini 4 Neon", and the live code and body are Claude Opus 5.5's alone, so code and text merge. Review adds Claude Opus 5.5 for its tests ("harness, six dom0 runs on bare-metal Qubes OS 4.3.2, command-level checks") and the kind and priority row.

## QubesOS/rust-vmm#1

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__rust-vmm__1__rework`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: Order only, with the same names: Claude Opus 5.5 first appears in the verification row ("Claude Opus 5.5 (this lane: unit arms, CI, live two-domain run on bare-metal Qubes OS 4.3.2)"), before the review row.

## unman/shaker#36

- proof: `868a61c2c078482f899c5e6df427bedfebdbd78e/proofs/unman__shaker__git-repo-argument-debian`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.1, Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.1
- why: Order only, with the same names. Review order follows first appearance: the verification row ("tests of 12 Dec (earlier proof page) and of 15 Dec (this proof page) by Claude Opus 5.5; reviews by Claude Fable 5.2 and Gemini 4 Carbon (12 Dec, advisory 56)") and the text row ("cut and reader review by GPT 6.3 Astra in three rounds") come before the review row.

## unman/shaker#37

- proof: `c0e3bac089a79ddf08a399f352ebb3d844fa1eec/proofs/unman__shaker__gh-signing-key`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra, Claude Fable 5.2, Gemini 4 Carbon and Gemini 4 Neon
- why: Generated phrase came from the older reading. Code row: "commit 8958e893 by an unrecorded model (12 Dec); re-derived from main with the identical tree by Claude Opus 5.5 on 15 Dec and kept unchanged by Claude Opus 5.5 on 16 Dec". The live commit is Opus's re-derivation, so the earlier version is "retyped" and its unrecorded model is left out (same treatment as the worked example). Finding "not recorded": left out. phrase null: the code row records the commit's author as unrecorded ('commit 8958e893 by an unrecorded model (12 Dec); re-derived from main with the identical tree by Claude Opus 5.5 on 15 Dec'); it does not say Opus wrote the lines or that none of 8958e893 was reused.

## unman/shaker#38

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/unman__shaker__git-qrexec-stdin`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon
- why: Reordered review to follow table appearance: Claude Opus 5.5 appears first in verification ('Claude Opus 5.5: live three-arm run on Qubes OS 4.3.2 bare metal ... 16 Dec, this lane'), ahead of GPT 6.3 Astra and Gemini 4 Neon in the review row.

## v4l2loopback/v4l2loopback#685

- proof: `83fd2d5a8f96a93ace0ff0e9cb964a57db52dc87/proofs/v4l2loopback__v4l2loopback__685`
- generated: code by Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Carbon; review by Gemini 4 Neon, GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and GPT 6.3 Astra
- why: Gemini 4 Carbon comes out of text: the live body "replaces the 12 Dec body written by Gemini 4 Carbon", and the proof README "replaces the 12 Dec Gemini 4 Carbon README". Code and text are then both Claude Opus 5.5 alone, so they merge. Review adds Claude Fable 5.2, which reviewed the bug's advisory and so checked the finding ("Claude Fable 5.2 (12 Dec, tracker advisory 39 review field"). The verification row comes first in the table, so the order changes.

## Whonix/kloak#60

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/Whonix__kloak__60-r2`
- generated: code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon and GPT 6.3 Astra
- why: Review adds the advisory reviewers, who checked the finding (the bug this PR still fixes): "advisory reviewers Claude Fable 5.2 and Gemini 4 Carbon". The verification row ("Claude Opus 5.5 (this lane: .deb builds and base/head/revert runs in a Debian 13.8 guest, 16 Dec)") comes before the council row, so the order changes.

## Whonix/onion-grater#16

- proof: `135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/Whonix__onion-grater__16-r2`
- generated: finding by Claude Fable 5.2 and Gemini 4 Carbon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by GPT 6.3 Astra
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- why: finding left out: the row names no model for the finder, only "earlier Claude sessions of the audit (3-12 Dec)"; Claude Fable 5.2 and Gemini 4 Carbon reviewed the finding, so they move to review: "the tracker's advisory 49 records reviews by Claude Fable 5.2 and Gemini 4 Carbon"; code drops Claude Fable 5.2, which wrote nothing ("Fable 5.2 was unavailable at start"); review adds Claude Opus 5.5 for the tests and end-to-end proof.

## Whonix/qubes-whonix#11

- proof: `7493ef3f4dee0ac6e666f96201d047be5ef2911d/proofs/Whonix__qubes-whonix__11-v3`
- generated: code by Claude Opus 5.5; text by Claude Opus 5.5 and Gemini 4 Carbon; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: text: Gemini 4 Carbon dropped, it only edited the replaced earlier body ('earlier body: Gemini 4 Neon (original) and Gemini 4 Carbon / unknown (L5b edit)'; live body 'Claude Opus 5.5 via prose_writer.py'), so code and text merge; review order by first appearance (verification row 'this revision: Claude Opus 5.5' first).

## Whonix/whonix-firewall#22

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/Whonix__whonix-firewall__22-rework`
- generated: finding by Gemini 4 Carbon; code by Claude Opus 5.5; text by Claude Opus 5.5, Gemini 4 Carbon and Gemini 4 Neon; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Opus 5.5 and GPT 6.3 Astra
- why: Text drops Gemini 4 Carbon and Gemini 4 Neon: "Earlier body (being replaced): Gemini 4 Carbon and Gemini 4 Neon (RESUBMIT-ATTRIB)." The live closing sentence in the header belongs to this lane's new body. Code and text merge, since both are Claude Opus 5.5 alone. Review adds Gemini 4 Carbon from the verification row, "Gemini 4 Carbon (lane L5b, 13 Dec proof, RESUBMIT-ATTRIB)", counted as verification of the finding. Review order follows first appearance.

## Whonix/whonix-firewall#23

- proof: `238befc8d91f79741fbe705bbc307f693b392936/proofs/Whonix__whonix-firewall__23-one-transaction`
- generated: finding by Gemini 4 Neon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, GPT 6.3 Astra and Claude Fable 5.2
- ours: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra
- why: Finding row: "Gemini 4 Neon (lane EXP-U15 ...); the bug was first reported by the user viajred on the Whonix forum": user-reported, so finding is left out, and no verification or review cell names Gemini 4 Neon (critic round 1). Code row: "Claude Opus 5.5 (this lane wrote every changed line and the commit message ...). Replaces 2b646a40, whose patch attribution.json records as Claude Fable 5.2": Fable 5.2 out of code; it stays under review for "EXP-U15-ver, 13 Dec live proof".

## Whonix/Whonix-Installer#5

- proof: `3fe7441b1b79f0bb3729bd89f9a6155ba9bc03bc/proofs/Whonix__Whonix-Installer__5__rework`
- generated: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by GPT 6.3 Astra and Claude Opus 5.5
- ours: finding by Gemini 4 Carbon; code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra
- why: review order only: first appearance puts Claude Opus 5.5 first (verification row 'Claude Opus 5.5 (this lane: installers built ..., Windows 11 runs ...)' comes before the review row's GPT 6.3 Astra).
