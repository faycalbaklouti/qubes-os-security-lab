# Council DOCS-PAGES-A2-5, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs__baremetal-xen-419-verification-2026-12-11.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 33 s |
| reader docs__baremetal-xen-419-verification-2026-12-11.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |
| cut docs__not-sent-accounting-2026-12-12.md: openai/gpt-6.3-astra | 33 cuts applied, 1 not found | - | - | 60 s |
| reader docs__not-sent-accounting-2026-12-12.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs__baremetal-xen-419-verification-2026-12-11.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-5/round-2/cut-docs__baremetal-xen-419-verification-2026-12-11.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "We repeated earlier nested-KVM, chroot and container checks" WITH "We repeated nested-KVM, chroot and container checks"
- REPLACE "continued capturing audio after microphone detach" WITH "kept recording audio after microphone detach"
- REPLACE "Two bare-metal checks refined the earlier Devuan 6 community template container results." WITH "Two bare-metal checks refined the Devuan 6 community template container results."
- REPLACE "That day's final run" WITH "The final run"
- REPLACE "all other items remain in" WITH "all items remain in"
- REPLACE "The traces list installed versions only. The runs did not recheck remote `latest` or `security-testing` metadata." WITH "The traces list installed versions only. We did not recheck remote `latest` or `security-testing` metadata."
- REPLACE "The full bare-metal before/after tests used v1." WITH "Full bare-metal tests before and after used v1."
- REPLACE "so the trace confirms blocked traffic stopped but cannot distinguish a fail-closed rule from all forwarding stopping" WITH "so the trace cannot distinguish a fail-closed rule from all forwarding stopping"
- REPLACE "so `rdr-to` DNS queries from Mirage's IP are not answered `REFUSED`" WITH "to avoid `REFUSED` for `rdr-to` DNS queries from Mirage's IP"
- REPLACE "all closed by [`11329c-linux-usbip-core-bounds.patch`](../patches/verified/linux-kernel/11329c-linux-usbip-core-bounds.patch) (which replaces the mainline backport)." WITH "all closed by [`11329c-linux-usbip-core-bounds.patch`](../patches/verified/linux-kernel/11329c-linux-usbip-core-bounds.patch), replacing the mainline backport."
- REPLACE "Caveat left open earlier" WITH "Earlier caveat"
- REPLACE "The boot-time race itself still did not reproduce." WITH "The boot-time race still did not reproduce."
- REPLACE "The classifications stand: `qubes-core-wg` and the Devuan template are third-party community projects, and the Mirage firewall is an opt-in unikernel." WITH "`qubes-core-wg` and the Devuan template remain third-party community projects, and the Mirage firewall remains an opt-in unikernel."

### Reader

1. This is a report on which earlier audit findings held up on bare-metal Qubes OS 4.3.2 with Xen 4.19.6. It confirms one new Qubes isolation failure, distinguishes intended GuiVM behavior from a bug, and records the results and limits of 15 checks.

2. A qube that previously had microphone access can continue receiving audio after the user detaches the microphone. Users of the community Devuan 6 firewall template can also lose firewall protection if the firewall daemon stops. The suspected boot-time race did not reproduce.

3. The report documents the tests, links the patches and traces, and corrects earlier conclusions. Both microphone patches stopped post-detach audio capture in the tests. The revised Devuan hardening also stopped the observed packet leak and added `nodev` to `/rw`.

4. Earlier tests used nested virtualization, containers or source harnesses. Running on physical hardware lets the authors check whether those results hold with real Xen, device passthrough and desktop services.

5. I'd check whether the introduction can fairly say all three caveats were closed. Trace 65 used a resolvable hostname, so it doesn't settle why the earlier unresolvable-name test stopped forwarding allowed traffic. I'd also check whether the IPv6 attribution in Trace 63 establishes the source of the original unprinted frame or only the frames captured in the later run. Finally, I'd distinguish finding no defects in 54 repositories from establishing that they contain none.

6. I skimmed these sentences:

   - "The final run (Traces 63 to 65) closed the three caveats left by Traces 60 to 62."
   - "See `community-qubes-core-wg-audit.md` and `Trace 60`."
   - "See `mirage-firewall-openbsd-flip-audit.md` and `Trace 61`."
   - "See `community-devuan-template-audit.md` and `Trace 62`."
   - "Each run removed its temporary qubes, leaving `dom0`, `fedora-44-xfce` and `default-dvm`."
   - "Trace 64 had two internal directory labels shortened and Trace 65 had boot-loader spinner backspaces removed; the original and published SHA-256 sums are in the trace index."

