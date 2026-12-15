# Round 3 answers (DOCS-ADV-02-1), written 15 Dec 2026 by Claude Opus 5.5

Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon, F = the Claude Fable 5.2 slot (answered as Claude Opus 5.5); B = blocking, N = non-blocking; numbers follow the order in each critique.
Outcomes: fixed (in the page source or the shared control-flow text), rejected (reason and evidence), or kept (with the reason).
Upstream states re-checked on 15 Dec: GITHUB-SNAPSHOT taken 11:00:23 UTC (our items), anonymous API (6 items of others), docs/submissions.md of 07:25 UTC.

## Shared control-flow text (src/_controlflow.txt)

- G-B9 (Jinja2 "immunity", "proved immunity" on 01 02 03 06 11 12 13 14 20 21): fixed. Fable 5.1 rewrote the shared text on 15 Dec 09:57; it now reports the tested outcomes ("no tested template input executed code", "lxml rejected the tested external entities"). No "immun" or "prove" wording is left in any source.
- G-B10 ("never execute attacker code", "never divert RIP", "prove IOMMU sandboxing" on 05 06 10 17 18): fixed. The text says "No tested case executed attacker code" / "did not divert RIP in the tested cases"; lane-07 says the IOMMU assumption was checked and "the hardware behavior itself was not tested on a running machine".
- G-N18 (one visible sentence, inventory in the fold): fixed for lane-13, the only shared paragraph that still listed components in the visible part; the list moved to the top of the fold. The other lanes already say "the fold lists" or name only the page's own component.
- G-N6 part (15 vs 13 compiled objects, lane-11): fixed. The proof table lists 15 objects; 13 have no dynamic indirect call, db-core.o has one (the daemon's own watch callback) and the Rust object is covered by forbid(unsafe_code). The fold now says so (proof file verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md, lines 37-57).

## Page 01

- G-N2 (01 part: "genuinely affected", "Both reviewers reviewed it"): fixed by Fable 5.1 (15 Dec 09:59); neither phrase is left.
- G-N3 (first-pass warning repeated): fixed on 01 02 03. The H2 stays because its anchor is the base page's own heading; the paragraph that repeated the warning is gone (02, 03) and the warning sits only in the fold summary, split at the semicolon.
- N-N8 (#1015 proof link; "DisposableVM"): the proof was already linked under Fix. "Open in DisposableVM" is not a menu label in current Qubes OS (the shipped .desktop names are "View in disposable qube" and "Edit in disposable qube", grep of the upstream clones on the lab host), so the title and the H3 now say "the disposable setting"; the H1 keeps its old anchor. The QSB-047 title stays quoted as published.
- F-N1, F-N2, F-N3, F-N4: fixed by Fable 5.1 (placement reviews named, "are affected", empty sentence gone, "This audit's fix for expiring firewall rules (issue ...)").
- Own find: the lead said "Upstream treats the preloaded-disposable item as a security issue". The `[sec:mid]` tag is this audit's own title suffix; the maintainers' labels on #11372 are C: core, P: default, affects-4.3, needs diagnosis, pr submitted, and nobody but us has commented on #11372 or #1015 (snapshot 11:00 UTC). Fixed: "This audit reports ... upstream as a security issue ... No maintainer has answered either yet."

## Page 02

- G-B15, N-B1, F-B1 (model line): fixed. The round-3 input (built 03:44) ended "text by Claude Fable 5.2."; the source was corrected at 03:57 and now reads "text by Claude Fable 5.2 and Claude Opus 5.5", checked in the current build. Every other page's line was checked against the transcript record too (see the model record in SUMMARY.md).
- N-B2 (paranoid restore "not run end to end"): fixed. Lead, table, How it was shown and Corrections now cite proofs/QubesOS__qubes-core-admin-client__543 (bare metal, 12 Dec, stock client kept the tag and admin.vm.List worked, with #543 refused) and proofs/QubesOS__qubes-core-admin__1032-r2 (Qubes OS 4.3.2 in a virtual machine, 14 Dec, signed 4.3.55-1 let the restored qube list and create qubes, with #1032 the tag was refused and that restore exits 1 until the client skips the tag; an ordinary paranoid restore completed).
- G-B11 (net.fake-ip command presented as a check): fixed. It is now "On a throwaway test qube ... exits 0 and writes the bad value", followed by the verified unset command (`qvm-features -D`, the --unset/--default/--delete/-D option in qubesadmin/tools/qvm_features.py) and a pointer to the read-only item 4 of WORKAROUNDS.md section 3.
- G-N2 (02 part, `11317c` in visible prose): fixed; the patch is named by its purpose and linked.
- N-N4 (02 double parenthetical): already fixed before this round (no parentheses left in that sentence).
- F-N5 ("GUI domain"): fixed; "interface qube" throughout.
- F-N6 (maintainer answer on #11365): fixed; marmarek's answer is quoted in words with a link (issuecomment-7621362182), and the paragraph no longer calls the duplicate-IP item "clone-safe".
- Own finds: the workaround was still called "hardening, not a fix for a shown attack" although the attack is now shown live; removed (row added under Corrections). The sec tag belongs to #1032 only (#11358 and #543 carry bug:mid); the lead now says that. The "PGP-signed" sentence could not be re-checked (snapshot has no signature data, anonymous API quota exhausted): kept and listed in SUMMARY.md.

## Page 03

- G-B12 (count of the other items; collision test; update-text row): the count was already gone ("The other items on this page ..."), and the Fix table already had the update-text row. The collision test is now qualified: the `qubesctl` run with the fix was in a virtual machine (proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube, "Nested Qubes OS 4.3.2 under QEMU/KVM"), the stock collision run on bare metal.
- N-B3 (other items "source reading and unit tests"; "mixed-up Salt run"): fixed. The table, the device-name and `qubesctl` subsections and Corrections now cite proofs/QubesOS__qubes-desktop-linux-manager__366 (bare metal, 12 Dec 13:50 UTC: stock 4.3.26 showed a markup name as large red bold text in the devices menu of dom0, the PR showed plain text) and proofs/t6-live__mgmt-salt-disp-mgmt-name-collision (bare metal, 12 Dec 15:24 UTC: default Whonix pair never collides, same-class pair fails with "already exists", "No mixed-up states in any run"). "failed or mixed-up Salt run" is removed.
- G-B9 (03:84 "proved immunity"): shared text, see above.
- G-N3: see page 01.
- N-N2 (03 "upstream's intended design"): fixed ("the intended design upstream").
- F-N7 (lead omits the virtual machine): fixed.
- Status date: 15 December 2026; #11408, anaconda-addon#30, #11384, desktop-linux-manager#366, #11412 and mgmt-salt#50 are open in the 11:00 UTC snapshot, with no maintainer comment except marmarta's request on #366 (11 Dec) to test GUI pull requests on a real machine with screenshots, which the 12 Dec proof answers.

## Page 04

- G-N4 (lead subject; history folded together): fixed. Lead: "After you copy from a compromised qube once, it can later replace or erase ...". The first version's harness results and the withdrawn 8d1ecfd now sit in one fold under Verified fix; the visible verification describes only the current patch, with the injection and wipe shown by its own before/after tests (rebuild record rows "reply after paste is discarded", "empty stale reply keeps newer clipboard"). QSB-127 and the remaining one-hour reply stay visible.
- N-N2 (04 possessives on upstream): fixed (3 places).
- F-N8 (lead says update vs. testing repos): fixed. yum.qubes-os.org on 15 Dec 12:05 UTC: r4.3/current has qubes-gui-dom0 up to 4.3.18-1.fc41; current-testing and security-testing have 4.3.20-1.fc41. The lead says so and names both ways.
- F-N9 (34 vs 32): fixed. The rebuild record counts 22 test-xside + 3 double-buffer + 7 pacat + 2 pytest = 34 (logs/96-all-tests-on-git-am-tree.log); the maintainer re-run counts the 32 C checks and reports pytest_rc=0 separately (r4d-reverify.log line 16: "whole suite: PASS=32 FAIL=0 ... pytest_rc=0").
- F-N10 ("Under the right conditions"): fixed: "If you pasted in between, dom0 accepts that late answer" (the paste moves the stored time backwards, Technical details row 3; QSB-127 case "content injected after a paste").

## Page 05

- G-B10 (05 "never execute attacker code"): shared text, fixed ("no tested case executed attacker code").
- G-N5 (lead subject; "a qube behind the firewall"; results kept apart): fixed. Lead: "A firewall qube stops enforcing the per-qube firewall rules when its qubes-firewall service stops or restarts ..."; Severity row: "nothing in a qube behind the firewall can trigger it". Stop, restart and start-up results stay in separate rows and paragraphs.
- N-N7 (link into a closed fold): fixed; the Review records fold now names the fold in words.
- F-N11 (crash claim hedged in one place, stated in another): fixed with the evidence: the bare-metal proof at b9d14f2 (proofs/QubesOS__qubes-issues__11352/README.md line 22) killed the service with kill -9; the shipped package kept its tables and the restart added a second copy of the base rules. Both places now cite that run.
- F-N12 (which commit each count is for): fixed. The 26 is "26 passed, 4 subtests" on both patch files (r4-reverify.log lines 6-7); the 29/29 is the second review pass's count for the two current commits applied onto 573c5c0 (base page line 80). The rebuild record has "26 passed, 4 subtests" for the same tree, so 29/29 is attributed to the review pass and listed as not re-checked in SUMMARY.md.
- New since 14 Dec: ryrona2 commented on #11352 on 15 Dec 08:30 UTC (issuecomment-7728618887), favouring blocking all forwarding by default; one sentence and the link were added under Upstream discussion. The issue is still open (anonymous API, 15 Dec); its labels could not be re-read (API quota), so the "needs diagnosis" label is as of 14 Dec.

## Page 06

- N-B4 (Part 2 "source review only" in three places): fixed. Table, Affected shipped packages, Step-by-step Part 2 and Corrections now cite proofs/QubesOS__qubes-core-qubesdb__88 (bare-metal Qubes OS 4.3.2, 12 Dec, KSM off: 40,000 writes of 3,000 bytes grew the dom0 qubesdb-daemon of the qube from 2,124 to 124,000 KiB on a v4.3.4 build, and to 19,040 KiB with 5,592 entries with #88). Kept the limits: no dom0 OOM crash, queued-reply quota not exercised.
- G-N6 (lead; 15 vs 13 objects; recovery vs prevention): lead rewritten with the evidence status of each part (Part 1 inferred from the installed calculation, "a qube doing so was not shown"; Part 2 shown). The object count is fixed in the shared text. The table and the workaround already separate recovery from prevention ("None that prevents it. Recovery: ...").
- F-N13 (lead "can" without the qualifier): fixed ("can probably", with the reason).
- F-N14 ("Two checks cover this page" then "A separate check"): fixed: "Each part has its own check, below: the first for the QubesDB part, the second for the memory manager."
- G-B9, G-B10 (06 shared wording): shared text, fixed.

## Page 07

- N-B5 (present tense "The bugs are in upstream main (commit 36bffc2)"): fixed. Past tense for the audited commit; new paragraph: upstream fixed the header bug in 2.0.88, and upstream main at 7cf7339 (v2.0.89, checked in the lab-host clone on 15 Dec) still allows the option (src/gpg-common.h line 357, {"trusted-key", ...}); the 12 Dec proof's "main 2.0.89" column shows the trust change. Correction row added.
- G-N7 (49 bytes: distance vs size; "every version"; folds): fixed. "writes the rest of it at the wrong offset ..., up to 49 bytes past the end ... Each such write is at most 7 bytes" (split after k bytes writes 8-k bytes at offset 8k, end 7k+8 = 57 for k = 7; ASan "WRITE of size 7"). The sops sentence names the versions. The current test was already visible and the old commands folded with their base (1c1abb1 on 36bffc2).
- F-N15: fixed with the version names (2.0.87, upstream 2.0.89 and the patch, from the proof table's last row).
- F-N16: fixed; the two commits 1ab4b59 and 28c4b75 are named (patchstat.txt, rebuild record).
- Checked and kept: Technical details line numbers (209 on 36bffc2 and 207 on v2.0.87 are the opt_trusted_key entry of the allow-list).

## Page 08

- G-B8 ("Each test ..."; 0633-0636 mapping): the text-only test is attributed to the first draft (item 6: "The test of the first draft only checked the patch text. The rebuilt series tests the behavior."); "Each test" stays with its stated exception (0636 checks machine code), matching the rebuild record table. The fold now maps exactly: libvchan 0633, item 3 in 0634 and 0635, item 7 in 0636, item 8 dropped (rebuild record rows 30-33: "New patch 0633 (from 1203)" etc.).
- N-B6 (item 6 text-only test; "No Xen build was booted"): item 6 was already fixed as above (1017's test test_unreadable_opregion_register_grants_nothing is a compiled harness test in the rebuilt series). "No Xen build was booted" is corrected: proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm booted the shipped xen-4.19.6-7 under QEMU/KVM (Intel VMX) and QEMU TCG (AMD SVM) and showed the offset-0 write of item 1 (and an AMD guest crash). Its fix is a different patch from this series' commit 1: the series' 0308 is "x86/mm: account for the offset when performing subpage r/o MMIO access", the proof's 0308 backports 8f36bde2b2a1 with the offset fix and an AMD fix. So the page says item 1 was seen on the booted shipped Xen, a separate fix passed, and the commits of this series were not booted. Rejected part: the critique's claim that the proof booted this series' commit 1.
- G-N8, F-N17 ("The eight items below come from that audit"): fixed ("Seven of the eight items ... item 6 is not in its report").
- F-N18 (item 2 lacks its main sentence): fixed from the audit report C-02 (put_gfn missing on INVALID_MFN; rcu_unlock_domain missing on two early returns).
- F-N19 (note for item 1 filed under item 2): fixed ("For item 1, the upstream fix 8dbd9966f82f ...").
- N-N1, F-N20 (status date): 15 December 2026; vmm-xen#226 and qubes-issues#11369 open in the 11:00 UTC snapshot (a commenter offered on 15 Dec to test on a 12th-gen Intel laptop; no change for this page).
- N-N2 (08 "dom0's own xenstore"): fixed.
- N-N4 (08 41-word sentence with 6 code spans): split into three sentences, the separate patch linked.
- Kept: "Upstream Xen fixed this in 4.20" (base page line 58; the proof's "4.21+" refers to 8f36bde2b2a1, the AMD/partial-page fix). No Xen clone on the lab host to check tags, so this is listed as not re-checked in SUMMARY.md.

## Page 09

- G-N9 ("every Linux qube"): fixed ("Linux qubes that run the Qubes GUI agent", "Linux qubes with the GUI agent run this helper"). The source-tag check and the untested binary stay distinct; the opt-in clipboard check is kept.
- N-N6 (09 present tense on a mutable branch): fixed. "The audit found the bugs in upstream main at commit 2ff799a, version 4.4.2. That was still the latest commit of main on 15 December 2026" (lab-host clone fetched 15 Dec; gui-agent/vmside.c:2684 still declares Atom new_state_list[12]).
- F-N21 ("no such control on Qubes OS 4.3.2" vs "no live test"): fixed ("for the Fedora builds that Qubes OS 4.3.2 ships").
- F-N22 (test status of 2b814c9): fixed. The tracker has no test run of 2b814c9; it appears only in verification/03 (third review, source, "Status as of remote 2026-11-30 00:10 UTC at gui-agent 2b814c9") and verification/adversarial-review/03-gpt62-astra (source, "reconnect not exercised live"). The page says so.
- Status date: 15 December 2026 (gui-agent-linux#280 open in the snapshot).

## Page 10

- N-B7 ("Not reproduced on a live Qubes system"): fixed. Table, Upstream and Corrections now cite proofs/t6-live__stubdom-xen-pt-patch0005 (bare-metal Qubes OS 4.3.2, committed 12 Dec 15:44 UTC, xHCI passed through to an HVM qube: with the shipped xen-hvm-stubdom-linux-4.3.4-1.fc41 a 4-byte BAR write took effect only after a COMMAND rewrite; with xen_pt-patch0005-fix.diff alone it moved at once). The page says "a fix of 0005 alone", because the proof tested its own diff, not commit 5c422cc as such. The suspend panic, libvirt and proxy items stay "not reproduced live".
- G-N10 (repeated lead in the summary): fixed; the summary now gives where each bug lives.
- N-N3 ("security-critical machine", twice): fixed; the lead says "they can crash dom0 or the tools that run qubes", and the summary no longer repeats it.
- N-N5, N-N6 (multi-repo inventory; present tense): fixed with a three-row table of audited commits under "The audit found the bugs at these commits".
- F-N23 (7.3.6 vs the 6.18 dom0 kernel): fixed from the kernel rebuild record (line 52: "All five kernel patches also apply with fuzz 0 to 6.18.63, the line dom0 runs (dry run only; not built or tested there)").
- G-B10 (10 IOMMU "prove"): shared text, fixed.
- Checked and kept: the review credit "Claude Fable 5.1" is right (second-pass ledger rows LXV-01, -02, -11: "anthropic/claude-fable-5-1 after Claude Fable 5.2 refused").

## Page 11

- N-B8 ("not a number" abort not reproduced, three places): fixed. Table, the item, Upstream and Corrections now cite proofs/QubesOS__qubes-core-admin-linux__250 (bare-metal Qubes OS 4.3.2, 12 Dec: with base a2ff2c3 a template printing nan made the terminal run crash with "ValueError: cannot convert float NaN to integer", exit 1, and --just-print-progress reported the update as failed, exit 26; with the PR both templates ended "no updates", exit 0). The page says the run used the vmupdate code of upstream main that #250 starts from (the proof extracted it from RPMs built from main, since the PR doesn't install on a 4.3 dom0).
- G-N11 ("GUI qube"; "stops starting"; update-progress vs download-status): fixed ("interface qube"; "fails to start"; "The download-status code of qubes-dom0-update is not in 4.3.2"). The H3 rename loses no base anchor (anchors check OK).
- N-N5, N-N6: the audited commits are a two-row table in past tense.
- G-B9 (11 Jinja2): shared text, fixed.
- Kept: "the other items were not reproduced live". The second-pass sweep reproduced the dotted-name and control-character items offline with the real store code of v4.3.53 (k9-fable.md, Advisory 04, "Offline real-store run"), which the Review records fold already says.

## Page 12

- N-B9 (stale qvm-template-repo-query point; "no live reproduction"; "A truncated restore from start to finish was not shown"): fixed. The open point is now recorded as fixed since the first version: the rebuild record (qubes-core-agent-linux summary.md lines 22 and 42) says the first version's read -r -a split read only the first line of mirrors and that a4db205 keeps the old split with set -f, guarded by test_030_mirror_urls_on_several_lines. The table, the tar2qfile item, Upstream and Corrections now cite proofs/QubesOS__qubes-core-admin-client__545 (bare metal, 12 Dec 12:17-12:20 UTC: --verify-only accepted a backup without private.img and one with a corrupt firewall.xml.000 with stock 4.3.36, exit 1 with a release4.3 port of #545) and proofs/QubesOS__qubes-core-admin-client__545-truncated-chunks (Qubes OS 4.3.2 in a virtual machine, committed 12 Dec 17:16 UTC: a backup missing one data chunk restored with exit 0 and incomplete data; with #545 plus commit 553dbb3 both truncated restores failed). The run with the port is described as "with pull request #545", as the proof itself does.
- G-B14 ("Four patches ... with verified successors"): fixed: "Four patches in this repository. The Salt fix has no effect until its callers check the result." The unconfirmed restore overlap stays stated under Verified successors.
- G-N10 (repeated lead in the summary): fixed; the summary now names the affected tools.
- N-N5, N-N6: audited commits as a four-row table, past tense.
- F-N24 (no commit named for the qvm-template fix): fixed. It is in commit 1, e602ba5, whose message lists "qvm-template: resolve key paths and require them to stay inside the repo-templates keys directory" (patches/qubes-core-admin-client.patch, hunk at qubesadmin/tools/qvm_template.py).
- G-N2 analogue on 12 ("Both reviewers reviewed it"): fixed ("its reviews are listed under Review records").
- G-B9 (12:116 "proved immunity"): shared text, fixed.

## Page 13

- G-N12 ("several robustness bugs"; "leave the other qubes allowed"; "What reliably leaks is 4 bytes"): fixed with the suggested wording (lead "malformed requests can interrupt the proxy"; "refused the named qube and left the access of the other test qubes unchanged", which matches the parser test of 15 Dec 03:31 UTC in tmp/u2f_policy_test.py; "The test consistently exposed 4 bytes"). The four rules and the parser result stay; the workaround link stays near the top.
- N-N4 (13 cleft; 36-word workaround sentence with 5 code spans): fixed. The cleft is gone, and the sentence now ends at "for each of the four services below"; the service names are only in the policy block.
- N-N5, N-N6: audited commits as a two-row table, past tense.
- N-N1, F-N20: status date 15 December 2026 (nothing upstream was sent for this page).
- G-B9 (13:122 "proved immunity"): shared text, fixed.
- Own find: "both reviewers reviewed it" also stood here; replaced by a pointer to Review records.

## Page 14

- G-N13 ("The one policy gap"; "The list of allowed elliptic curves is skipped"; the fingerprint precondition): fixed. "The signing helper has one dom0 policy gap ... when another rule allows the helper"; "Split-GPG2 skips its check against the list of allowed elliptic curves for one curve flag, when key generation is allowed" (the generation permission and the curve list are named as two controls); the fingerprint item states the precondition (a broad rule allowing the helper plus a deny rule for one key).
- N-N3 ("the two more serious bugs"): fixed; the two classic Split-GPG bugs are named by effect.
- F-N25 (no action for deny-rule users; past tense for shipped behaviour): fixed. The fingerprint item is in present tense (upstream qubes-app-linux-gpg-sign main 22cf787, line 71: "Sanitize the fingerprint and convert it to uppercase") and ends with the action "list the keys a qube may use in allow rules instead of denying single keys". "Add both spellings" was not taken, because mixed-case spellings also convert. Kept: the long-user-ID item stays in the base page's past tense, since its current upstream behaviour was not re-checked.
- Status date: 15 December 2026 (#11366 open in the 11:00 UTC snapshot).
- G-B9 (14:100 "proved immunity"): shared text, fixed.

## Page 15

- G-B1 (anonymity claim and the VPN chain): the self-check text already explained the chain (Fable/Opus edit of 15 Dec 03:57); the lead and summary now say the traffic "bypasses Tor and can leave with your real address" / "no longer goes through Tor", which is what the routing implies without claiming a capture; the table already says the tests used stand-ins. The fix section now describes the chain check and the opt-out of the current commit.
- N-B10 (patch commits misdescribed): fixed from the patch file: commit 1 af9bb85 ("enforce Whonix-Gateway NetVM, restrict DispVM policy, fix tags and inherited whonix-default-gw"; files 80-whonix.policy, qubeswhonix/__init__.py, a qubes.exc stub, tests) makes the four changes, including "reaches one through its own NetVM chain" and "whonix-allow-clearnet-netvm=1 turns the check off"; commits 2-4 (8a6dfac, 003a0ae, c988068) are the page 03 fixes, now linked.
- G-N14 ("under Am I affected?."): already fixed before this round (the lead links the section).
- N-N4 (15 39-word sentence): already split before this round (three sentences).
- F-N26 (was the self-check run?): run on 15 Dec on a standing lab dom0 (boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7, qubes-core-dom0-4.3.53-1.fc41): exit 0, a NAME/NETVM table of the anon-vm qubes. The page says it was run and what it prints; the lab qube names are not published.

## Page 16

- N-B11 (outdated live count): fixed. The table, the signal-killed item, Upstream and Corrections now cite proofs/QubesOS__qubes-core-qrexec__256 (bare metal, 12 Dec: caller of a killed handler still waiting at 60 s with stock 4.3.15, "Request refused" after 4 s with the PR; unknown ident logged as an unrelated slot's ident by stock, as received by the PR). The proof's limit is kept: the read past the 256-slot table was not reached live (dom0 grant limit after about 30 pending asks), only the PR's tests cover it.
- G-N15 (lead split; "remove the temporary file of each other"; name the live command-line failure): the lead was already split; the review point now says "delete each other's temporary files"; the table names the --path crash.
- N-N6 (16 present tense on 662cbf0): fixed ("The audit found the bugs ... at commit 662cbf0, version 4.4.2").
- Status date: 15 December 2026 (core-qrexec#256 and #262, qubes-issues#11399, #11331 and #11378 open in the 11:00 UTC snapshot).

## Page 17

- G-B13 ("The one real problem found in this daemon is different"): already fixed before this round (the sentence is gone; the growth points to page 06 and the leak to page 18).
- G-N10 (repeated lead in the summary): fixed; the summary keeps what QubesDB is and where the other findings are.
- G-B10 (17 "never divert RIP"): shared text, fixed.
- Status date: 15 December 2026 (core-qubesdb#88 and #89 open; #86 merged, as the page says). New: proofs/QubesOS__qubes-core-qubesdb__89 is a bare-metal regression run of #89 (12 Dec, no user-visible effect by design, error paths not triggerable live); one sentence and the link were added, and "Not reproduced on a live Qubes system" stays true for the page's own items.

## Page 18

- G-B7, F-B2 (byte range 45-56 vs 35-45; qubesd vs qubesdb-write; "not kernel addresses or secrets"): fixed. Lead and summary now give the count from the page's own header layout: 65 bytes minus the length of the entry name (path[63] is forced to NUL, so path[L+1..62] plus 3 padding bytes), which matches Trace 15 exactly (/qubesdb-leak-poc, 17 characters, 48 bytes), and "35 to 56 bytes on the entries tested" (35 in the control-flow harness, 45 in Trace 26, 48 in Trace 15, 56 under MSan). The summary says not every byte is non-zero (Trace 15: 29 of 48). The qubesd wording was already fixed before this round ("The source shows that qubesd builds these headers in normal use ... The live captures used qubesdb-write"), and the lead already said "The captures showed ... no kernel addresses or secrets". Correction row added.
- G-N16, F-N27 (memset count as a self-check): fixed; the page says the package version decides and that the symbol count alone does not show whether the header is cleared. The inlining guess of F-N27 was not added, because it was not measured.
- F-N28 (bold "We did not disable ..."): fixed.
- N-N5 (18 identifiers in visible prose): kept in the Fix section, where the identifiers name the exact changes a maintainer checks; the user-facing explanation is in the lead and summary without them.
- Status date: 15 December 2026. yum.qubes-os.org r4.3 on 15 Dec: current tops out at qubes-db-libs-4.3.3-1.fc41, current-testing has 4.3.4-1.fc41; "still so on 15 December 2026".
- G-B10 (18 "never divert RIP"): shared text, fixed.

## Page 20

- G-B2 ("No calling qube controls their outcome"; direct case; receiving-system requirement): the prompt qualification was already limited to the two prompt cases before this round, and the lead already states the receiving-system requirement ("the other system accepts the caller for more than one of them"). The direct @dispvm:uuid: case now has its own sentences: its precondition (a deny rule naming the template by UUID, written by no tool) and its demonstrated effect (live record, H02-04 (a): "the call to @dispvm ran in a new disposable").
- G-B3 (search misses dom0-target rules): already fixed before this round ("The search misses deny rules that name dom0 itself as the target, so check those separately").
- G-B4 ("936 combinations -> 163 bypasses"): fixed. "Of 936 combinations it flagged 163 as deny bypasses before the fix, and 0 with the older combined patches", next to the existing note that the live check found no bug in one shape; the older-patch commands are labelled as such ("These commands check the older combined patches, not PR #263").
- G-N17 (filter output): already fixed before this round (the 28-line observation).
- N-N1, F-N20: status date 15 December 2026 (core-qrexec#263 open, #260 closed, #250 open as draft, qubes-issues#11367 closed, #10913, #10914 and #11017 open: snapshot and anonymous API, 15 Dec).
- N-N4 (45-word sentence quoting marmarek): kept; the length comes from the verbatim quote, which stays exact.
- N-N6 (origin/HEAD 662cbf08f743): fixed ("the audited commit 662cbf08f743", twice), correction row added.
- F-N29 ("All of them are confirmed"): fixed ("The four bugs below were confirmed ... The interface-qube item is intended behavior").
- F-N30 (fold framing intended behaviour as an attack): fixed ("By design the interface qube answers the prompt. It can answer allow:vault ..."; "observed live ... approved the call ... on its own").
- Severity row: "tagged [sec:mid] upstream" now says it is the tag of this audit's pull request.
- Lead: "installs in virtual machines" added, matching How it was shown.
- G-B9 (20:218 "proved immunity"): shared text, fixed.

## Page 21

- N-B12 (evidence described as a direct call only, three places): fixed. Lead, table, summary, "What was shown and what was not", Fix and Corrections now cite proofs/QubesOS__qubes-desktop-linux-common__84 (bare metal, 12 Dec 11:00 UTC: with main 992d022c, qvm-features menu-items "../../<other qube>/apps.icons/org.mozilla.firefox.desktop" then qvm-appmenus --update re-tinted the other qube's Firefox icon from blue to red; with PR head 4f674781 unchanged; ordinary entries still worked). The caveat stays: dom0 set the feature in every test; the Admin API path of a management qube and backup restore were not run, so the rating and folder stay.
- F-N31 (why #11324 was closed as not planned): fixed. Our own account closed it on 4 Dec 15:08 UTC (events API, state_reason not_planned; andrewdavidwong then labelled it "R: self-closed"), with the reason quoted in words and linked (issuecomment-7415412088).
- G-N14 (21 "under Am I affected?."): already fixed before this round (the lead links the section).
- G-B9 (21 Jinja2): shared text, fixed.

## Page 22

- G-B6 ("needs a PV guest with two or more vCPUs"; crash stated as fact): the lead already named both cases before this round, and the fold already framed the crash as the third-pass analysis ("By that analysis ... That effect was not shown"). Kept unchanged; the model trace stays.
- F-B3 (lead, table and workaround vs the body on who can trigger it): fixed. Lead: "no app qube of a default Qubes OS installation can trigger it"; Threat model row: "No default app qube can issue the call. Two compromised helper domains could."; Workaround row: "For the helper-domain case only the patch helps" (the body already says "Full remediation requires patching Xen"). Correction row added.
- F-N32 ("confirmed unpatched by XSA-535"): fixed ("XSA-535 does not fix it").
- N-N5 (22 identifiers): kept; the identifier-heavy material is in the Technical details fold, and the visible text names the behaviour.
- Status date: 15 December 2026 (not sent upstream; nothing to re-check).

## Page 23

- G-B5 ("Every released version has these bugs"; "All three mechanisms were confirmed in the live 4.3.18"): the first sentence was already gone before this round ("No released version is known to have the fixes ..."). "Who is affected" now says the three code paths are the same in the installed 4.3.18, in v4.3.19 and in main at 9d1dc9648e7f, that only the tray-icon test ran on a live desktop with a separately built daemon, and that the installed 4.3.20 package sent zeros there. The applicability sentence is a plain fact, with no inference.
- N-B13 (At a glance and summary overstate the leak; package identity; origin/HEAD): fixed. Table: "On bare metal, a daemon built from upstream main sent the 4 stack bytes. The shipped 4.3.20 package sent zeros." Summary: "leaves 4 bytes ... unset, so whatever dom0 stack memory sits there goes to the qube". Only the three code paths are claimed to match; origin/HEAD is replaced by "the audited commit"; upstream main is 4d8c251 after a fetch on 15 Dec.
- N-N9 (a tested one-line audio check): added. qvm-ls --raw-data --fields NAME,AUDIOVM | grep -v -E '[|](dom0|-)$' printed 0 of 27 lines on the standing lab dom0 (boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7), which has no audio qube (its AUDIOVM values were 26 "dom0" and 1 "-"). The page says what it printed there; the base command stays verbatim.
- F-N33 ("also sends it 4 bytes"): fixed ("also sent the qube 4 bytes").
- F-N34 (popup over the panel shown only in a harness): fixed ("In a test harness, a popup of a qube covered the top panel of dom0").
- F-N35 (inference from patch applicability): already removed before this round.
- N-N1, F-N20: status date 15 December 2026; ten open pull requests of this audit in qubes-gui-daemon in the 13:08 UTC snapshot (190, 191, 193, 195-201); gui-daemon#193 and #198 open; qubes-issues#11368 open.

## All pages

- N-N10 ("At a glance" wraps next to the wide date column): fixed on all 22 pages. The header is now "| Status | 15 December 2026 |", the form Fable 5.1 had used on page 01; the inline anchors in the header cells of 02 and 03 stay. No heading changed, so no anchor changed.
- N-N1, F-N20 (status dates): every table now says 15 December 2026. Our cited items were re-read in the GITHUB-SNAPSHOT of 15 Dec (11:00 and 13:08 UTC) and the items of others through the anonymous API on 15 Dec; only qubes-issues#11352 and #11369 had new comments (a community member, no maintainer decision), and no state changed.
- G-N1 (symptom and action first, the two-column table, folder placement after the user action): kept as the critic recommends; on every page the first paragraph says what breaks and what to do, the second gives the threat-model verdict (with the four grounds where a report of this audit carries a sec tag), then the table.
- G-N3: see page 01.
- Choice statements: GPT's CHOICE (keep the symptom-first layout, short tables, folded records, exact commands, actual test conditions, both resolutions on page 05) is what the pages do. Gemini Neon's note on keeping self-check commands verbatim while explaining their output is followed on 20 and 23. The Fable slot's note on page 05 (leave the code-or-docs choice to the maintainers) stands.
