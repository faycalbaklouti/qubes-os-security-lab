# Council DOCS-PAGES-A2-5, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs__not-sent-accounting-2026-12-12.md: openai/gpt-6.3-astra | 32 cuts applied, 0 not found | - | - | 54 s |
| reader docs__not-sent-accounting-2026-12-12.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut docs__baremetal-xen-419-verification-2026-12-11.md: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 61 s |
| reader docs__baremetal-xen-419-verification-2026-12-11.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs__not-sent-accounting-2026-12-12.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-5/round-1/cut-docs__not-sent-accounting-2026-12-12.md` (32 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The page records the state on 12 December 2026. For the current state of every issue and pull request we opened, see [submissions](submissions.md)." WITH "For updates since 12 December 2026 on all our issues and pull requests, see [submissions](submissions.md)."
- REPLACE "Words used below:" WITH "Status key:"
- REPLACE "**Not sent** means we decided not to submit it, for the reason given." WITH "**Not sent**: we decided against submission for the reason given."
- REPLACE "**In test** means it was being run end to end on bare-metal Qubes OS 4.3.2 on 12 December, and the decision follows from that run." WITH "**In test**: end-to-end testing was underway on bare-metal Qubes OS 4.3.2 on 12 December. The result determines whether to submit."
- REPLACE "**Covered** means an upstream artifact or an upstream commit already carries the change." WITH "**Covered**: an upstream artifact or commit already carries the change."
- REPLACE "**Would justify a submission** means the fix may be worth sending, but only after the live run described in that row." WITH "**Would justify a submission**: worth considering only after the specified live run."
- REPLACE "not comfortable taking the patches under his name; earlier, in" WITH "he was uncomfortable doing so; earlier, in"
- REPLACE "Anonymous kernel RFCs therefore need someone else to adopt them, which makes the bar for sending one high." WITH "Anonymous kernel RFCs need someone else to adopt them, so the bar for sending one is high."
- REPLACE "The kits had a review and a hostile second review on 12 Dec, against" WITH "The kits underwent review and hostile re-review on 12 Dec against"
- REPLACE "Needs a compromised stubdomain (that is, a QEMU escape first) or a real AER event, and the effect is availability only." WITH "Needs a compromised stubdomain (a prior QEMU escape) or a real AER event. Availability only."
- REPLACE "A real allocator bug in PV kernels, and Qubes dom0 is PV." WITH "Allocator bug in PV kernels, including Qubes dom0."
- REPLACE "The bug is in a Qubes-only suspend patch (`QubesOS/qubes-linux-kernel`), not in mainline." WITH "The bug is in a Qubes-only suspend patch (`QubesOS/qubes-linux-kernel`)."
- REPLACE "This is the reason already recorded for `kit-05`, and it now covers these files too" WITH "The same reason applies to `kit-05` and these files"
- REPLACE "Each of these carries `Upstream:` trailers: they backport fixes that upstream QEMU already has to the QEMU 9.0.2 that Qubes R4.3 stubdomains use, so there is nothing new for `qemu-devel`." WITH "Each carries `Upstream:` trailers and backports existing QEMU fixes to QEMU 9.0.2 in Qubes R4.3 stubdomains. Nothing is new for `qemu-devel`."
- REPLACE "These are our own changes, not backports. `0020` is in a device Qubes never creates (`usb-uas`)." WITH "Both are original changes. Qubes never creates the `usb-uas` device affected by `0020`."
- REPLACE "The bundled issue `QubesOS/qubes-issues#11326` was closed by us on 4 Dec without a maintainer reaction." WITH "We closed the bundled `QubesOS/qubes-issues#11326` on 4 Dec without a maintainer response."
- REPLACE "What a live run would have to show before a PR is worth sending" WITH "Live evidence needed to justify a PR"
- REPLACE "Qubes fixed the surface release on `main` itself." WITH "Qubes fixed surface release on `main`."
- REPLACE "The log flood stays in the qube's own stubdomain log. Needed: a live run showing the flood fills a dom0 disk or slows dom0. Not expected." WITH "The flood stays in the qube's stubdomain log. A live run would need to show it filling a dom0 disk or slowing dom0. Neither is expected."
- REPLACE "The rest of this section is the plan as written before that run." WITH "The original test plan follows."
- REPLACE "It is a user-visible security setting that is silently ignored." WITH "Setup silently ignores this security choice."
- REPLACE "Only unit tests with fake GTK widgets exist; it was never run in the real installer." WITH "Only unit tests with fake GTK widgets existed; no real installer run yet."
- REPLACE "A `qubesctl` run that targets both at once would show whether that is more than a mixed-up Salt run." WITH "Targeting both in one `qubesctl` run would show whether the impact goes beyond a mixed-up Salt run."
- REPLACE "The fix there creates a new disposable with a random suffix on every run, which also removes the `already exists` failure above." WITH "The fix creates a disposable with a random suffix on each run, also preventing the `already exists` failure."
- REPLACE "Not sent: all three callers ignore the new return value, so the patch changes nothing as it stands." WITH "Not sent: all three callers ignore the new return value, so behavior is unchanged."
- REPLACE "Not sent: informational, same-qube, dom0-local or functional only, as the table in the advisory says." WITH "Not sent: informational, same-qube, dom0-local or functional only (see advisory table)."
- REPLACE "No PR yet: the `qubes-manager` patch (`main` and `release4.3` files) also carries the other fixes below and would need splitting first." WITH "No PR yet: the `qubes-manager` patch (`main` and `release4.3` files) bundles the fixes below and needs splitting."
- REPLACE "Its table 1 lists the 20 submissions and its table 3 gives the reason for every item not sent." WITH "Table 1 lists the 20 submissions. Table 3 explains each omission."
- DELETE "This section repeats the not-sent items so this page stays complete."
- REPLACE "VT-d patch 2/2 hit the mail provider's sending limit, and it and the other seven Xen kits had not been sent by 14 Dec." WITH "VT-d patch 2/2 hit the mail provider's sending limit. It and the other seven Xen kits remained unsent on 14 Dec."
- REPLACE "Four of our PRs in that repository have no review yet; affects only direct `xen.efi` boot." WITH "Four of our PRs there await review; affects only direct `xen.efi` boot."
- REPLACE "Nine of our PRs there have no review yet; the grant cap's headline impact was not shown." WITH "Nine of our PRs there await review; the grant cap's headline impact was not shown."