7. There is no collapsed "Testing and verification" section in this rendering. I'd open Trace 57 to check the microphone result and Traces 61 and 65 to compare the firewall tests.

## docs__not-sent-accounting-2026-12-12.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-5/round-2/cut-docs__not-sent-accounting-2026-12-12.md` (33 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "**Not sent** means we decided against submission, for the reason given." WITH "**Not sent** means we decided against submission."
- REPLACE "**Would justify a submission** means it is worth sending only after the live run described in that row." WITH "**Would justify a submission** means the live test described in that row must come first."
- REPLACE "Anonymous kernel RFCs need someone else to adopt them, so the bar for sending one is high." WITH "Anonymous kernel RFCs need another author to adopt them, so we set a high bar."
- REPLACE "Use-after-free inside one domain: the attacker must already open `/dev/xen/gntalloc` in the same qube, and in Qubes a qube is one security domain with passwordless root." WITH "Same-domain use-after-free: the attacker must already open `/dev/xen/gntalloc` in the same qube, which has passwordless root."
- REPLACE "Qubes builds `xen-scsiback` as a module, but no Qubes tool sets up a vscsi device, so no Qubes user is affected." WITH "Qubes builds `xen-scsiback` as a module, but no Qubes tool sets up vscsi devices, so users are unaffected."
- REPLACE "The bug is in a Qubes-only suspend patch (`QubesOS/qubes-linux-kernel`). It needs a device hidden with `xen-pciback.hide=` whose deferred setup failed, followed by suspend." WITH "This Qubes-only suspend bug (`QubesOS/qubes-linux-kernel`) requires suspend after deferred setup fails for a device hidden with `xen-pciback.hide=`."
- REPLACE "QEMU's `docs/devel/llm-usage.rst` requires commit messages, cover letters and replies to be written by humans, and it forbids automated posting." WITH "QEMU's `docs/devel/llm-usage.rst` requires human-written commit messages, cover letters and replies and forbids automated posting."
- REPLACE "The same reason applies to `kit-05` and these files" WITH "These rules cover `kit-05` and the files below"
- DELETE "Nothing is new for `qemu-devel`."
- REPLACE "Both are original changes. Qubes never creates the `usb-uas` device affected by `0020`. Both stay inside the stubdomain." WITH "Both original changes stay inside the stubdomain. Qubes never creates the `usb-uas` device affected by `0020`."
- REPLACE "Qubes-only code, so it belongs to the stubdomain repositories." WITH "This Qubes-only code belongs in the stubdomain repositories."
- REPLACE "A R4.3 backport is worth sending only if a live run shows a user-visible leak (see 3-C)." WITH "Send an R4.3 backport only if a live run shows a user-visible leak (see 3-C)."
- REPLACE "Bare-metal R4.3, an HVM qube with the emulated display in use (for example a Windows qube without Qubes Windows Tools):" WITH "On bare-metal R4.3, in an HVM qube using the emulated display:"
- REPLACE "Stock logs `viewer disconnected, waiting for new connection`, never `EOF`. Nothing to send" WITH "Stock logs `viewer disconnected, waiting for new connection`, never `EOF`"
- REPLACE "The flood stays in the qube's stubdomain log. A live run would need to show it filling a dom0 disk or slowing dom0. Neither is expected." WITH "The flood stays in the qube's stubdomain log. A live test must show dom0 disk exhaustion or slowdown. Neither is expected."
- REPLACE "`vchan-socket-proxy` and `init` run inside the stubdomain and read dom0's QMP socket and dom0's `dm-argv`, which are trusted; the argument-splitting bug needs a `dm-argv` entry with a newline, which only dom0 can write." WITH "Inside the stubdomain, `vchan-socket-proxy` and `init` read trusted inputs from dom0: its QMP socket and `dm-argv`. The argument-splitting bug requires a newline in `dm-argv`, which only dom0 can write."
- REPLACE "Not covered by the libxenvchan RFC (different file)." WITH "The libxenvchan RFC covers a different file."
- REPLACE "has the same `calloc()` change and the same `NULL` buffer guard in `libxenvchan_close()`." WITH "has the same `calloc()` change and `NULL` buffer guard in `libxenvchan_close()`."
- REPLACE "When a USB keyboard was detected, unticking the box has no effect, and the `usb-keyboard` setting stays on, so `sys-usb` may still send keystrokes to dom0." WITH "If setup detected a USB keyboard, unticking the box leaves `usb-keyboard` on, so `sys-usb` may still send keystrokes to dom0."
- DELETE "Setup silently ignores this security choice."
- REPLACE "The second hunk of our patch (save the widget state rather than `get_selected()`) overlaps #27 and should be dropped or rebased on it." WITH "Our second hunk (save widget state instead of `get_selected()`) overlaps #27. Drop it or rebase it on #27."
- REPLACE "Open question: the default Whonix names do collide" WITH "The default Whonix names collide"
- REPLACE "Targeting both in one `qubesctl` run would show whether the impact goes beyond a mixed-up Salt run." WITH "One `qubesctl` run targeting both would test for harm beyond a mixed-up Salt run."
- REPLACE "Two targets of the same class with a common prefix make the second fail cleanly with `already exists` and leave the first correct, with no mixed state (3/3)" WITH "For two same-class targets with a common prefix, the second fails with `already exists`. The first stays correct, with no mixed state (3/3)"
- REPLACE "The fix creates a disposable with a random suffix on each run, also preventing the `already exists` failure." WITH "A random suffix on each new disposable also prevents the `already exists` failure."
- REPLACE "Not sent: needs the dom0 user or a holder of Admin API rights." WITH "Not sent: requires the dom0 user or someone with Admin API rights."
- REPLACE "Not sent: runs in the untrusted backup qube, so its exit code can't be trusted anyway; dom0's completeness check (above) is where the fix belongs." WITH "Not sent: the backup qube controls the exit code, so it can't be trusted. The fix belongs in dom0's completeness check (above)."
- REPLACE "The live microphone issue of the same area went out as" WITH "The related live microphone issue was filed as"
- REPLACE "Not sent: RPM signatures are still checked and those keys are trusted by default anyway; it only overrides the user's choice of channel." WITH "Not sent: RPM signatures are checked and the keys are trusted by default. Only the user's channel choice is overridden."
- REPLACE "No PR yet: the `qubes-manager` patch (`main` and `release4.3` files) bundles the fixes below and needs splitting." WITH "No PR yet: the `main` and `release4.3` patches bundle the fixes below and need splitting."
- REPLACE "The thirteen audits of previously uncovered areas and the installer USB keyboard run are written up in" WITH "For the thirteen audits and the installer USB keyboard run, see"
- REPLACE "fwupd's issue form requires confirming a human filed it, without AI tools." WITH "fwupd's issue form requires a human to confirm filing without AI tools."
- REPLACE "Waiting for a reaction on our `qubes-app-linux-pdf-converter#67`." WITH "Awaiting a response to our `qubes-app-linux-pdf-converter#67`."

