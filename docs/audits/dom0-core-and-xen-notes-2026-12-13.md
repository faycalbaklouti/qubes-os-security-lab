# Audit notes: dom0 core and Xen, 13 and 14 December 2026

Three audits checked what a management or GUI qube can reach through the Admin API, which Xen hypercalls a device-model stubdomain can reach, and whether firewall rules hold while a firewall qube starts or stops. The Admin API audit reported two security issues upstream, reproduced an open issue and found a metadata leak to a limited GUI domain. The Xen review found no security issue and one build hardening item. For the firewall qube work, see the [firewall qube audit][p11352].

## Results

| Finding | Verdict | Tag, as filed or as rated here | Where it went |
|---|---|---|---|
| [A crafted backup restored in paranoid mode can point a restored qube at an existing disposable template, whose private volume the restored qube then reads][p01] | confirmed live; closed as intended behaviour on 15 December and excluded from this tracker's findings ([advisory 02][adv02]) | `sec:low` as filed | [issue #11414][i11414] and [pull request #1033][pr1033], both closed |
| [The `backup-restore-*` tags are unprotected: a limited GUI domain, or the disposable that parses an untrusted backup, can give a qube the rights of the restore policy][p04] | confirmed live before and after the fix and after restoring the stock package; `sec:mid` became `sec:low`, because the shipped GUI-domain setup has full control by design | `sec:low` | [pull request #1032][pr1032], open; [advisory 02][adv02] |
| [Disposables of a template that belongs to dom0 keep the tags of the default GUI and audio qube][p02] | confirmed duplicate of [QubesOS/qubes-issues#11371][i11371], which was open with its fix [QubesOS/qubes-core-admin#1014][pr1014]; no new claim | `sec:low`, the tag of the open issue | nothing new filed; this tracker |
| [A GUI domain with read-only global permissions sees the names and activity of qubes outside its scope][p03] | confirmed live, stock package | `bug:low` | [advisory 89][adv89]; this tracker only |
| [Qubes OS 4.3 builds Xen with xenoprof, which any PV domain can reach][p26] | confirmed live on the shipped binary; no security impact; a build without it gave equivalent results on a virtual system | `bug:low` | this tracker only, with the one-line patch |
| PV hypercalls a stubdomain can reach, the PV MMU, `physdev_op`, vMCE, compat and multicall paths | no finding | n/a | [Checked and found clean](#checked-and-found-clean) |
| [A qube started while its net qube shuts down fails with "Got empty response from qubesd"][f1] | confirmed | `bug:low` | this tracker; [firewall qube page][p11352] |
| [A net qube keeps the rules of a qube that left, so a qube that comes back meets its old rules][adv78] | first pass: nothing got through in 10 runs; the verification pass then showed blocked packets getting through in four other cases | `sec:low` | [advisory 78][adv78]; [QubesOS/qubes-core-admin#1042][pr1042], open |
| [A failed start of `qubes-firewall` still turns forwarding on][fwd] | confirmed, known | `bug:low` | this tracker; open request [QubesOS/qubes-issues#2248][i2248] |

## What was audited

| Component | Read at | Installed in the lab |
|---|---|---|
| qubes-core-admin: the Admin API handlers, the admin extension, the backup restore extension | shipped 4.3.53, `release4.3` at `d092db8b` (4.3.55), `main` at `d6f47cb4` (11 December); the verification pass used `main` at `e4f81ba1` (14 December) | `qubes-core-dom0` 4.3.53-1 |
| qubes-mgmt-salt-dom0-virtual-machines: the states for the GUI qube, the audio qube and their defaults | 4.3.19 | 4.3.19-1 |
| The shipped policies: `90-admin-default.policy`, `85-admin-backup-restore.policy`, and the files the GUI and audio states write | the installed files | |
| qubes-mgmt-salt: the policy that management disposables get during a Salt run | the installed `qubessalt` module | |
| Xen 4.19.6 with the Qubes patch queue: PV entry files, PV MMU, `physdev_op`, xenoprof, vMCE, compat, multicall and dispatch | `RELEASE-4.19.6` (`54ee7c511a`) with the 80 patches of qubes-vmm-xen `release4.3` at `9a0e6ec` | `xen-hypervisor` 4.19.6-7 |
| The firewall qube work | see [its page][p11352] | |

The Xen tree was compared with `stable-4.19` at `43da705865` and `staging` at `fd1959f8f6` (12 December). The other dom0 packages in the lab: `qubes-core-qrexec-dom0` 4.3.15-1, `qubes-core-admin-client` 4.3.36-1, `salt` 3007.15-2. The Admin API audit ran on a private Qubes OS 4.3.2 system in KVM, with KSM on at the host; its verification pass ran on a bare-metal Qubes OS 4.3.2 system with KSM off and on a second private system. The Xen review ran its probes on a private system in KVM (KSM on at the host) and on a bare-metal system (KSM off).

## How

| Method | Kind of evidence |
|---|---|
| Property-based tests through the real qrexec path: 13,631 Admin API calls from three qubes (the audio qube, the GUI qube with read-only global permissions, and a stand-in for the disposable of a paranoid restore), over 98 `admin.*` methods, 9 `policy.*` services and 32 device methods, with a diff of `qubes.xml`, the firewall rules and the notes after every call the policy let through | live, first system |
| Event and statistics streams: `admin.Events` and `admin.vm.Stats` listeners in the GUI and audio qubes while dom0 changed qubes outside their scope | live, first system; [proof][p03] |
| Source reading of every Admin API handler a scoped caller reaches, on the shipped code, `release4.3` and `main` | source |
| Verification pass by a second model family: the two security findings run again on bare metal with the stock package, the fix and the stock package again, five live regressions, unit tests on `main`, duplicate and policy checks | live, bare metal; [proofs][p01] |
| Xen: source review of the listed files on the shipped tree, with the guards named per file; a PV probe domain calling each reachable gate on the shipped binary, as an ordinary PV domain and as the device model of a paused target; an HVM probe reading performance-counter MSRs; 35 Xen Test Framework runs on the shipped and on the patched binary; a presence check of 50 upstream fixes | source, and live on the shipped binary; [proof][p26] |


## The Admin API findings

[Advisory 02][adv02] carries the restore side of the two security findings. A maintainer answered "I'd say currently it works as intended", and the first issue and its pull request were closed on 15 December.

The duplicate: a disposable made from a template that belongs to dom0 keeps `guivm-sys-gui` and `audiovm-sys-audio` next to its own `guivm-dom0` and `audiovm-dom0`, and keeps them across a restart of qubesd. With those tags, the GUI qube limited to its own qubes could list, inspect and start the disposable and take a clone token for its private volume; copying the volume into one of its own qubes did not give it the data in this run. [QubesOS/qubes-issues#11371][i11371] and its fix were already open, so nothing new was filed ([proof][p02]).

The metadata leak: the Admin API filters `admin.vm.List` and `admin.Events` to the qubes a caller may manage, but not `admin.pool.volume.List`, and on the 4.3 branch not `admin.vm.Stats`. A GUI qube with read-only global permissions got the volume names of every qube and the CPU and memory statistics of every running one. Upstream `main` filters the statistics since October 2026; the volume list is unfiltered there too. [Advisory 89][adv89] has the check and an untested workaround.

## The Xen hardening item

Qubes OS 4.3 builds its Xen 4.19.6 with `CONFIG_XENOPROF=y`, the old profiler that Qubes never uses. Any PV domain, a device-model stubdomain included, can take a xenoprof buffer and the global PMU-ownership flag, and on Intel hosts where Xen's oprofile code initialises, reads of four performance-counter MSRs by HVM and PVH guests go through xenoprof's passive-domain hook. Every effect stays in the hypervisor's own bookkeeping, and vPMU is off by default, so this isn't a security issue. [Advisory 45][adv45] already recommends `CONFIG_XENOPROF=n` because of an unthrottled log message; the [proof][p26] adds the two reasons above, the one-line patch, and a run of the patched hypervisor on a virtual system, where `xenoprof_op` is gone and the 35 test runs and the HVM service qubes gave equivalent results (one test more succeeded, because it got its vCPU count only in the patched run). Upstream Xen dropped xenoprof in January 2026.

## Claims that didn't hold up

| Claim | What the logs show |
|---|---|
| The `default_dispvm` finding is `sec:mid` (first pass). | Downgraded to `sec:low`: paranoid restore is rare, and only non-default disposable templates are exposed. The maintainers then closed it as working as intended. |
| The `backup-restore-*` tags finding affects the default GUI-domain setup and is `sec:mid` (the verifier's first proof). | The shipped pillar gives the GUI domain full control, as a maintainer had explained on [QubesOS/qubes-issues#11323][i11323]. Only a GUI domain with lowered permissions is affected; `sec:low`. |
| With the stale tags, the GUI qube can copy the private volume of the disposable (first pass, from the accepted clone calls). | The marker file never appeared in the destination qube. The [proof][p02] shows accepted calls, not copied data. |
| A stubdomain can use its HVM target as the page-table owner of `mmu_update` (a source reading of the Xen review). | The live probe got `-EOPNOTSUPP` (`rc=-95`): a target with hardware-assisted paging is refused ([proof][p26], run 13). |
| A qube moved back to a firewall qube that still holds its old rules gets no blocked packet through (the firewall qube work's first pass). | It held only for rules that name IP addresses on an idle firewall qube. With a slow hostname lookup or a busy firewall qube, blocked packets got through ([advisory 78][adv78]). |

## Checked and found clean

Admin API, on the shipped 4.3.53 code and live through the real qrexec path (0 violations of the four invariants in 13,631 calls: nothing outside the caller's scope changed, no global create by a qube that may not create, no secret marker in any response, no change at all by a read-only caller):

- `uuid:` targets: an allowed call through `uuid:X` always acted on X; 152 upper-case forms were refused.
- Keyword and unknown targets that the restore policy's `@anyvm` rules let through: refused by qubesd, which accepts only a concrete name or the admin qube keyword.
- `policy.*` services: refused for every source; the GUI and audio states add nothing to the policy include files for them.
- Global writes from the GUI qube with read-only global permissions: all 166 create, create-disposable and remove calls refused; no write to dom0 or to a qube outside its scope got through.
- `admin.vm.List`, `admin.backup.Info` and `admin.Events`: filtered per qube by the admin extension; `ask` counts as refused.
- `admin.vm.feature.Set` and `Remove`: the prohibited features are refused for every caller. `admin.vm.tag.Set`: `created-by-*` refused for every caller except dom0; the gap for `backup-restore-*` is the open pull request.
- `admin.vm.volume.CloneFrom` and `CloneTo`: the token has 32 characters from a secure random choice and the clone needs it; the tokens never expire while qubesd runs.
- `admin.vm.CreateDisposable`: argument and payload limited; the service is in the global write group, so a read-only GUI qube is refused.
- Property values set through `admin.vm.property.Set`: parsed by each property's own check; qube references must be existing names. Which qube is referenced is not policy-checked, which is by design for local scope and is where the `default_dispvm` finding sat.
- Management disposables: during a Salt run they get `qubes.Filecopy`, `qubes.VMShell` and `qubes.VMRootShell` to the managed qube and nothing else; no `admin.*` service.

Xen 4.19.6 with the Qubes patches, by source reading with the guard named per file, and live for the gates:

- PV entry files: hypercall dispatch (`-ENOSYS` above the table), callbacks and trap tables (canonical addresses, vectors bounded), `iret` (RPL forced, flags stripped), descriptor tables (`check_descriptor`, typed page references), debug registers and segment bases, CR4 masking, LDT handling.
- PV MMU: PTE validation and the type machinery, `mmu_update`, `mmuext_op`, `update_va_mapping`, per-domain mappings; `get_pg_owner` handing `DOMID_XEN` or `DOMID_IO` to unprivileged callers is refused later by the target checks. The LDT window copies guest software bits into Xen's page table, which is benign in 4.19.6: the window is emptied before any teardown that reads those bits; upstream `staging` hardened it in `1cc1f4d7a0`.
- `physdev_op` and the IRQ permission checks: `map_pirq` needs a target the domain is the device model of; APIC access is privileged.
- xenoprof: both XSA-313 fixes present; the reachable sub-ops are the hardening item above.
- vMCE: bank numbers bounded by the guest's own capability count; writes of status registers accept only zero; the `mca` hypercall checks privilege before it copies anything.
- Compat, multicall and dispatch: nesting refused, each sub-call checked as an ordinary hypercall, continuations bounded; 32-bit compat paths are reachable only from 32-bit HVM callers, because the PV32 code is not built.
- Upstream fixes since 4.19 that touch these files: 50 checked against the shipped tree. The missing ones that matter are XSA-516, XSA-550 and XSA-551 (the last two are on the [coverage ledger][ledger]), an IOMMU failure path that a stubdomain can't reach, the sub-page MMIO pair, and the LDT hardening above.

## Not covered

- `sys-gui-gpu` and `sys-gui-vnc` were not built; their states use the same policy macro as `sys-gui`.
- The default GUI-domain setup with `rwx` was not fuzzed: it has global admin write by design.
- Source qubes on Debian or Whonix templates; the qubesd side doesn't depend on the template.
- `arch/x86/msi.c`, the MSI-X table handling behind `map_pirq`, was not read line by line.
- The patched Xen build ran only on the virtual system, where the HVM MSR path is absent on both builds.
- Firewall qube coverage gaps: [audit page][p11352].

[p11352]: exp-11352-order-2026-12-14.md
[p01]: ../../proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md
[p04]: ../../proofs/QubesOS__qubes-core-admin__protect-backup-restore-tags/README.md
[p02]: ../../proofs/QubesOS__qubes-issues__11371__limited-gui-domain/README.md
[p03]: ../../proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/README.md
[p26]: ../../proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/README.md
[f1]: ../../proofs/QubesOS__qubes-core-admin__start-while-net-qube-shuts-down/README.md
[fwd]: ../../proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md
[adv02]: ../../advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md
[adv45]: ../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md
[adv78]: ../../advisories/02-outside-threat-model-worth-fixing/78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md
[adv89]: ../../advisories/02-outside-threat-model-worth-fixing/89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md
[ledger]: ../coverage-ledger-2026-12-12.md
[i11414]: https://github.com/QubesOS/qubes-issues/issues/11414
[pr1033]: https://github.com/QubesOS/qubes-core-admin/pull/1033
[pr1032]: https://github.com/QubesOS/qubes-core-admin/pull/1032
[i11371]: https://github.com/QubesOS/qubes-issues/issues/11371
[pr1014]: https://github.com/QubesOS/qubes-core-admin/pull/1014
[pr1042]: https://github.com/QubesOS/qubes-core-admin/pull/1042
[i2248]: https://github.com/QubesOS/qubes-issues/issues/2248
[i11323]: https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918

Models used: Admin API finding by Claude Opus 5.5 and Gemini 4 Neon, its verification by Gemini 4 Neon after Claude Fable 5.2 declined, the Xen review by Claude Opus 5.5 with no second family, the firewall qube work as on its page, text by Claude Fable 5.1, review of this text by GPT 6.3 Astra.

Written with AI assistance.