### Reader

1. This page accounts for patches from the 12 December audit that appeared to be missing from upstream submissions. It records which fixes were sent, which upstream already covered, which still needed testing and why others were dropped.

2. A maintainer checking the audit can't tell from a repository's existing submissions whether every finding in that repository was addressed. Some PRs cover only part of a patch or an unrelated change.

3. It lists decisions by component and advisory, links supporting evidence and records corrections where live tests changed the verdict. It also points readers to the submissions page for later updates.

4. A separate entry for each patch lets readers check what happened to it without assuming that one PR covers an entire advisory.

5. I'd check whether the page is a 12 December snapshot or a current accounting. It includes 14 December updates but still has entries marked “In test” and “Paced to 14 Dec.” I'd also check the opening claim against those pending entries. In 3-C and 3-E, I'd want the observed results clearly separated from the earlier test plans. The viewer disconnect row describes a stock crash before saying that stock survived every attempt, and the installer section says both that a live install happened and that none had run yet.

6. I would have skimmed these sentences:

   - “This page closes section 3 of the 12 December completeness sweep.”
   - “The kits underwent review and hostile re-review on 12 Dec against `torvalds/linux` `c7e6e95444f8`.”
   - “The hostile review put it on HOLD: a live test needs nested `q35` PCIe AER injection (`CONFIG_PCIEAER_INJECT`) with pciback and pcifront, to be batched with `p2/0008`.”
   - “The original test plan follows.”
   - “Setup silently ignores this security choice.”
   - “Only unit tests with fake GTK widgets existed; no real installer run yet.”
   - “Tested.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. I'd follow the proof links for the viewer disconnect, PCI write-back and USB keyboard cases because the live results determined whether those changes were submitted.

