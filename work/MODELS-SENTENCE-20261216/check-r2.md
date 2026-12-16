# Model lists to verify (MODELS-SENTENCE-20261216)

Each PR's closing disclosure sentence gets `(models: <list>)`. Each list below must follow these rules, checked against the PR's per-step model table:
1. Name only models whose work is in the version of the PR that is live now; leave out models of a replaced, retyped or not-reused earlier version, fallback turns that kept nothing, and review rounds that ended in errors or refusals.
2. finding: who found the bug if the table names it (left out when unknown or user-reported). code / text: who wrote the live patch / live PR body. review: critics only (cut-only rounds, reader tests, council or shape rounds, judges, verifiers, test runs that wrote nothing of the PR). A model that only cut or checked text goes under review, not text.
3. A Gemini or GPT model that wrote live code or text must stay in the list.
4. Roles with the same model set are merged ("code and text by X").

Under each list: the table rows (verbatim excerpts) it rests on. The full table of each PR is in the file named after `table:`, under /srv/lanes/MODELS-SENTENCE-20261216/work/tables/ (open it when an excerpt is not enough).

Round 2 covers only the lists changed after round 1 and four of the rejected points (RESPONSES.md explains each answer). Note: the rows excerpts are from round 1; the lists are current. Commit messages are treated as part of the code (see RESPONSES.md).

## QubesOS/qubes-core-admin-linux#251

list: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Carbon, GPT 6.3 Astra and Gemini 4 Neon

table: QubesOS__qubes-core-admin-linux__251.md

rows:
finding (left out): "no record names the model"
code: "Claude Opus 5.5 (this lane, 16 Dec: the change written again with the edit tool"
text: "Claude Fable 5.1 (prose_writer.py in a clean context" ... "Claude Opus 5.5 (this lane) restored the scope of one testing sentence"
review: "Claude Opus 5.5 (dom0 reboot of 12 Dec, lane L8-e2e-build-boot" ... "Claude Fable 5.2 (named in the review field of tracker advisory 32" ... "GPT 6.3 Astra (this lane: plan round 1, patch round 2, shape round 3 ship on tree 5ba87bf2"

## QubesOS/qubes-windows-utils#11

list: code by Claude Opus 5.5 and Gemini 4 Carbon; text by Claude Opus 5.5; review by Gemini 4 Carbon and GPT 6.3 Astra

table: QubesOS__qubes-windows-utils__11.md

rows:
finding: no finding row in the table
code: Claude Opus 5.5 (lane S7, 4 Dec, 30 of 31 added lines ...; token access mask proposed by Gemini 4 Carbon in its 4 Dec review and re-decided by Claude Opus 5.5 in this lane; two comment cuts and the commit message by Claude Opus 5.5)
text: Claude Opus 5.5 (prose_writer.py, clean context), cut-only round GPT 6.3 Astra; disclosure sentence by this lane
review: GPT 6.3 Astra: plan round 1, shape rounds 2-3 (ship, tree be4cfa3e), prose round 1 (cut-only)

## Whonix/whonix-firewall#23

list: code and text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra

table: Whonix__whonix-firewall__23.md

rows:
finding: 'Gemini 4 Neon (lane EXP-U15 ...); the bug was first reported by the user viajred on the Whonix forum'
code: 'Claude Opus 5.5 (this lane wrote every changed line and the commit message ...). Replaces 2b646a40 ... Claude Fable 5.2'
text: 'PR body: Claude Opus 5.5 ... cut-only round by GPT 6.3 Astra ... Proof README: Claude Opus 5.5'
review: 'Claude Fable 5.2 (lane EXP-U15-ver, 13 Dec live proof ...), Claude Opus 5.5 (this lane: ... live run ...)'; 'GPT 6.3 Astra (council ...: round 1 plan, round 2 patch, round 3 shape ...)'

## QubesOS/qubes-gui-daemon#191

list: finding by Gemini 4 Neon; code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra

table: QubesOS__qubes-gui-daemon__191.md

rows:
finding: "Gemini 4 Neon (fourth-pass hunt lanes, 2 Dec"
code: "Claude Opus 5.5 (this lane, RESUBMIT-V3-gui-daemon-2; every changed line written in this session"
text: "Claude Opus 5.5 (prose_writer.py, clean context" ... "cuts and reader test by GPT 6.3 Astra"
review: "Claude Opus 5.5: bare-metal run of 16 Dec for this tree (this lane)" ... "Gemini 4 Neon (hostile verifiers, 2 Dec)" ... "GPT 6.3 Astra (actual model gpt-6.3-astra): this lane's plan, patch and shape rounds 1-3"

## QubesOS/qubes-doc#1787

list: finding and text by Claude Opus 5.5; code by Claude Fable 5.2; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon

table: QubesOS__qubes-doc__1787.md

