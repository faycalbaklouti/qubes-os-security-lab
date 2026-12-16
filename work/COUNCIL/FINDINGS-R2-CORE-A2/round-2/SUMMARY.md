# Council FINDINGS-R2-CORE-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 40 cuts applied, 1 not found | - | - | 75 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-R2-CORE-A2/round-2/cut-docs-pages.patch` (40 cuts applied, 1 not found in the text).

### Cuts

- DELETE "If you run a GUI domain with read-only global permissions and don't want it to know about your other qubes, use the workaround below."
- REPLACE "Both review passes rated this a bug rather than a security issue, because what crosses the scope is names and activity, and the GUI domain already shows and controls the windows of the qubes it manages." WITH "Both reviews rated this a bug because only names and activity cross the boundary, and the GUI domain already controls its qubes' windows."
- REPLACE "the difference here is the observer, a GUI domain that the user set up and trusts with the windows of its qubes." WITH "here the observer is a GUI domain the user trusts with its qubes' windows."
- REPLACE "The `main` commit for the statistics call was read, not run." WITH "The statistics fix on `main` was reviewed, not tested."
- REPLACE "The default Admin API policy sorts every service into one of four include files by its scope and whether it writes" WITH "The default Admin API policy groups services into four files by scope and write access"
- REPLACE "For the first two, the admin extension in qubesd then drops every qube the caller may not call that service on" WITH "For the first two, the qubesd admin extension omits qubes the policy denies access to"
- REPLACE "The audio qube, `sys-audio`, isn't in `admin-global-ro`, and its `admin.vm.Stats` call was refused." WITH "`sys-audio` isn't in `admin-global-ro`, so its statistics request was refused."
- REPLACE "In the test it printed `0` and then 42 volume names ([volume list][vols])." WITH "The test returned `0` and 42 volume names ([volume list][vols])."
- REPLACE "Policy files are read in name order and the first matching rule wins, so these lines take precedence over `90-admin-default.policy`. This follows from policy rules and was not tested." WITH "The first matching rule in filename order wins, so these rules precede `90-admin-default.policy`. This workaround was not tested."
- REPLACE "It costs the GUI domain two things: the Qubes Domains tray widget there takes its CPU and memory numbers from" WITH "The GUI domain's Qubes Domains tray widget gets CPU and memory figures from"
- REPLACE "A dom0 built from `main`. The statement about `main` rests on reading the two files." WITH "A dom0 built from `main`. Only the two source files were reviewed."
- REPLACE "The Admin API audit sent two findings upstream as security issues; a maintainer closed one as intended behaviour, and the other is open. It also reproduced an open issue and found a metadata leak to a limited GUI domain, recorded only here. The Xen review found no security issue and left one build hardening item here." WITH "The Admin API audit reported two security issues upstream, reproduced an open issue and found a metadata leak. The Xen review found no security issue and one build hardening item."
- REPLACE "confirmed live; closed on 15 December after a maintainer answered that it works as intended, so this tracker doesn't count it as a finding" WITH "confirmed live; closed as intended behaviour on 15 December and excluded from this tracker's findings"
- REPLACE "confirmed live, with the stock package, the fix and the stock package again" WITH "confirmed live before and after the fix and after restoring the stock package"
- DELETE "The second is open as [QubesOS/qubes-core-admin#1032][pr1032]."
- REPLACE "The verifier lowered it to `sec:low`: paranoid restore is rarely used, and only disposable templates other than the global default are exposed." WITH "Downgraded to `sec:low`: paranoid restore is rare, and only non-default disposable templates are exposed."
- REPLACE "The marker file never appeared in the GUI qube's own qube. The [proof][p02] claims the accepted calls, not the data." WITH "The marker file never appeared in the destination qube. The [proof][p02] shows accepted calls, not copied data."
- REPLACE "The firewall qube work's gaps are on [its page][p11352]." WITH "Firewall qube coverage gaps: [audit page][p11352]."
- REPLACE "The GUI domain read no data of those qubes and changed nothing." WITH "It read no qube data and changed nothing."
- REPLACE "Inside `sys-audio` and inside `sys-gui` it started three listeners with `qrexec-client-vm`" WITH "In each of `sys-audio` and `sys-gui` it started three listeners with `qrexec-client-vm`"
- REPLACE "The response is [f03-pool-volume-list-sys-gui.log](f03-pool-volume-list-sys-gui.log), whose first line `0` is the success code of qubesd." WITH "The [response](f03-pool-volume-list-sys-gui.log) starts with `0`, the qubesd success code."
- REPLACE "refused: `Request refused`" WITH "`Request refused`"
- REPLACE "The change of the global `default_dispvm` is an event of the whole system, which the policy maps to `@adminvm`." WITH "Policy maps the system-wide `default_dispvm` change to `@adminvm`."
- REPLACE "The first five lines of the stats stream, as parsed:" WITH "First five parsed statistics lines:"
- REPLACE "A workaround. The advisory names one, going by the policy rules." WITH "The advisory's workaround, based on policy rules."
- REPLACE "A disposable made from a template that belongs to dom0 keeps the tags of the default GUI and audio qube, next to the tags of its own." WITH "A disposable made from a dom0 template keeps the default GUI and audio tags alongside its own."
- REPLACE "when this run was made on 13 December 2026, so nothing new was filed." WITH "at the time of the 13 December 2026 run, so nothing new was filed."
- REPLACE "A qube of dom0 that is not a disposable, `vault`, served as control." WITH "`vault`, a non-disposable qube assigned to dom0, served as control."
- REPLACE "A later boot of `gui-app-1` with a longer qrexec timeout gave the same `No such file or directory`." WITH "`gui-app-1` returned the same `No such file or directory` after rebooting with a longer qrexec timeout."
- REPLACE "The run shows that the three calls were accepted, not that the private volume of the disposable reached the GUI domain's qube." WITH "The run confirms three accepted calls, not a private volume transfer."
- REPLACE "Why the clone left no marker was not investigated, because the issue and its fix were already open." WITH "The missing marker wasn't investigated because the issue and fix were already open."
- REPLACE "# Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach; a build without it passed the same tests in a virtual Qubes OS system" WITH "# Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach"
- REPLACE "Qubes OS 4.3 builds its Xen 4.19.6 hypervisor with xenoprof, an old profiler that Qubes never uses." WITH "Qubes never uses xenoprof, the old profiler included in Xen 4.19.6."
- DELETE "A one-line change of the build configuration removes the code."
- REPLACE "With it, `xenoprof_op` is gone from the hypercall table, and on a virtual Qubes OS 4.3.2 system 35 Xen Test Framework runs and the HVM service qubes gave the same results as on the stock binary." WITH "Disabling xenoprof removes `xenoprof_op` from the hypercall table. On virtual Qubes OS 4.3.2, the 35 Xen Test Framework runs and HVM service qubes matched the stock results."
- REPLACE "The domains were created with `xl create` in dom0 and destroyed after each test; every log ends with `leftover ... domains: 0`." WITH "dom0 created the domains with `xl create` and destroyed them after each test. Every log ends with `leftover ... domains: 0`."
- REPLACE "Only XSA-296 differed between runs: the stock run gave that test one vCPU (`Error: Insufficient vcpus`) and the patched run the two it asks for." WITH "Only XSA-296 differed: the stock run used one vCPU (`Error: Insufficient vcpus`), the patched run the required two."
- REPLACE "The other non-successes are the same on both builds:" WITH "Both builds had the same remaining skips and errors:"
- REPLACE "The patched build on bare metal. That needs a hypervisor swap and a reboot of a shared system." WITH "The patched build on bare metal, which would require replacing the hypervisor and rebooting a shared system."
- REPLACE "This folder omits probe runs 11 and 12. They carried wrong expectations for two gates, which the probe corrected before run 13; they changed no result." WITH "Runs 11 and 12 are omitted. Two incorrect gate expectations were corrected before run 13 without changing any result."

