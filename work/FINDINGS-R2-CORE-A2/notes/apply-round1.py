import sys
T = "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/"
A = T+"advisories/02-outside-threat-model-worth-fixing/89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md"
N = T+"docs/audits/dom0-core-and-xen-notes-2026-12-13.md"
S = T+"proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/README.md"
D = T+"proofs/QubesOS__qubes-issues__11371__limited-gui-domain/README.md"
X = T+"proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md"
edits = {
A: [
("for the other findings of the same audit.", "for the other findings."),
("For the other two, nothing is dropped on the 4.3 branch, and for the volume list nothing is dropped on `main` either.", "On 4.3, neither remaining call filters results. On `main`, the volume list is still unfiltered."),
("So a GUI domain limited to three qubes received this stream when it called `admin.vm.Stats` on dom0 (", "A GUI domain limited to three qubes got this `admin.vm.Stats` stream from dom0 ("),
("mean it has full control, which is the shipped default and a different matter ([advisory 84][adv84]).", "mean it has full control, the shipped default ([advisory 84][adv84])."),
("Deny the two services for the GUI domain in a policy file that sorts before the default one. In dom0, create `/etc/qubes/policy.d/30-limit-gui-domain.policy`:", "In dom0, deny both services to the GUI domain in `/etc/qubes/policy.d/30-limit-gui-domain.policy`:"),
("This was not run in the lab; it follows from the policy rules.", "This follows from policy rules and was not tested."),
("\nNeither was sent upstream. The audit sends only security fixes since 14 December 2026, and the maintainers [asked][devel] that reports from code analysis give way to problems that users have reported.\n", "\n"),
("| **Upstream** | Not reported. Since 14 December 2026 this audit sends only security fixes, and no user has reported this. |", "| **Upstream** | Not reported: since 14 December 2026 this audit sends only security fixes, and the maintainers [asked][devel] that findings from code analysis give way to problems users report. |"),
("Both review passes rated this a bug, not a security issue. What crosses the scope is names and activity, and the GUI domain already shows and controls the windows of the qubes it manages.", "Both review passes rated this a bug rather than a security issue, because what crosses the scope is names and activity, and the GUI domain already shows and controls the windows of the qubes it manages."),
("It read no data of those qubes and changed nothing.", "It read nothing from the volumes of those qubes and changed nothing."),
("review of this text by COUNCIL_MODELS.", "review of this text by GPT 6.3 Astra."),
],
N: [
("Three audits of 13 and 14 December 2026 are on this page: what a management", "Three audits checked what a management"),
("The Admin API audit found two security issues, which went upstream as pull requests; one was closed after a maintainer's answer. It also reproduced an issue that was already open, and found a metadata leak to a limited GUI domain that stays here.", "The Admin API audit sent two findings upstream as security issues; a maintainer closed one as intended behaviour, and the other is open. It also reproduced an open issue and found a metadata leak to a limited GUI domain, recorded only here."),
("The firewall qube work has [its own page][p11352]; its results are only listed here.", "For the firewall qube work, see the [firewall qube audit][p11352]."),
("\nThe Xen review had no second model family check it. Its one item is a hardening change without security impact, so it stays here.\n", "\n"),
("The two security findings have their own proofs, which the pull requests link:", "The pull requests link both proofs:"),
("confirmed live on the shipped binary; no security impact; a build without it behaves the same", "confirmed live on the shipped binary; no security impact; a build without it passed the same tests on a virtual system"),
("and a run of the patched hypervisor on which `xenoprof_op` is gone and the 35 test runs and the HVM service qubes behave as before.", "and a run of the patched hypervisor on a virtual system, where `xenoprof_op` is gone and the 35 test runs and the HVM service qubes gave the same results as before."),
("review of this text by COUNCIL_MODELS.", "review of this text by GPT 6.3 Astra."),
],
S: [
("Two global read calls of the Admin API answer a GUI domain with everything on the system, although the policy lets that GUI domain manage only its own qubes.", "Two global Admin API reads return system-wide results even though policy limits the GUI domain to managing its own qubes."),
(" This folder holds the two runs of 13 December 2026. The [advisory]", " The [advisory]"),
("[setup.log](setup.log) ends with the policy files the states wrote. The lines that matter:", "[setup.log](setup.log) ends with the policy files the states wrote:"),
("- The scope of `sys-gui` was then narrowed to three qubes. Every other qube got", "- Every other qube got"),
("[events_probe.sh](events_probe.sh) ran as root in dom0 from 16:00:08 to 16:04:29 UTC.", "[events_probe.sh](events_probe.sh) ran as root in dom0 on 13 December 2026, from 16:00:08 to 16:04:29 UTC."),
("The response is [f03-pool-volume-list-sys-gui.log](f03-pool-volume-list-sys-gui.log). Its first line, `0`, is the success code of qubesd; the rest is the payload.", "The response is [f03-pool-volume-list-sys-gui.log](f03-pool-volume-list-sys-gui.log), whose first line `0` is the success code of qubesd."),
("The secret marker appeared in no stream (`secret_marker_present: false` for every stream in [events-scan.txt](events-scan.txt)).", "[events-scan.txt](events-scan.txt) reports `secret_marker_present: false` for every stream."),
("The 20 events of the `admin.Events` streams that name a qube outside the scope are of three kinds.", "The 20 `admin.Events` entries naming out-of-scope qubes fall into three groups."),
("The first 20 lines of the stats stream, as parsed:", "The first five lines of the stats stream, as parsed:"),
("The test qubes carry role names in these logs, in place of the names they had on the lab system.", "The logs use role names instead of lab names for test qubes."),
("Paths of the audit's own files were shortened. The lines are otherwise as recorded.", "Apart from the role names and shortened paths of the audit's own files, the lines are as recorded."),
("review of this page by COUNCIL_MODELS.", "review of this page by GPT 6.3 Astra."),
],
D: [
("when this run was made on 13 December 2026. The run adds", "when this run was made on 13 December 2026, so nothing new was filed. The run adds"),
("did not give it the data in this run. No new issue was filed.", "did not give it the data in this run."),
("The template `other-dvm` is a disposable template assigned to dom0:", "`other-dvm` is a disposable template assigned to dom0:"),
("So this run shows that the three calls were accepted; it does not show that the private volume of the disposable reached the GUI domain's qube.", "The run shows that the three calls were accepted, not that the private volume of the disposable reached the GUI domain's qube."),
("The test qubes carry role names in these logs, in place of the names they had on the lab system.", "The logs use role names instead of lab names for test qubes."),
("Paths of the audit's own files were shortened. The lines are otherwise as recorded.", "Apart from the role names and shortened paths of the audit's own files, the lines are as recorded."),
("review of this page by COUNCIL_MODELS.", "review of this page by GPT 6.3 Astra."),
],
X: [
("# Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach; a build without it behaves the same", "# Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach; a build without it passed the same tests in a virtual Qubes OS system"),
("an old profiler that Qubes never uses. The build option is `CONFIG_XENOPROF=y`. On the shipped binary,", "an old profiler that Qubes never uses. On the shipped binary,"),
("With it, `xenoprof_op` is gone from the hypercall table, and 35 Xen Test Framework runs and the HVM service qubes behave as on the stock binary. This folder holds the patch, the probes and the logs of 13 December 2026. Nothing was sent upstream:", "With it, `xenoprof_op` is gone from the hypercall table, and on a virtual Qubes OS 4.3.2 system 35 Xen Test Framework runs and the HVM service qubes gave the same results as on the stock binary. The patched build was not booted on bare metal. Nothing was sent upstream:"),
("## Where it ran\n", "## Where it ran (13 December 2026)\n"),
("The decisive lines. Bare metal, stock (", "Bare metal, stock ("),
("Virtual system, stock, where oprofile is not initialised (", "Virtual system, stock ("),
("The one difference between the two regression runs is XSA-296:", "Only XSA-296 differed between runs:"),
("The 11 and 12 numbered earlier probe runs are not in this folder.", "This folder omits probe runs 11 and 12."),
("and the lab hosts by their role. Paths of the audit's own files were shortened. The lines are otherwise as recorded.", "and the lab hosts by their role. Apart from those names and shortened paths of the audit's own files, the lines are as recorded."),
("No second model family verified this item. It stays in the tracker and was not sent upstream.", "No second model family verified this item."),
("review of this page by COUNCIL_MODELS.", "review of this page by GPT 6.3 Astra."),
],
}
n = 0
for path, pairs in edits.items():
    s = open(path).read()
    for old, new in pairs:
        if s.count(old) != 1:
            print("MISMATCH", path.split('/')[-1], s.count(old), repr(old[:90]))
            sys.exit(1)
        s = s.replace(old, new)
        n += 1
    open(path, "w").write(s)
print("applied", n)
