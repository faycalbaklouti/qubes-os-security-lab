# Council DOCS-PAGES-A2-4, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs__mirage-firewall-openbsd-flip-audit.md: openai/gpt-6.3-astra | 29 cuts applied, 1 not found | - | - | 53 s |
| reader docs__mirage-firewall-openbsd-flip-audit.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |
| cut docs__uncovered-territories-coverage-2026-12-12.md: openai/gpt-6.3-astra | 43 cuts applied, 0 not found | - | - | 73 s |
| reader docs__uncovered-territories-coverage-2026-12-12.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs__mirage-firewall-openbsd-flip-audit.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-4/round-1/cut-docs__mirage-firewall-openbsd-flip-audit.md` (29 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "In this audit, the OpenBSD flip opened no path from a compromised OpenBSD into your AppVMs or into the NAT and DNS state of Mirage." WITH "In this audit, a compromised OpenBSD had no path to your AppVMs or Mirage's NAT and DNS state."
- REPLACE "In the flip, the Mirage firewall routes its uplink through an OpenBSD HVM that is attached as one of its clients:" WITH "Mirage routes its uplink through an OpenBSD HVM attached as a client:"
- REPLACE "That result covers these packet tests and the source review below. It doesn't cover availability:" WITH "This finding covers only the packet tests and source review, not availability:"
- REPLACE "We also found that mirage-net-xen's backend (used for every client vif, so also for the OpenBSD vif) loops without bound if a frontend writes a bogus ring index." WITH "The mirage-net-xen backend loops indefinitely if any client frontend, including OpenBSD, writes a bogus ring index."
- REPLACE "The bug is in `shared-memory-ring`, and a separate patch fixes it." WITH "A separate patch fixes the bug in `shared-memory-ring`."
- REPLACE "Nothing here was booted under Xen. No real OpenBSD was involved." WITH "These module tests used neither Xen nor a real OpenBSD system."
- REPLACE "IPs come from the qid, so qubesd never hands mirage's own IP to another VM. A collision only happens if the kernelopts are mistyped." WITH "Because IPs derive from qids, qubesd never assigns Mirage's IP to another VM. Only mistyped kernelopts cause a collision."
- REPLACE "So the flip adds no new code to Mirage. It changes which half of the ring code the internet-facing VM drives." WITH "The flip changes which half of the ring code the internet-facing VM drives without adding code to Mirage."
- REPLACE "The real problem is in `shared-memory-ring` 3.2.1" WITH "The bug is in `shared-memory-ring` 3.2.1"
- REPLACE "We did not rebuild the unikernel with the patched ring library, and we did not test it under Xen." WITH "The initial tests omitted the unikernel rebuild with the patched ring library and the Xen boot."
- REPLACE "We did not observe the real boot order or whether the stubdomain vif stays up after OpenBSD unplugs its emulated NIC. That needs a live test." WITH "The model could not establish the real boot order or whether the stubdomain vif stays up after OpenBSD unplugs its emulated NIC."
- DELETE "Three things combine in stock Mirage:"
- DELETE "Linux `sys-firewall` handles this the other way."
- REPLACE "Trust does not change. OpenBSD answers Mirage's DNS just as `sys-net` does in the normal setup." WITH "Mirage trusts OpenBSD for DNS just as it normally trusts `sys-net`."
- REPLACE "This is the one place where the flip really adds exposure." WITH "This is the flip's only added exposure."
- REPLACE "Setting `--ipv4-gw` to an AppVM's IP instead of OpenBSD's is different. That AppVM then receives every other qube's internet traffic, on every tree." WITH "On every tree, setting `--ipv4-gw` to an AppVM's IP instead of OpenBSD's sends every other qube's internet traffic to that AppVM."
- REPLACE "On the stock tree, one F1 check" WITH "One stock F1 check"
- REPLACE "Both builds gave the exact same hash. The builds ran from commit `19f41ba`." WITH "Both builds used commit `19f41ba` and produced identical hashes."
- REPLACE "Booting the OpenBSD 7.6 disk image itself as a Xen HVM was done later the same day; see the next section." WITH "The OpenBSD 7.6 image booted as a Xen HVM later that day (next section)."
- REPLACE "Real OpenBSD 7.6 now runs in the flip layout on bare-metal Xen 4.19.6, with Mirage `v2_full` in front of the client. Blocked traffic stopped and allowed traffic went through." WITH "On bare-metal Xen 4.19.6, Mirage `v2_full` blocked the denied traffic and forwarded the allowed traffic to OpenBSD 7.6."
- DELETE "What the trace shows:"
- REPLACE "This removes the caveat on Trace 61 that the allowed port also saw 0 packets: here forwarding works while the drop rule holds." WITH "Unlike Trace 61, which saw 0 packets on the allowed port, this run confirms forwarding while the drop rule holds."
- REPLACE "This review covers `My_nat.free_udp_port`, `Ring.Rpc.Front` and the OpenBSD 7.6 `pf.conf`." WITH "The review covers DNS port allocation, the frontend ring and OpenBSD 7.6 `pf.conf`."
- REPLACE "Challenging every code path uncovered three real bugs in the v2 draft" WITH "The v2 draft had three bugs"
- REPLACE "Two tightening changes were added to `send_dns_client_query` in Commit 2:" WITH "Commit 2 made two changes to `send_dns_client_query`:"
- DELETE "Caveat worth noting: "
- REPLACE "Inspection of `shared-memory-ring` confirmed `Ring.Rpc.Front` had the exact same two bugs as `Ring.Rpc.Back`:" WITH "In `shared-memory-ring`, `Ring.Rpc.Front` and `Ring.Rpc.Back` shared two bugs:"
- REPLACE "Checking `REPORT.md`'s claim that `mirage-net-xen`'s `rx_poll` catches the `Failure` exception and keeps other VIFs running revealed an important gap:" WITH "`REPORT.md` overstated which `Failure` exceptions `mirage-net-xen`'s `rx_poll` catches to keep other VIFs running:"
- REPLACE "Checking `REPORT.md`'s `pf.conf` snippet against the OpenBSD 7.6 `pf.conf(5)` manual and BNF grammar confirmed it uses modern post-4.7 `rdr-to` and `nat-to` filter options (no obsolete `rdr on ... ->` syntax), and turned up three practical issues that were fixed in `REPORT.md`:" WITH "`REPORT.md` uses the post-4.7 `rdr-to` and `nat-to` filter options, not the obsolete `rdr on ... ->` syntax. Review against the OpenBSD 7.6 `pf.conf(5)` manual and BNF grammar led to three fixes in `REPORT.md`:"

### Reader

1. **What is this about?**

The audit looks at what happens when OpenBSD serves as Mirage's internet gateway while connecting to it as a client. The packet tests found no new way for OpenBSD to reach AppVMs directly, but the setup breaks hostname-based firewall rules and exposes several ways to interrupt networking.

2. **What goes wrong today, and for whom?**

On the stock Mirage revision tested, users of this setup can have traffic pass despite an explicit hostname-based deny rule. Hostname-based allow rules also stop working. Shutting down the OpenBSD gateway can crash the firewall, and AppVMs can reach services on OpenBSD unless OpenBSD filters them.

Two problems also affect ordinary Mirage installations: traffic can pass between sibling AppVMs, and a faulty or hostile network peer can crash the firewall, taking every connected qube offline.

3. **What does the change do?**

The firewall patch sends DNS queries through the OpenBSD gateway, treats unresolved deny rules as matches, blocks traffic between clients, and fixes interface removal and DNS port allocation. A separate ring library patch rejects invalid indices and handles counter wraparound. The document also supplies an OpenBSD firewall configuration and checks for administrators.

4. **Why this approach?**

The flip leaves Mirage without its usual uplink, so DNS has to use the gateway's client interface. Dropping traffic when a deny rule cannot resolve prevents a DNS failure from bypassing policy. The ring fix belongs in the shared library because both sides use the faulty counter logic. OpenBSD needs its own filtering because Mirage forwards traffic addressed to the gateway itself.

5. **What would you check or ask before merging?**

- Narrow the opening isolation claim. The document later says OpenBSD can forge replies for existing flows and is trusted for DNS. The opening sounds stronger than the tests establish.
- Reconcile “Evidence tier for all Mirage results” and the final “Not tested” paragraph with the later live Xen and OpenBSD results. Which limitations remain today?
- Is there a live test of an unresolved deny rule with a working forwarding control? Trace 61 stopped both kinds of traffic, and Trace 65 used a resolvable name. The distinction matters.
- Clarify which build was reproduced independently. The ordinary v2 image has matching hashes, but the combined `v2_full` image still lacks a second build.
- Which fixes are available to users now? The page links a closed ring PR without saying whether it was merged or which release contains the fix.
- Does the remaining unbounded `rx_grants` growth qualify the availability conclusions?

6. **Which sentences did I skim or would I have skipped?**

- “Everything belongs in `02-outside-threat-model-worth-fixing`.”
- “That is why Mirage needs kernelopts.”
- “We ran the real library over a 4 KiB buffer laid out like a netif TX ring:”
- “The 18+4-scenario suite (`M2-*`) covers that path too.”
- “It gives tree `544dda0ad2b9`, identical to the work branch.”
- “The final commit `da90bbf` differs only in `qubes-firewall.sha256`, which is not compiled in.”
- “The OpenBSD 7.6 image booted as a Xen HVM later that day (next section).”
- “The review covers DNS port allocation, the frontend ring and OpenBSD 7.6 `pf.conf`.”
- “Wire checksums are valid and non-zero.”
- “Commit 2 made two changes to `send_dns_client_query`:”
- “`id` was `0` unconditionally.”
- “`REPORT.md` uses the post-4.7 `rdr-to` and `nat-to` filter options, not the obsolete `rdr on ... ->` syntax.”

7. **Would you open “Testing and verification”? Why or why not?**

Yes, particularly to check whether the live firewall blocked denied traffic while continuing to forward allowed traffic. There is no collapsed section with that title in the rendered document. The evidence is spread across several visible sections, and the distinction between the two live runs is more useful than the repeated test summaries.

## docs__uncovered-territories-coverage-2026-12-12.md

Cut text: `/srv/lanes/council/DOCS-PAGES-A2-4/round-1/cut-docs__uncovered-territories-coverage-2026-12-12.md` (43 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On 12 December we audited 13 parts of Qubes OS 4.3.2 that earlier passes had not covered (labelled U1 to U13 below), and ran one older installer finding (i-3) end to end." WITH "On 12 December we audited 13 previously uncovered parts of Qubes OS 4.3.2 (U1 to U13) and tested one earlier installer finding (i-3) end to end."
- REPLACE "Every surface that held up is listed in table 2. Every finding that was not sent, was withdrawn, or turned out wrong is in table 3, with the reason." WITH "Table 2 lists all surfaces that held up. Table 3 explains every unsent, withdrawn or refuted finding."
- REPLACE "Kind and priority tags (`[kind:priority]`) are the ones in the upstream titles, set by a separate, skeptical priority review" WITH "Upstream titles use `[kind:priority]` tags set by a separate, skeptical review"
- REPLACE "Upstream state was checked on GitHub at 21:10 UTC on 12 December, when every pull request in table 1 was open." WITH "At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open."
- REPLACE "were closed, and so were the issues" WITH "were closed, as were issues"
- REPLACE "The other pull requests and issues in table 1 were still open." WITH "All other table 1 pull requests and issues remained open."
- DELETE "Where things ran: "
- REPLACE "A bare-metal install shows the extra keys imported during the installer's `%post`." WITH "On bare metal, the installer's `%post` imported the extra keys."
- REPLACE "The patched `%post` ran in a container; a full ISO install with it was not part of the published proof." WITH "The published proof covers the patched `%post` in a container, not a full ISO install."
- REPLACE "A `--required` block assignment attaches a device writable even when its backend marks it read-only. Needs an admin's `--required` choice." WITH "When an admin chooses `--required`, a block assignment attaches the device writable even if its backend marks it read-only."
- REPLACE "The second half of the original finding (a busy device taken from another qube) is left to the open qubes-core-admin#840." WITH "The open qubes-core-admin#840 covers taking a busy device from another qube."
- REPLACE "The per-qube connection limit of `icon-receiver` (commit `7ca6dd713b5a`) is only on `main`; `release4.3` (`qubes-gui-daemon` 4.3.20) still has none." WITH "Only `main` limits `icon-receiver` connections per qube (commit `7ca6dd713b5a`); `release4.3` (`qubes-gui-daemon` 4.3.20) has no limit."
- REPLACE "An earlier bare-metal run (patched files swapped in) measured 7.4 s at 20,000 keys and 24.6 s at 60,000." WITH "Earlier bare-metal tests with swapped-in patched files took 7.4 s at 20,000 keys and 24.6 s at 60,000."
- REPLACE "A peer can queue more RX requests than ring slots, and some peer ring values end `listen`, in the Netif code used by the Mirage firewall and DNS unikernels." WITH "In Netif, used by the Mirage firewall and DNS unikernels, a peer can queue more RX requests than ring slots. Some peer ring values end `listen`."
- REPLACE "Harness on `main` plus a read-only check of a live `sys-whonix` (shipped 3:28.5-1 doesn't have the grace period yet)." WITH "Harness on `main`; read-only check on live `sys-whonix` (shipped 3:28.5-1 lacks the grace period)."
- REPLACE "This matters most when reinstalling to recover from a compromise." WITH "The risk is highest when reinstalling after a compromise."
- REPLACE "After a failed unlock, `qvm-block-split` leaves the device and header disposables running, the header one with the key file in RAM." WITH "After a failed unlock, `qvm-block-split` leaves both disposables running: the device and the header, which still holds the key file in RAM."
- REPLACE "Items already covered by advisories 01 to 65 or by open upstream issues were not re-reported and are not counted as clean." WITH "We neither re-reported items covered by advisories 01 to 65 or open upstream issues nor counted them as clean."
- REPLACE "Menu entries are allow-listed; notification markup is escaped; widget error text is escaped." WITH "Menu entries are allow-listed; notification markup and widget error text are escaped."
- REPLACE "No new USB qube defects beyond those already filed." WITH "No additional USB qube defects found."
- REPLACE "Apart from table 1 and table 3, handlers validate input and only change the caller's own records" WITH "Except as noted in tables 1 and 3, handlers validate input and change only the caller's records"
- REPLACE "All 18 of 18 `QubesOS-contrib` repositories" WITH "All 18 `QubesOS-contrib` repositories"
- REPLACE "Posting through the API would get around that rule." WITH "API submission would bypass that rule."
- REPLACE "Only plain bug reports without patches would fit; none sent yet." WITH "Only patch-free bug reports qualify; none sent yet."
- REPLACE "U4-04's worst case is about 51 ms of non-preemptible work on a release build, so it is not a security issue." WITH "U4-04 causes at worst about 51 ms of non-preemptible work on a release build, so it isn't a security issue."
- REPLACE "We already have four untriaged PRs in `qubes-core-admin-linux` from the last three days." WITH "Four of our `qubes-core-admin-linux` PRs from the last three days await triage."
- REPLACE "`qubes-gui-daemon` has 9 open PRs from us with no maintainer review yet." WITH "Our 9 open `qubes-gui-daemon` PRs await maintainer review."
- REPLACE "U10-01's headline claim (exhausting dom0's maptrack table) was not shown; the live run mapped 32 MiB." WITH "The live U10-01 run mapped 32 MiB without demonstrating exhaustion of dom0's maptrack table."
- REPLACE "The repository has had no commits since October 2023, the agent isn't shipped in 4.3, our PR #1 there has no reaction, and the five fixes would need splitting." WITH "No commits since October 2023, no agent in 4.3, no response to our PR #1, and five fixes to split."
- REPLACE "The first attempt failed on the mail provider's sending limit; the anonymous RFC went to win-pv-devel on the retry, on 12 Dec" WITH "After the mail provider blocked the first attempt at its sending limit, the anonymous RFC reached win-pv-devel on retry on 12 Dec"
- REPLACE "Waiting for any maintainer reaction on our open `qubes-app-linux-pdf-converter#67`." WITH "Awaiting maintainer feedback on our open `qubes-app-linux-pdf-converter#67`."
- REPLACE "Real regression from September 2026, but only visible with a read-only folder under a writable parent on a path over 248 bytes." WITH "September 2026 regression affecting only read-only folders under a writable parent on paths over 248 bytes."
- REPLACE "Real one-line bug, but nothing in the Qubes repositories reads the property (0 callers), so no user sees a wrong result." WITH "One-line bug with 0 callers in the Qubes repositories, so no user sees a wrong result."
- REPLACE "Wrong expression, but no caller anywhere; `main` only." WITH "Wrong expression, no callers; `main` only."
- REPLACE "Not yet through the separate verifier." WITH "Independent verification pending."
- REPLACE "Real, but the strict comparison in the patch invalidated preloads for good in the live lab (Whonix and app-menu features)." WITH "Confirmed, but the patch's strict comparison permanently invalidated preloads in live tests (Whonix and app-menu features)."
- REPLACE "The man page says such backups need `--paranoid-mode`, so this is documented design." WITH "The man page requires `--paranoid-mode` for such backups, so this is by design."
- REPLACE "A command line the docs say not to use; the log message is misleading, nothing more." WITH "The docs advise against this command line; only the log message is misleading."
- REPLACE "Lab artifact. Our own image preparation had deleted `/etc/lvm/devices/system.devices`; stock installs have it, and with it dom0 lvm ignores the guest PV." WITH "Lab artifact. We deleted `/etc/lvm/devices/system.devices` during image preparation. Stock installs retain it, so dom0 lvm ignores the guest PV."
- REPLACE "The rest of U2-01 went out as a bug, not as a security finding." WITH "We reported the rest of U2-01 as a non-security bug."
- REPLACE "A verification log didn't match the raw output of its run (wrong package, a failed run left out). It was never published; every submitted result comes from reruns." WITH "An unpublished log differed from the raw output: it named the wrong package and omitted a failed run. All submitted results came from reruns."
- REPLACE "The finding was narrowed to the per-qube cap." WITH "Only the per-qube cap remains."
- REPLACE "The two corrections that change a claim, `#706` and `Whonix-Installer#4`, are in table 3." WITH "Table 3 lists both claim corrections: `#706` and `Whonix-Installer#4`."

