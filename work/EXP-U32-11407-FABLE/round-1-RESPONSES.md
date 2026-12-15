# EXP-U32-11407, round 1 (plan): responses by the author (anthropic/claude-opus-5-5)

## Critiques received

| critic | usable | note |
|---|---|---|
| openai/gpt-6.3-astra | no | 182 bytes: one intent line, no BLOCKING/NON-BLOCKING/VERDICT sections; council.py: "failed or refused (0)". Counts as not done. |
| anthropic/claude-fable-5-2 | no | 184 bytes: one intent line, no sections; "failed or refused (0)". Counts as not done. |
| ai-gateway/gemini/gemini-4-neon | yes | 5 blocking, 6 non-blocking, "blocks submission" |
| ai-gateway/gemini/gemini-4-carbon | yes | 4 blocking, 6 non-blocking, "blocks submission" |

Both usable critiques are from one family (Google). Round 2 asks the same pool again; every point below is answered and the text was revised before round 2.

## ai-gateway/gemini/gemini-4-neon

BLOCKING
1. Trailer lines missing from the plan. Accepted. The body ends with the fold, then `Models used: ...`, then `Written with AI assistance.`; the checker's trailer rules pass (0 FAIL). The model line names every model per step from FACTS.md and the council record.
2. Untested scope; the qube-write-then-boot chain overclaimed. Accepted. Brief summary ends: "Not tested: real hardware, and booting a card that a qube wrote. The test cards were written on the KVM host, and a separate run showed a qube writing to an attached card." The steps now describe what was run (card prepared outside dom0, rebuild, reboot), and the qube's part is a separate line under them. The proof README lists every uncovered item. Rejected in part: `rtsx_pci` and the UKI image are not named in the visible text. D6 row 5 keeps one limitation sentence visible, and both items stay on the linked page.
3. Fix framing; the #255 boot excerpt in the fold. Accepted in part. The fold now holds only the bug trace (initramfs before and after the rebuild, then the stock boot). The fix paragraph is current state with no "revision" wording. Rejected: dropping the one visible sentence that the devices file in the initramfs makes dom0 ignore the card. Two runs show it (proof README rows "1, hostonly part of #255" and "2, hostonly copy"), and the revised commit builds a hostonly image byte-identical to the one built with 696df560 (REV-255-FABLE test-results.md, section 2), so the result holds for the PR as pushed. The text makes no SD claim for no-hostonly images.
4. Proof folder must be updated and published first. Accepted. The updated folder adds run 2 (empty slot during the rebuild, no-hostonly image, hostonly copy), the qube write run, an Anti Evil Maid section with permalinks to qubes-antievilmaid c085d776, a corrected "Not covered" list, drops the udev-rule arm, and maps lab paths and the qube name. The queue item makes publishing it a prerequisite; the judge fills `<PROOF_URL>` with its README permalink.
5. Title. Accepted. "dom0 boots a qubes_dom0 volume group from a second disk or SD card [sec:mid]" (66 characters before the tag), no mechanism clause. The volume group name stays because it is what the attacker has to create; "unencrypted" and the attacker are in the first lines of Brief summary.

NON-BLOCKING
1. Release line. Accepted: `qubes-core-dom0-linux-4.3.26-1`, `dracut-103-4.fc41` (two identifiers, W11); lvm2, kernel and Xen versions are in the proof README.
2. Physical attacker as a secondary point. Accepted; it is the last sentence of the second paragraph, after the qube grounds.
3. All five raw serial lines; scrubbing inside the fold. Accepted: Actual behavior shows the five lines verbatim; the checker's internal-name rules pass on the whole text, folds included. The `U32-` prefixes are printed by the published test program and stay verbatim, because changing logged lines would alter evidence.
4. Expected behavior. Accepted: "dom0 boots its own encrypted root and ignores the card, as the running dom0 does."
5. SD-route cause, both preconditions, workaround scope. Accepted: the second paragraph says why the reader stays in dom0 and both ways the SD driver gets into the initramfs (including "even if that card was removed again"); the second-disk route keeps its own line ("without step 3"); the workaround says it applies to the hostonly initramfs dom0 builds and can't reach the signed UKI. Rejected: the disk-move caveat. Default installs use `IDTYPE=crypt_uuid`, which stays the same when the disk moves (the #255 body says so); it matters only on unencrypted installs, which this issue isn't about.
6. D0 checks. Accepted. Checker: 0 FAIL, one WARN (S6 on the `Models used:` line, whose format is fixed). Sentence 1 has no identifier, no sentence has more than two, no dashes.

CHOICE (A with a shortened T2, `sec:mid`): matches the decision in PLAN.md.

## ai-gateway/gemini/gemini-4-carbon

BLOCKING
1. `Models used:` and disclosure after the fold. Accepted, as Neon 1.
2. Evidence tiers (qube write access, host-built cards, emulated reader); run every step as written. Accepted in part. Brief summary says the boot was shown under KVM with an emulated reader, that the cards were written on the KVM host and that a separate run showed a qube writing to an attached card; real hardware is named as untested, and Anti Evil Maid is marked "didn't test it" in its paragraph. The steps now follow the runs: step 1 names the script the runs used (`scripts/mkcard-c09.sh`), step 2 inserts the card, step 3 rebuilds with the card inserted (which is when `mmc_block` is loaded, as in run 1), step 4 reboots. Rejected: running a new combined qube-write-and-boot test in this lane. The brief asks for a text rewrite from verified facts; the gap is stated in the visible text, and a combined run can be its own item.
3. Revision diary, #255 SD fold scope, unscrubbed proof folder. Accepted. (1) No "revision" wording; the queue item tells the judge to edit only after the #255 push lands and to check that its hostonly images still carry the devices file. (2) The #255 excerpt left the fold; the visible sentence says what was tested: "With the file in the initramfs, the same card was ignored", which also covers the workaround. (3) The proof folder dropped the udev-rule arm, maps `e2e-exp-u32-target` to `target` and lab paths to `/lab`, `/work`, `/root/test`, has no "nested lab" wording, mentions KSM only with "no timing or memory result depends on it", fixes "Not covered", and passes the checker (0 FAIL).
4. Hostonly-specific Expected; identifiers in sentence 1. Accepted, as Neon NB4 and NB6. All four grounds sit in Brief summary (checker `security-grounds` passes).

NON-BLOCKING
1. Title without the cause clause. Accepted, as Neon 5.
2. Why the reader is in dom0, with a permalink. Accepted in part: the reason is in plain words in Brief summary ("only network and USB controllers are hidden from it"). Rejected: a second permalink in the issue; D3.7 allows one cause pointer, and the proof README carries the source details.
3. Physical access only as an out-of-scope note. Accepted in part: it is one secondary sentence after the qube grounds ("Someone with brief physical access can insert such a card too"). The brief asks for both attackers in the grounds, so it stays, without a security claim of its own.
4. Release line with fewer identifiers. Accepted in part: two identifiers (`qubes-core-dom0-linux`, `dracut`), the rest in the proof README.
5. D0 constructions from PLAN.md and the old body. Accepted: "gets its init run", the colon-label fragment and the identifier possessives are gone. `the SD card's qubes_dom0/root` stays only inside verbatim log lines.
6. Pointer brevity for the fix. Accepted: the disk-move paragraph is gone, the workaround names its scope in one sentence, and fix mechanics stay in #255.

CHOICE (A, shortened T2, `sec:mid`, the X list): matches the decision.
