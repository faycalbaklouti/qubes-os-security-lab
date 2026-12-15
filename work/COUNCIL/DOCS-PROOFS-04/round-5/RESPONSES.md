# Responses to council round 5 (prose, arbiter round), DOCS-PROOFS-04

Author: Claude Opus 5.5. Round 5 was clean: 3 valid critiques (GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon), 0 blocking points, all three "ready after the non-blocking changes". The skill says to follow the arbiter round, and that what ships is exactly the last round's artifact. So the accepted points below were applied, and round 6 reviews the exact final tree. Every point is answered.

## GPT 6.3 Astra

1. expire-on-resume, "With the stock package the rule stayed ... gone at the wake-up ...". **Accepted.** Now: "The test checks when rule A leaves QubesDB. With the fix, it left 0.9 s after the wake-up. In both stock runs it stayed for about the time it had left, more than three minutes." Numbers from the table on the page: 191.4 s and 187.1 s for 192.1 s and 187.4 s left. The nftables row and the packet counts stay visible.
2. features-request-events, "Both die". **Accepted.** "On stock, both the listener and `qvm-start-daemon` die with `LimitOverrunError`."
3. hvm-stubdom-netvm-change-v2, "It sends". **Accepted.** "The Fedora guest sends ..." (the Method section says the HVM under test runs the Fedora 44 template).
4. protect-backup-restore-tags, glossary term. **Accepted, following the arbiter.** All three critics take the readers' side here, and the council's terminology guide (DOCS.md section 6, citing the Qubes glossary) lists "interface qube" over "GUI domain". The lead now says "A compromised GUI domain (interface qube) ...". "GUI domain" stays the main term, because the linked issue QubesOS/qubes-issues#11323 and the `qvm.sys-gui*` formulas use it.
5. qmemman-balance-guards, "All three tests pass with the patch." **Accepted.** Deleted; the lead says that all three tests failed on the upstream code and passed with the patch.
6. zfs-remove-empty-parent, the held sentence. **Accepted.** "The pull request was ready, but we held it on 14 December 2026, when we stopped sending fixes without a security impact upstream."

## Gemini 4 Carbon

1. 1014 lead, "also". **Accepted.** The page's table shows that the stock disposable got `audiovm-dom0`, `audiovm-<QUBE>`, `guivm-dom0` and `guivm-<QUBE>`. The lead now says: "On `main` at the merge base of the pull request, a disposable got GUI and audio tags for two qubes. They were the system default, `dom0` (`guivm-dom0` and `audiovm-dom0`), and the test qube that its template names as guivm and audiovm."
2. protect-backup-restore-tags, glossary term: accepted, see GPT 4.
3. Code spans for branch, package, test, tag and commit names: **accepted** on every sentence and table row named (1011, 1015, 1014, 1017, 997, 703, 704, features-request-limit, backup-target-vm-hang, hvm-stubdom-netvm-change-v2). In 1014 and 1017, "the whole `main` qubes-core-dom0 package" became "the whole `qubes-core-dom0` package of `main`", so two code spans don't stand side by side. The two changed tables still fit the 390 px view (checked with the phone-width table check). The same applies to the eight other bare `release4.3` names in prose and in one table header on 1018, backup-target-vm-hang, features-request-events and hvm-stubdom-netvm-change-v2 (and the `v4.3.53` tag on backup-target-vm-hang).
4. Tense in the verification sections of 1014 and 997: **accepted.** 1014: "The "before" package came from `main` at `d6f47cb4` ... and the "after" package from the commit above." 997: "The server qube ran ... because the host had no uplink for qubes. The client had no net qube."
5. features-request-limit template list: **accepted.** Template names in code spans, and each item names the subset: "42 `supported-rpc.*` features". It doesn't say "of them", because the log (`part-a-u7-02.log`) gives `total_features`, `postinstall_requested` and `supported_rpc` as separate counts and doesn't say which one the third is part of.

