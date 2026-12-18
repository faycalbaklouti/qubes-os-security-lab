# Council DOCS-ADV-02-3-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 107 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 78 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV-02-3-A2/round-3/cut-docs.patch` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Two bulletins fix bugs that reports here describe:" WITH "Two bulletins cover bugs described here:"
- REPLACE "[All reports, by area](#all-reports-by-area) lists every page." WITH "[All reports, by area](#all-reports-by-area)."
- REPLACE "Ratings apply to the users of that software, and the ranking rule is the same as above." WITH "Ratings apply to users of that software. The ranking is the same as above."
- REPLACE "All 87 reports as of 18 December 2026, grouped by the software the bug is in." WITH "All 87 reports as of 18 December 2026, grouped by affected software."
- REPLACE "The table names newer patches, checked with strict `git am`, that replace older ones in `patches/`." WITH "These patches passed strict `git am` and replace older ones in `patches/`."
- REPLACE "Each running `qubes-guid` exits on the X error that follows. No qube can cause this, and the window managers tested don't produce that state, so there is nothing to do." WITH "Each running `qubes-guid` exits on the resulting X error. No action is needed: no qube can cause this, and the window managers tested don't produce that state."
- REPLACE "These runs are lab-assisted: a test script set the two properties, because no tested window manager publishes such a state. Xfwm4 4.18 and the other window managers tried in the lab didn't." WITH "These runs are lab-assisted: a test script set both properties because neither Xfwm4 4.18 nor the other window managers tested produced that state."
- REPLACE "Both reviews are complete. They covered models and source, not live tests." WITH "Both completed reviews covered models and source, not live tests."
- REPLACE "It re-ran the 17 specs (17 of 17), added four model tests of its own, agreed that nothing here belongs in folder `01`, and asked for wording corrections, which this page applies." WITH "It passed all 17 specs again, added four model tests, agreed that nothing here belongs in folder `01`, and requested the wording corrections applied here."
- REPLACE "They affect only disposables already waiting, and they heal once those are used." WITH "They affect only waiting disposables until those are used."
- REPLACE "The other fixes are robustness and build fixes." WITH "The other fixes concern robustness and builds."
- REPLACE "The unprivileged user account inside a Whonix or Kicksecure qube could tamper with files that helpers running as root trust." WITH "An unprivileged user in a Whonix or Kicksecure qube could tamper with files that root helpers trust."
- REPLACE "Whonix 18 and Kicksecure: an AppArmor escape inside the qube through PAM helper scripts, plus `corridor`, `hardened-kernel`, `scurl-download`, `kloak` and `live-config-dist` fixes (15 patches across 38 repositories)" WITH "Whonix 18 and Kicksecure: an AppArmor escape inside the qube through PAM helper scripts and other fixes (15 patches across 38 repositories)"
- DELETE "It needs the community template, which isn't installed by default."
- REPLACE "If you have an `archlinux` template, run the [self-check](#am-i-affected) and re-create its keyring as shown below." WITH "If you have an `archlinux` template, run the [self-check](#am-i-affected) and re-create its keyring."
- REPLACE "The page is here because Qubes OS doesn't ship Wyng, a third-party project, and issues no bulletins for it." WITH "The page is here because Qubes OS doesn't ship Wyng or issue bulletins for it."
- REPLACE "They are in this folder because these are third-party projects that Qubes OS doesn't ship." WITH "They are here because Qubes OS doesn't ship these third-party projects."
- REPLACE "Qubes core and dom0 tools: a compromised clock qube can stall time sync and pile up dom0 grant pages, plus fixes for the `gntalloc` limit, backup restore checks, device-name markup, `usb-proxy`, `qubes-video-companion` and Anti Evil Maid labels" WITH "Qubes core and dom0 tools: a compromised clock qube can stall time sync and pile up dom0 grant pages, plus other fixes"
- REPLACE "They are still worth fixing, because each one makes a dom0 tool fail, report the wrong result, or trust input it shouldn't." WITH "They are still worth fixing: each makes a dom0 tool fail, report the wrong result, or trust input it shouldn't."
- REPLACE "The same as upstream, not a new finding." WITH "Not a new finding."

### Reader

1. This rewrites 20 advisories and the index for findings outside the tracker's main Qubes security category. It explains which problems affect ordinary Qubes installations, which require optional software, and what users can do about them.

2. Some bugs disrupt normal Qubes use, such as preloaded disposables keeping old firewall rules. Others break security guarantees for users of particular software: Arch Linux templates ship a private signing key, Wyng can silently lose backup encryption, and split-gpg2 can allow RSA signatures without signing confirmation. The text doesn't state what was wrong with the previous documentation.

3. Each report now leads with the impact, affected configurations and recommended action. It distinguishes live tests from harness results, records upstream fixes and corrections, and links to supporting evidence. The index ranks default and optional installations separately.

4. A reader needs to know whether a finding affects their installation before deciding what to do. The distinction between the tracker's inclusion criteria and Qubes' own security policy also explains why this folder contains genuine security bugs alongside reliability fixes.

5. I'd check three things before merging:
   - Advisory 58 says the main folder covers only default installations. The index says default **or very common** setups. Which criterion applies?
   - The index's 30-minute disk-fill estimate for advisory 60 should retain the assumption of 12 GiB free and make clear that it was calculated, not measured live.
   - Advisory 58's opening workaround should include checking which key the decryption prompt names. The report itself explains why requiring confirmation alone is insufficient.

6. I would have skipped these sentences:
   - “It is still worth fixing.”
   - “They are still worth fixing, because each is a kernel bug on a path that another qube feeds.”
   - “The other fixes concern robustness and builds.”
   - “They are still worth fixing, because people install these packages to prevent exactly this kind of leak.”
   - “They are still worth fixing: each is code that trusts input it shouldn't, in tools people use around Qubes.”
   - “The ranking is the same as above.”

7. There is no section labelled “Testing and verification” in the supplied text. I'd open the Arch Linux before-and-after evidence and the Wyng test details because those findings warrant immediate decisions about trusted packages and backups. I'd leave the review records collapsed unless I needed to resolve a disputed claim.