## docs__baremetal-xen-419-verification-2026-12-11.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-5/round-1/cut-docs__baremetal-xen-419-verification-2026-12-11.md` (30 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This pass moved earlier nested-KVM, chroot and container checks onto a real bare-metal Qubes OS 4.3.2 host with the Intel VT-d IOMMU active." WITH "We repeated earlier nested-KVM, chroot and container checks on bare-metal Qubes OS 4.3.2 with Intel VT-d enabled."
- REPLACE "It reproduced and verified one new Qubes-isolation finding: microphone capture through `pacat-simple-vchan` after the microphone is detached" WITH "We confirmed one new Qubes isolation failure: `pacat-simple-vchan` continued capturing audio after microphone detach"
- REPLACE "It observed the `ask` target scope of the opt-in `sys-gui*` qubes" WITH "We checked which targets opt-in `sys-gui*` qubes could approve through `ask`"
- REPLACE "That issue and its PR were both closed on 11 December 2026 because the maintainer confirmed the behaviour is intended." WITH "The issue and PR closed on 11 December 2026 after the maintainer confirmed this was intended."
- REPLACE "The pass also booted the hardened" WITH "We also booted the hardened"
- REPLACE ", and re-checked community and source-level workstreams." WITH " and repeated the community and source checks."
- REPLACE "Two live bare-metal results also refined earlier container findings on the community Devuan 6 template." WITH "Two bare-metal checks refined the earlier Devuan 6 community template container results."
- REPLACE "The earlier Devuan hardening script missed `nodev` on `/dev/xvdb /rw`, which is now added to" WITH "The Devuan hardening script missed `nodev` on `/dev/xvdb /rw`. Both fixes now include it:"
- REPLACE "A final run the same day" WITH "That day's final run"
- REPLACE "every item in this pass stays in" WITH "all other items remain in"
- REPLACE "print the installed packages at the top:" WITH "start with the installed packages:"
- REPLACE "The traces print installed package versions only and do not re-query remote `latest` and `security-testing` repository metadata during the run." WITH "The traces list installed versions only. The runs did not recheck remote `latest` or `security-testing` metadata."
- REPLACE "## Summary of results" WITH "## Results"
- REPLACE "Stock: call into `dom0`-managed `vault` allowed unilaterally by `sys-gui*` with zero `dom0` prompt" WITH "Stock: `sys-gui*` alone approved a call to the `dom0`-managed `vault` without a `dom0` prompt"
- REPLACE "Re-audit of `24,527` Xen/USB-IP kernel lines found zero new defects beyond" WITH "Reviewing `24,527` Xen/USB-IP kernel lines found no new defects beyond"
- REPLACE "8 of 29 frames were IPv6, all 8 from the upstream backend MAC `fe:ff:ff:ff:ff:ff`, 0 from the gateway." WITH "8 of 29 frames were IPv6. All 8 came from upstream MAC `fe:ff:ff:ff:ff:ff`, 0 from the gateway."
- REPLACE "The daemon was stopped by the test, not by a qube." WITH "The test stopped the daemon, not a qube."
- REPLACE "## Detailed notes and evidence boundaries" WITH "## Evidence and limits"
- REPLACE "were executed directly on bare-metal `dom0` against stock" WITH "ran on bare-metal `dom0` against stock"
- REPLACE "The run below is kept as an observation, not as a bug fix." WITH "The run records intended behaviour, not a fix."
- REPLACE "The full bare-metal pre/post matrix ran on the v1 image, and the v2 image" WITH "The full bare-metal before/after tests used v1. The v2 image"
- REPLACE "was booted on the same bare-metal host for the poisoned-tar refusal, DNS, and uplink capture checks." WITH "booted on the same host for the poisoned-tar refusal, DNS and uplink capture checks."
- REPLACE "A caveat on the last row: during the live capture window on `v2_full`, `0` packets were forwarded to the allowed port as well" WITH "In the unresolvable-name test, `v2_full` also forwarded `0` packets to the allowed port during capture"
- REPLACE "so the bare-metal trace confirms that blocked traffic stopped but does not by itself separate rule-level fail-closed drop from full forwarding suppression" WITH "so the trace confirms blocked traffic stopped but cannot distinguish a fail-closed rule from all forwarding stopping"
- REPLACE "confirmed `pfctl -nvf` passes with zero changes to the published `pf.conf`" WITH "confirmed `pfctl -nvf` passes on the published `pf.conf` unchanged"
- REPLACE "The bare-metal run caught that the earlier `harden-existing-devuan-template.sh` only added `nosuid,nodev` to `/rw/home`" WITH "The earlier `harden-existing-devuan-template.sh` added `nosuid,nodev` only to `/rw/home`"
- REPLACE "which replaces rather than stacks on the mainline backport" WITH "which replaces the mainline backport"
- REPLACE "Each created throwaway qubes and removed them at the end, leaving" WITH "Each run removed its temporary qubes, leaving"
- REPLACE "All three are post-fix runs except Trace 64, which has both halves." WITH "Only Trace 64 covers both before and after; the others are post-fix."
- REPLACE "None of them changes a folder placement:" WITH "The classifications stand:"

### Reader

1. This reports which earlier Qubes OS 4.3.2 audit findings held up on physical hardware running Xen 4.19.6. The main finding was that a qube could keep recording after the user detached its microphone. The report also distinguishes findings confirmed on hardware from those supported only by source tests.

2. On the tested stock audio daemon, a qube previously granted microphone access could continue receiving audio after Qubes showed the microphone as detached. Users of the community Devuan firewall template could also lose firewall protection if the daemon stopped. The suspected boot-time race did not reproduce.

3. The report documents 15 checks and links their supporting evidence. Both microphone patches stopped post-detach audio delivery in the tests. The Devuan fixes also restored firewall protection with the daemon stopped and added the missing `nodev` mount option.

4. Earlier tests ran in environments that could not establish how the software behaved with physical devices, a real display or Xen networking. Repeating them on hardware exposed gaps in the earlier conclusions and ruled out some suspected failures.

5. I'd ask whether the opening claim that all three caveats were closed is justified. Trace 65 used a resolvable hostname, so it doesn't establish whether allowed traffic still passes when resolution fails. I'd also check what supports attributing the original unprinted IPv6 frame to the upstream qube, and whether “0 security defects” should read “no security defects found.”

6. I would have skimmed these sentences:

   - “Two bare-metal checks refined the earlier Devuan 6 community template container results.”
   - “That day's final run (Traces 63 to 65) closed the three caveats left by Traces 60 to 62.”
   - “The traces list installed versions only.”
   - “Each run removed its temporary qubes, leaving `dom0`, `fedora-44-xfce` and `default-dvm`.”
   - “Trace 64 had two internal directory labels shortened and Trace 65 had boot-loader spinner backspaces removed; the original and published SHA-256 sums are in the trace index.”
   - “The classifications stand: `qubes-core-wg` and the Devuan template are third-party community projects, and the Mirage firewall is an opt-in unikernel.”

7. There is no “Testing and verification” fold in the rendered page. I'd open Trace 57 to check the microphone result and Traces 61 and 65 to understand the remaining Mirage limitation. The results table already gives me enough information to choose which evidence to inspect.