## Gemini 4 Neon

1. Model lines. **Accepted.** Gemini 4 Neon completed a valid review in round 5, so all 22 pages now end "review by GPT 6.3 Astra, Gemini 4 Carbon and Gemini 4 Neon."
2. protect-backup-restore-tags, glossary term: accepted in the form GPT and Carbon proposed (both terms at the first mention). Switching every mention to "interface qube" is rejected: the page quotes the `qvm.sys-gui*` formulas and marmarek's issue, which use "GUI domain", and the policy rules it shows are written for that qube.
3. 1016, "the commit of the pull request" and "PR commit (`new`)". **Accepted.** The `new` variant is the head of the pull request with two commits (the page's variant table). Now "the head of the pull request" and "PR head (`new`)".
4. features-request-limit "of that kind": accepted, see Carbon 5.
5. features-request-limit bare-metal section. **Accepted.** `bm-swap-run.log` shows a stock run, then "patched files in place, qubesd active", then the request again. Now: "It ran on `qubes-core-dom0-4.3.53-1.fc41.noarch` with KSM off, first with the stock files." and "Then the patched files were put in place ([bm-swap-run.log](bm-swap-run.log)). With the 1024-entry cap the same request was rejected in 0.34 s."
6. features-request-limit "What was not tested". **Accepted.** "The tests did not run `/etc/qubes/post-install.d` inside a real template during an RPM or DEB package upgrade, with the `4.4.1` dom0 RPM installed. The stand-in was `qvm-features-request --commit` with 85 entries from an app qube. It was checked against the real feature counts of the four templates above, which have at most 83 requested entries against the cap of 1024."
7. 1014 lead (plural "qubes", "also"): accepted, see Carbon 1. The lead now names the one test qube.
8. zfs-remove-empty-parent "was on on this host". **Accepted.** "was enabled on this host".
9. Prepositional chains. **Accepted** for backup-target-vm-hang ("failed in the target qube's `dd`"), expire-on-resume (the three log files are now three sentences, each with one possessive), required-block-ro-and-busy ("When only the block-layer flag (`blockdev --setro`) makes the backend read-only, the qube's write reaches the backing file."), hvm-stubdom-netvm-change-v2 row 4 ("the guest's DHCP router is test-fwb") and protect-backup-restore-tags ("The qube outside the GUI domain's scope"). **Rejected** for "the PV vif of the guest itself" on hvm-stubdom-netvm-change-v2: that sentence already has one possessive ("the stubdomain's vif"), and a second one would go past the one-per-sentence limit of W12. "the success reply of qubesd" is not on the page (no match in the file), so there was nothing to change.
10. Code spans on features-request-limit, hvm-stubdom-netvm-change-v2 and 997: accepted, see Carbon 3.
11. Long hashes at phone width. **Rejected, with evidence.** At full resolution the 390 px render of 1014 shows `2e89e6fd39d43f5c2b0946dc061078a65109c60f` wrapped onto a second line ("...109c60" / "f"), not clipped. The render uses GitHub's own `github-markdown-css`, whose `.markdown-body` sets `word-wrap: break-word`. So inline hashes in paragraphs wrap on GitHub too. The clipped look came from the downscaled contact sheet. No hash was shortened.

## Also changed, for consistency with a round-4 fix

- hvm-stubdom-netvm-change-v2, "The behavior shows after `qvm-prefs <qube> netvm` is changed." (the base's wording) is now "The problem shows after `qvm-prefs <qube> netvm` is set to a new value." This is the reading that cleared GPT's round-4 blocking point 1 on the first-version page: without a value, that command only reads the property.

## Arbiter choices that keep a round-3 or round-4 decision

All three critics side with the author on these, so they stay: the two-sentence legend under the 1017 table, the qualified subjects of the leads, the untested-scope sentences of features-request-limit, and the exact identifiers in the verification sections.