rows:
finding: Claude Opus 5.5 (lane EXP-U28
code: Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec): commit a7918c81 and its message ... Kept unchanged by this lane.
text: Claude Opus 5.5: the description, written by prose_writer.py ... the rest of the proof README by Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec)
review: Claude Fable 5.2 (lane EXP-U28-ver ... the Claude Opus 5.5 judge JQ-EXP-U28-DOC also re-ran the check ... GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5: council RESUBMIT-doc-1787 rounds 1 to 3 (plan, patch, shape with ship on tree a2102025, 14 Dec)

## QubesOS/qubes-doc#1788

list: finding and text by Claude Opus 5.5; code by Claude Fable 5.2; review by Claude Fable 5.2, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5

table: QubesOS__qubes-doc__1788.md

rows:
finding: "Claude Opus 5.5 (lane EXP-U28, session st_01a27016, 13-14 Dec"
code: "Claude Fable 5.2 (lane RESUBMIT-CODE-doc, 14 Dec): commit 8fd757e1 and its message"
text: "Claude Opus 5.5: the description, written by prose_writer.py in a clean context" ... "the rest of the proof README by Claude Fable 5.2"
review: "Claude Fable 5.2 (lane EXP-U28-ver, session st_01a27308" ... "GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5: council RESUBMIT-doc-1788 rounds 1 to 3 (plan, patch, shape with ship on tree 3f3e1257"

## QubesOS/qubes-desktop-linux-manager#368

list: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra

table: QubesOS__qubes-desktop-linux-manager__368.md

rows:
finding: left out: "none (problem reported by a person in QubesOS/qubes-issues#10117); attribution.json also lists Gemini 4 Neon (EXP-U15) for the finder lane"
code: "Claude Opus 5.5 (this lane: every line written in this session; the head's code came from Gemini 4 Carbon and Fable 5.2 lanes per attribution.json and was retyped, keeping its production behaviour)"
text: "Claude Opus 5.5 (this lane: FACTS.md, prose_writer.py draft, disclosure sentence); cuts by GPT 6.3 Astra (body round 1)"
review: "Claude Fable 5.2 (EXP-U15-ver, self-report); Claude Opus 5.5 (this lane, 16 Dec: CI per commit, arms, repeat runs, screenshots checked by eye)"; "GPT 6.3 Astra (this lane's council: round 1 plan, round 2 patch clean, round 3 shape ship on 7774fe9a; body round 1 clean)"
left out: "Gemini 4 Carbon (lane IF6, 13 Dec live run, per attribution.json)" and "Claude Opus 5.5 (judge JQ-IF6, 13 Dec, self-report)", both on the retyped old head

## QubesOS/qubes-gui-daemon#201

list: code and text by Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra

table: QubesOS__qubes-gui-daemon__201.md

rows:
finding (left out): "none (problem reported by a person: QubesOS/qubes-issues#10465)"
code: "Claude Opus 5.5 (this lane, RESUBMIT-V3-gui-daemon-2; every changed line written in this session"
text: "Claude Opus 5.5 (prose_writer.py, clean context" ... "cuts and reader test by GPT 6.3 Astra"
review: "Claude Opus 5.5: lock-screen frame captures on 4.3.20" ... "GPT 6.3 Astra (actual model gpt-6.3-astra): this lane's plan, patch and shape rounds 1-3"

## QubesOS/qubes-core-agent-windows#20

list: code by Gemini 4 Carbon; text by Claude Opus 5.5 and Gemini 4 Carbon; review by Claude Opus 5.5 and GPT 6.3 Astra

table: QubesOS__qubes-core-agent-windows__20.md

rows:
finding: not recorded (AI audit of qubes-issues#11363) [omitted]
code: patch: Gemini 4 Carbon (first version eedc8c3, 10 Dec, RESUBMIT-ATTRIB transcript match); applying omeg's one-line suggestion into head 5c563688: not recorded
text: text: Claude Opus 5.5 (prose_writer.py, 16 Dec); disclosure sentence and the two restorations after round 2 Claude Opus 5.5 (this lane); title: Gemini 4 Carbon (posted 10 Dec, unchanged; prose round PR-20-body-r2 round 1 made no cut)
review: build and live tests: Claude Opus 5.5 (lane L7-e2e-windows, 12 Dec, bare-metal Qubes OS 4.3.2); defect check of approved code: Claude Opus 5.5 (this lane); plan critique: GPT 6.3 Astra (council PR-20-body round 1 and PR-20-body-r2-plan round 1); text cuts and reader test: GPT 6.3 Astra

## QubesOS/qubes-core-admin#1022

list: finding by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon; code by Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; review by Claude Opus 5.5, Claude Fable 5.2, Gemini 4 Neon, Gemini 4 Carbon and GPT 6.3 Astra

table: QubesOS__qubes-core-admin__1022.md

rows:
finding: "Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (lane EXP-U5, 12 Dec"
code: "Claude Opus 5.5 (the production line and the test, 12 Dec, lane EXP-U5-ver); Claude Fable 5.2 (the fix commit's message"
text: "Claude Opus 5.5 (prose_writer.py in a clean context"
review: "Claude Opus 5.5 (live run of 12 Dec, lane EXP-U5-ver); Claude Fable 5.2 (unit arms and lint, 14 Dec" ... "Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon, GPT 6.3 Astra (council RESUBMIT-CODE-core-admin-w2c-PR1022"

## QubesOS/qubes-app-linux-usb-proxy#66

list: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra

table: QubesOS__qubes-app-linux-usb-proxy__66.md

rows:
code: Claude Fable 5.2 (EXP-U2-ver ... commit made in EXP-U2-sub (Claude Opus 5.5); commit split and the test commit's message by Claude Opus 5.5 (this lane), no code line changed
text: Claude Opus 5.5 (prose_writer.py, clean context); cut-only edits by GPT 6.3 Astra (rounds 1-3)
review: reproduced by Gemini 4 Carbon (lane EXP-U2 ... Claude Fable 5.2 (EXP-U2-ver ... per-commit unit re-runs, reverted arm and mypy by Claude Opus 5.5 (this lane, 16 Dec) ... GPT 6.3 Astra: plan round 1
finding (left out): reported by a person, librootorg (QubesOS/qubes-issues#11339, 4 Dec)