### Reader

1. This is a report on the 12 December audit of 13 previously uncovered areas of Qubes OS 4.3.2 and an earlier installer finding. It records what went upstream, what checks found no new defects, and which findings the auditors held back or withdrew.

2. Users installing or booting Qubes can end up trusting unintended packages, running unrequested installer instructions, booting the wrong root volume, or accepting a USB keyboard they explicitly declined. A compromised build environment can also write outside its output directory on the builder host.

3. The page documents the findings, links their evidence and upstream submissions, and records corrections and submission status through 18 December. It doesn't itself change Qubes.

4. Separating submitted findings, checks that found no new defects, and withdrawn claims lets readers distinguish demonstrated problems from discarded leads. The descriptions of the test environments also make clear which results came from live systems and which came from harnesses.

5. I'd check three things before merging:
   - The policy coverage row says 331,936 combinations, but 176 services times 41 sources times 47 targets gives 339,152. Was one target excluded?
   - Does the opening count of 20 submissions exclude the four findings marked “Sent” under “Verified but not sent”?
   - What happened to the two entries marked “Paced to 14 Dec”? One still describes builder PR #274 as open, although the introduction says it closed by 18 December.

6. I would have skipped these sentences:

   > Upstream titles use `[kind:priority]` tags set by a separate, skeptical review ([tag scheme](title-suffix.md)).

   > At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open.

   > The commit cherry-picks cleanly.

   > The same day, PR descriptions of earlier submissions were rewritten in place with their live before/after runs.

   > Table 3 lists both claim corrections: `#706` and `Whonix-Installer#4`.

   > Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.

   > Review by GPT 6.3 Astra.

7. There is no “Testing and verification” section to open. I'd follow the individual proof links for the installer and boot findings, particularly the extra RPM keys finding, because the patched installer was tested in a container rather than through a full ISO installation.
