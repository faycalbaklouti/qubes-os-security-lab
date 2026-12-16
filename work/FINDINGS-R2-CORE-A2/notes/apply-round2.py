import sys
T = "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/"
A = T+"advisories/02-outside-threat-model-worth-fixing/89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md"
N = T+"docs/audits/dom0-core-and-xen-notes-2026-12-13.md"
S = T+"proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/README.md"
D = T+"proofs/QubesOS__qubes-issues__11371__limited-gui-domain/README.md"
X = T+"proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md"
edits = {
A: [
("\nBoth review passes rated this a bug rather than a security issue, because what crosses the scope is names and activity, and the GUI domain already shows and controls the windows of the qubes it manages. If you run a GUI domain with read-only global permissions and don't want it to know about your other qubes, use the workaround below.\n", "\n"),
("| **Classification** | Folder `02`, LOW (`bug:low`). Metadata only, in an opt-in setup. [Advisory 77][adv77] rates activity between ordinary qubes `sec:low`; the difference here is the observer, a GUI domain that the user set up and trusts with the windows of its qubes. |", "| **Classification** | Folder `02`, LOW (`bug:low`). The grounds above are stated as on every page in this folder. Both reviews rated this a bug, because only names and activity cross the scope, in an opt-in setup, and the GUI domain already shows and controls the windows of the qubes it manages. [Advisory 77][adv77] rates activity between ordinary qubes `sec:low`; here the observer is a GUI domain the user trusts with the windows of its qubes. |"),
("| **Verified fix** | None. The `main` commit for the statistics call was read, not run. The volume list has no fix anywhere. |", "| **Verified fix** | None. The statistics fix on `main` was reviewed, not tested. The volume list has no fix anywhere. |"),
("The default Admin API policy sorts every service into one of four include files by its scope and whether it writes ([`generate-admin-policy`][gen]).", "The default Admin API policy groups services into four files by scope and write access ([`generate-admin-policy`][gen])."),
("For the first two, the admin extension in qubesd then drops every qube the caller may not call that service on ([ext/admin.py, lines 95 and 135][filters]). On 4.3, neither remaining call filters results. On `main`, the volume list is still unfiltered.", "For the first two, the qubesd admin extension omits every qube the policy denies that service on ([ext/admin.py, lines 95 and 135][filters]). On 4.3, neither remaining call filters results. On `main`, the volume list is still unfiltered. The documentation promises nothing about what a read-only GUI domain may learn. The intent that a scoped caller sees only its scope is in those two filters and in the upstream commit that filtered the statistics \"to support multiple sys-gui with different privileges\" ([4c9e3d0b][fix-stats])."),
("The audio qube, `sys-audio`, isn't in `admin-global-ro`, and its `admin.vm.Stats` call was refused.", "`sys-audio` isn't in `admin-global-ro`, so its statistics request was refused."),
("In the test it printed `0` and then 42 volume names ([volume list][vols]).", "The test returned `0` and 42 volume names ([volume list][vols])."),
("Policy files are read in name order and the first matching rule wins, so these lines take precedence over `90-admin-default.policy`. This follows from policy rules and was not tested. It costs the GUI domain two things: the Qubes Domains tray widget there takes its CPU and memory numbers from `admin.vm.Stats` ([domains.py, line 1439][tray]), and tools that list the volumes of a pool through the client library stop working there. dom0 is not affected.", "The first matching rule in filename order wins, so these rules precede `90-admin-default.policy`. This workaround was not tested. The GUI domain's Qubes Domains tray widget then loses its CPU and memory figures, which come from `admin.vm.Stats` ([domains.py, line 1439][tray]), and tools that list the volumes of a pool through the client library stop working there. dom0 is not affected."),
("- A dom0 built from `main`. The statement about `main` rests on reading the two files.", "- A dom0 built from `main`. Only the two source files were reviewed."),
],
N: [
("The Admin API audit sent two findings upstream as security issues; a maintainer closed one as intended behaviour, and the other is open. It also reproduced an open issue and found a metadata leak to a limited GUI domain, recorded only here. The Xen review found no security issue and left one build hardening item here.", "The Admin API audit reported two security issues upstream, reproduced an open issue and found a metadata leak to a limited GUI domain. The Xen review found no security issue and one build hardening item."),
("| Finding | Verdict | Tag | Where it went |", "| Finding | Verdict | Tag, as filed or as rated here | Where it went |"),
("| confirmed live; closed on 15 December after a maintainer answered that it works as intended, so this tracker doesn't count it as a finding ([advisory 02][adv02]) | `sec:low` |", "| confirmed live; closed as intended behaviour on 15 December and excluded from this tracker's findings ([advisory 02][adv02]) | `sec:low` as filed |"),
("| confirmed live, with the stock package, the fix and the stock package again; `sec:mid` became `sec:low`, because the shipped GUI-domain setup has full control by design | `sec:low` |", "| confirmed live before and after the fix and after restoring the stock package; `sec:mid` became `sec:low`, because the shipped GUI-domain setup has full control by design | `sec:low` |"),
(" No claim on this page depends on timing or memory.\n", "\n"),
("The pull requests link both proofs: [the restore disposable's `default_dispvm`][p01] and [the `backup-restore-*` tags][p04]. [Advisory 02][adv02] carries the restore side of both. The first was closed on 15 December: a maintainer answered \"I'd say currently it works as intended\", and the issue and its pull request were closed the same day. The second is open as [QubesOS/qubes-core-admin#1032][pr1032].", "[Advisory 02][adv02] carries the restore side of both. A maintainer answered \"I'd say currently it works as intended\", and the first issue and its pull request were closed on 15 December."),
("[Advisory 89][adv89] has the check and a workaround.", "[Advisory 89][adv89] has the check and an untested workaround."),
("| The verifier lowered it to `sec:low`: paranoid restore is rarely used, and only disposable templates other than the global default are exposed. The maintainers then closed it as working as intended. |", "| Downgraded to `sec:low`: paranoid restore is rare, and only non-default disposable templates are exposed. The maintainers then closed it as working as intended. |"),
("| The marker file never appeared in the GUI qube's own qube. The [proof][p02] claims the accepted calls, not the data. |", "| The marker file never appeared in the destination qube. The [proof][p02] shows accepted calls, not copied data. |"),
("- The firewall qube work's gaps are on [its page][p11352].", "- Firewall qube coverage gaps: [audit page][p11352]."),
],
S: [
("The GUI domain read no data of those qubes and changed nothing.", "It read nothing from the volumes of those qubes and changed nothing."),
("Inside `sys-audio` and inside `sys-gui` it started three listeners with `qrexec-client-vm`", "In each of `sys-audio` and `sys-gui` it started three listeners with `qrexec-client-vm`"),
("The response is [f03-pool-volume-list-sys-gui.log](f03-pool-volume-list-sys-gui.log), whose first line `0` is the success code of qubesd.", "The [response](f03-pool-volume-list-sys-gui.log) starts with `0`, the qubesd success code."),
("| refused: `Request refused` |", "| `Request refused` |"),
("The change of the global `default_dispvm` is an event of the whole system, which the policy maps to `@adminvm`.", "Policy maps the system-wide `default_dispvm` change to `@adminvm`."),
("The first five lines of the stats stream, as parsed:", "First five parsed statistics lines:"),
("- A workaround. The advisory names one, going by the policy rules.", "- The advisory's workaround, based on policy rules."),
("The logs use role names instead of lab names for test qubes. `gui-app-1`", "The logs use role names for the test qubes and shortened paths for the audit's own files, and are otherwise as recorded. `gui-app-1`"),
(" Apart from the role names and shortened paths of the audit's own files, the lines are as recorded.\n", "\n"),
],
D: [
("A disposable made from a template that belongs to dom0 keeps the tags of the default GUI and audio qube, next to the tags of its own.", "A disposable made from a disposable template assigned to dom0 keeps the default GUI and audio tags alongside its own."),
("when this run was made on 13 December 2026, so nothing new was filed.", "at the time of the 13 December 2026 run, so nothing new was filed."),
("A qube of dom0 that is not a disposable, `vault`, served as control.", "`vault`, a non-disposable qube assigned to dom0, served as control."),
("A later boot of `gui-app-1` with a longer qrexec timeout gave the same `No such file or directory`.", "`gui-app-1` returned the same `No such file or directory` after rebooting with a longer qrexec timeout."),
("The run shows that the three calls were accepted, not that the private volume of the disposable reached the GUI domain's qube.", "The run confirms three accepted calls, not a private volume transfer."),
("Why the clone left no marker was not investigated, because the issue and its fix were already open.", "The missing marker wasn't investigated because the issue and fix were already open."),
("The logs use role names instead of lab names for test qubes. `other-disp`", "The logs use role names for the test qubes and shortened paths for the audit's own files, and are otherwise as recorded. `other-disp`"),
(" Apart from the role names and shortened paths of the audit's own files, the lines are as recorded.\n", "\n"),
],
X: [
("# Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach; a build without it passed the same tests in a virtual Qubes OS system", "# Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach"),
("Qubes OS 4.3 builds its Xen 4.19.6 hypervisor with xenoprof, an old profiler that Qubes never uses. On the shipped binary,", "Qubes never uses xenoprof, the old profiler that its Xen 4.19.6 build includes. On the shipped binary,"),
("A one-line change of the build configuration removes the code. With it, `xenoprof_op` is gone from the hypercall table, and on a virtual Qubes OS 4.3.2 system 35 Xen Test Framework runs and the HVM service qubes gave the same results as on the stock binary. The patched build was not booted on bare metal.", "Disabling xenoprof removes `xenoprof_op` from the hypercall table. On a virtual Qubes OS 4.3.2 system, the 35 Xen Test Framework runs and the HVM service qubes gave results equivalent to the stock ones: 31 successes instead of 30, because one test got the vCPU count it needs only in the patched run, and the same skips and errors otherwise. The patched build was not booted on bare metal."),
("The domains were created with `xl create` in dom0 and destroyed after each test; every log ends with `leftover ... domains: 0`.", "dom0 created the domains with `xl create` and destroyed them after each test. Every log ends with `leftover ... domains: 0`."),
("Only XSA-296 differed between runs: the stock run gave that test one vCPU (`Error: Insufficient vcpus`) and the patched run the two it asks for.", "Only XSA-296 differed: the stock run used one vCPU (`Error: Insufficient vcpus`), the patched run the required two."),
("The other non-successes are the same on both builds:", "Both builds had the same remaining skips and errors:"),
("- The patched build on bare metal. That needs a hypervisor swap and a reboot of a shared system.", "- The patched build on bare metal, which would require replacing the hypervisor and rebooting a shared system."),
("- This folder omits probe runs 11 and 12. They carried wrong expectations for two gates, which the probe corrected before run 13; they changed no result.", "- Runs 11 and 12 are omitted. Two incorrect gate expectations were corrected before run 13 without changing any result."),
("In the logs the probe domains are named `probe-*`, the regression domains `reg-*`, and the lab hosts by their role. Apart from those names and shortened paths of the audit's own files, the lines are as recorded.", "The logs name the probe domains `probe-*`, the regression domains `reg-*` and the lab hosts by their role, shorten the paths of the audit's own files, and are otherwise as recorded."),
],
}
n = 0
for path, pairs in edits.items():
    s = open(path).read()
    for old, new in pairs:
        if s.count(old) != 1:
            print("MISMATCH", path.split('/')[-1], s.count(old), repr(old[:100]))
            sys.exit(1)
        s = s.replace(old, new)
        n += 1
    open(path, "w").write(s)
print("applied", n)