### Reader

1. This documents the December 13–14 audits of the Qubes Admin API, Xen and firewall qubes. It adds an advisory about information visible to a restricted GUI domain and three proof pages covering that finding, an existing disposable-tag bug and Xen hardening.

2. Users who explicitly restrict their GUI domain to global read-only permissions can still expose other qubes' names and activity to it. Separately, stale tags give the GUI domain management access to certain disposables assigned to dom0. The tests did not establish that it could copy their private data. The Xen review found no demonstrated security impact.

3. The change adds documentation, test results, limitations and links to supporting evidence. It describes an untested workaround for the metadata leak and a proposed Xen configuration change. It doesn't change the installed software.

4. The audit distinguishes newly confirmed findings from existing reports, rejected claims and hardening opportunities. It keeps the metadata finding in the tracker because the configuration is optional and the observed exposure was limited to metadata. The Xen recommendation removes an unused profiler.

5. I'd ask about four points before merging:

   - Why does the advisory open with “Security grounds” when the classification is `bug:low`? Does the documented policy promise confidentiality for that metadata?
   - Why does the results table retain `sec:low` for the restore finding that maintainers closed as intended behaviour and the tracker excluded?
   - The Xen introduction says the 35 test runs matched, but the table shows different totals. The explanation about the vCPU count comes much later. Can the opening distinguish equivalent results from identical results?
   - Do all relative proof links resolve, and are the limitations of the untested workaround clear wherever readers encounter it?

6. I would have skimmed these sentences because they repeat information or describe administrative details:

   > Both reviews rated this a bug because only names and activity cross the boundary, and the GUI domain already controls its qubes' windows.

   > See the [proof folder][proof] for the scripts and logs, and the [audit notes][notes] for the other findings.

   > The pull requests link both proofs: [the restore disposable's `default_dispvm`][p01] and [the `backup-restore-*` tags][p04].

   > No claim on this page depends on timing or memory.

   > The logs use role names instead of lab names for test qubes.

   > Apart from the role names and shortened paths of the audit's own files, the lines are as recorded.

   > No claim here depends on timing or memory.

   > Apart from those names and shortened paths of the audit's own files, the lines are as recorded.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the supplied text. I would open one if present, particularly to check the Xen results and distinguish what ran on stock packages, patched builds and bare metal. The individual proof pages already provide most of that information.