### Reader

1. This page accounts for patches from the 12 December Qubes OS audit that appeared to have no upstream submission. It records which fixes were sent, which were already covered, which still needed testing and why others were withheld.

2. Readers checking the audit for completeness could mistake a submission in one repository for coverage of every finding in that repository. Some findings also failed live testing despite having patches in the verified collection.

3. The page records decisions per patch, links the supporting evidence and identifies the tests that would justify reconsidering withheld patches. It includes corrections and later submission updates. No new patches were submitted for this page.

4. A patch needs its own accounting because its impact, test results and eligibility for submission can differ from those of other patches in the same repository. Some upstream projects also impose authorship requirements the audit cannot meet.

5. I would check whether the opening claim covers the entries still in testing and the entry for which no fix exists. I would also ask whether this is a 12 December snapshot or a current record, since some rows include 14 December updates while others retain pending decisions. In particular, sections 3-C and 3-E mix proposed test outcomes with completed results. The viewer-disconnect row initially reads as though stock crashed, although all 30 attempts succeeded.

6. I would have skimmed or skipped these sentences:

   - “This page closes section 3 of the 12 December completeness sweep.”
   - “The kits underwent review and hostile re-review on 12 Dec against `torvalds/linux` `c7e6e95444f8`.”
   - “QEMU policy above.” (Repeated in three rows.)
   - “The original test plan follows.”
   - “Only unit tests with fake GTK widgets existed; no real installer run yet.”
   - “Our second hunk (save widget state instead of `get_selected()`) overlaps #27.”
   - “Drop it or rebase it on #27.”
   - “Table 1 lists the 20 submissions.”
   - “Table 3 explains each omission.”
   - “Tested.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” section to open. I would follow the individual proof links for the corrected viewer-disconnect result, the PCI configuration write-back finding and the USB keyboard installer fix. Those results directly determine whether the submission decisions were justified.
