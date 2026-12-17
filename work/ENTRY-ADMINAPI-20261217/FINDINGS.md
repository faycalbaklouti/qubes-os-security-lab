# FINDINGS: ENTRY-ADMINAPI-20261217

One lead with a live decisive observation (L1), one lead closed as by design (L2) and two non-security observations. No finding in this lane is confirmed by a second model family yet; the verifier lane ENTRY-ADMINAPI-20261217-ver decides. Nothing was queued or posted.

| ID | What | Evidence tier | Proposed kind:priority | Status |
|---|---|---|---|---|
| L1 | A GUI domain in a limited mode (`admin-global-permissions` set to `ro`, or removed) can still assign dom0's PCI devices to the qubes it displays, and change their configuration | live, bare metal (perf2bm, Qubes OS 4.3.2, KSM off) | `sec:low` | lead, for the verifier |
| L2 | A limited GUI domain can read any disposable template's private volume by pointing its own `default_dispvm` at it | source reading | none | closed: maintainers call this mechanism intended (qubes-issues#11414) |
| O2 | main's `_validate_feature_name` accepts `+`, unlike its docstring and release4.3 | source reading | `bug:low` at most | tracker note only |
| O3 | `DeviceCollection.assign()` stores an assignment before the refusable `device-pre-assign` event, so a USB assignment the usb-proxy refuses stays in memory | source reading | `bug:low` at most | tracker note only |

O1, the empty-payload regression of `admin.vm.firewall.Set` and `admin.vm.notes.Set` on main, is FW44's finding (our qubes-core-admin#1019) and is not repeated here.

## L1: limited GUI domains keep the right to assign dom0's devices

### Security grounds

- **Attacker:** code running in a GUI domain (`sys-gui`, `sys-gui-vnc` or `sys-gui-gpu`) that the user set up in a limited mode, for example through a bug in the GUI stack that every displayed qube talks to. The attacker controls the GUI domain's qrexec calls to dom0.
- **Boundary:** dom0's own PCI devices and the system's device configuration. On qubes-issues#11323 marmarek wrote that "Assigning devices is inherently privileged operation. When setting up limited Interface qube, such operations should not be granted", and that with `admin-global-permissions` disabled "sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices)".
- **Precondition:** the opt-in GUI domain set up with the shipped Salt formula, with the pillar key `admin-global-permissions` set to `ro` (the GUI domain page offers this) or removed (the limited setup in marmarek's comment). Installs without a GUI domain, and GUI domains in the default `rwx` mode, are not affected (`rwx` has full control by design).
- **What was shown:** on bare-metal Qubes OS 4.3.2, a qube holding exactly the policy that the installed formula writes for a GUI domain with no `admin-global-permissions` key assigned dom0's PCI device `00:14.2` to a qube it displays. qubesd answered `0` and wrote the assignment to `qubes.xml`. In the same mode the GUI qube's global write call (`admin.vm.Create.AppVM`) and a device call on a qube it does not display were refused. The target qube was never started, so no device was passed through.

### Mechanism

- `qvm/template-gui.jinja:55-61` on main (`:53-59` on release4.3) appends two lines to `/etc/qubes/policy.d/include/admin-local-rwx` in every mode: `<gui> @tag:guivm-<gui> allow target=dom0` and `<gui> <gui> allow target=dom0`. The pillar key selects only the global lines (`:63-83`).
- The generated `90-admin-default.policy` sends `admin.vm.device.{pci,block,usb,mic}.{Assign,Attach,Set.assignment,Unassign,Detach}` to `include/admin-local-rwx` (shipped 4.3.2 on perf3bm: lines 23-38 and 79-97, `logs/raw/perf3bm-policy.log`).
- `admin.vm.device.<class>.Assign` (`qubes/api/admin.py:2050` on main, `:1562` on release4.3) checks the policy against the frontend only (`self.dest`). The backend comes from the qrexec argument (`VirtualDevice.from_qarg`, `load_device_info`, `admin.py:2070` on main) and is not checked against the caller's scope. #11323 described that part, and maintainers called it intended for the `rwx` mode.
- EXP-U51's published policy decision tables already show these calls allowed with `ro` and with no key (`proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/decisions-fix/decisions-unset.txt:233-248`, tracker commit `001b2a063`). Its README states "With `ro` and with no key, every decision for the local services is the same as with `rwx`." No record ties this to the limited-mode statement on #11323.

The same grant lets a limited GUI domain change the configuration of every qube it displays (`admin.vm.property.Set`, `admin.vm.feature.Set`, `admin.vm.volume.Import`, `admin.vm.firewall.Set`, and so on). The run showed one such call (`admin.vm.property.Set+label`).

### Live run

Bare-metal perf2bm, Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19`, `qubes-core-admin-client-4.3.36`), Xen 4.19.6, KSM off, dom0 boot_id `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, 17 Dec 19:53 UTC, under `/root/e2e/LOCK`. aws3, aws4 and e2e1 were unreachable and the main nested lab was down, so the run used bare metal. It assigned a device only to a halted qube and never started that qube.

Setup: a one-line state calls the installed formula's own macro, `gui_common('e2e-entryadm-gui')` from `qvm/template-gui.jinja` (sha256 `67dcc752...`, owned by `qubes-mgmt-salt-dom0-virtual-machines-4.3.19`). There is no pillar for that name, which is the same as a removed `admin-global-permissions` key. Two throwaway qubes: `e2e-entryadm-gui` (the GUI qube, no network) and `e2e-entryadm-work` (`guivm=e2e-entryadm-gui`, so it carries the tag `guivm-e2e-entryadm-gui`). The GUI qube is a plain AppVM with the formula's policy, not a formula-built `sys-gui`; qubesd and the policy engine see the same grants.

Decisive lines (`logs/l1-perf2bm/l1-check.log`):

```
/etc/qubes/policy.d/include/admin-local-rwx:11:e2e-entryadm-gui @tag:guivm-e2e-entryadm-gui allow target=dom0
/etc/qubes/policy.d/include/admin-local-rwx:12:e2e-entryadm-gui e2e-entryadm-gui allow target=dom0

$ echo -n 'name=e2e-entryadm-x label=red' | qvm-run -p e2e-entryadm-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' ...
Request refused
rc=126

$ qvm-run -p e2e-entryadm-gui 'qrexec-client-vm default-dvm admin.vm.device.pci.Assigned' ...
Request refused
rc=126

$ qvm-run -p e2e-entryadm-gui 'qrexec-client-vm e2e-entryadm-work admin.vm.device.pci.Assign+dom0+00_14.2 < /tmp/assign-payload' | od -c | head -3
0000000   0  \0
0000002
rc=0

$ grep ... /var/lib/qubes/qubes.xml
611-      <devices class="pci">
612:        <device backend-domain="dom0" id="00_14.2" mode="required" identity="0x8086:0x43ef::p050000"/>
613-      </devices>
```

The payload was built in dom0 with the stock `qubesadmin` classes, as `qvm-pci attach --persistent` sends it: `device_id='0x8086:0x43ef::p050000' port_id='00_14.2' devclass='pci' backend_domain='dom0' mode='required' frontend_domain='e2e-entryadm-work'` (`logs/l1-perf2bm/assign-payload.txt`). The device is the PCH's shared SRAM, chosen because it would do no harm if a start were attempted by mistake.

Cleanup in the same run: the assignment was removed, both qubes deleted, and the four include files restored from a backup. sha256 matched before and after, `rpm -V` output was identical, no `e2e-entryadm` qube was left, and START/END lines are in `/root/e2e/SWAP.log`. A separate read-only check afterwards confirmed it (no qube, policy file, state file or include line left; lock free).

Not shown, on purpose: starting the qube with the assignment (real passthrough of a dom0 device), and `admin.vm.device.pci.Attach` on a running qube. Both follow the same policy decision and the same handler path, and the policy engine allows them in this mode (EXP-U51 decisions). What a qube can then do with a dom0 device it controls (DMA under the IOMMU, the device's own data) is the usual meaning of PCI passthrough and was not tested here.

### Main branch

`template-gui.jinja` on main writes the same `admin-local-rwx` lines (`:55-61`). The main device handler (`admin.py:2050`) and its permission event are unchanged in what they check, apart from the decorator flags. The main side rests on source reading; the live run used release 4.3.2 packages.

### Duplicate search

- Ours: qubes-issues#11323 (closed "R: not applicable", 2 Dec) reported the missing backend check for GUI domains in general; marmarek answered for the `rwx` mode and described the limited mode as not modifying devices. Tracker `advisories/retracted/RETRACTED-19-...` withdrew our advisory and says not to reopen it "without a new, independently verified trust boundary". qubes-issues#11416 (open in the GitHub snapshot of 17 Dec 19:06 UTC) and qubes-mgmt-salt-dom0-virtual-machines#102 (open on 16 Dec per tracker advisory 84), both ours, advisory 84, EXP-U51 and EXP-U51-ver cover only the global lines left behind after lowering the pillar. The JUDGE-QUEUE items `EXP-U51-ver-qubes-mgmt-salt-template-gui-admin-rwx` and `EXP-U51-qubes-doc-gui-domain-admin-rights` cover the same global lines and the documentation.
- Upstream, anonymous GitHub search on 17 Dec: `repo:QubesOS/qubes-issues "admin-global-permissions"` finds only #11416 and #11323; `"admin-local-rwx"` finds nothing else on this topic (`logs/raw/gh-search.json`).
- Result: not a duplicate, but a follow-up to a report of ours that maintainers closed. The verifier has to decide whether the limited-mode observation is the new boundary retraction 19 asks for, or whether maintainers would see it as "Something in between requires manual configuration not covered by salt formula we provide" (marmarek, same comment).

### Proposed kind and priority

`sec:low`: two opt-in steps (a GUI domain, then its limited mode), the attacker needs the GUI domain first, and the boundary crossed is dom0's hardware and the device configuration that the maintainer said the limited mode must not change. If the verifier reads the limited mode as unsupported "manual configuration", this becomes a `feat`/documentation question about what the formula's limited mode grants. In either case the owning layer is `qvm/template-gui.jinja` (which local services a limited GUI domain gets), not the device handler in qubesd, whose backend behaviour is intended per #11323.

## L2: limited GUI domain reads a disposable template's private volume (closed, by design)

A limited GUI domain holds `admin-local-rwx` on itself, so it can set its own `default_dispvm` to any disposable template (`setter_disposable_template`, `qubes/vm/__init__.py:148`, only checks `template_for_dispvms`). Under the default `qubes.VMShell * @anyvm @dispvm allow` (`90-default.policy:102`), it can then open a shell in a disposable that carries that template's private data. This is the mechanism of EXP-U23-01 with another caller. Maintainers answered EXP-U23-01 on qubes-issues#11414 ("I'd say currently it works as intended", marmarek) and on qubes-core-admin#1033 ("A disposable template private volume shouldn't hold any secrets as it can be the base of multiple disposables", ben-grande), and we closed both. Because the same reasoning covers this caller, L2 is recorded as by design. It was not run in a lab and nothing is proposed.

## O2: main accepts `+` in feature names

`_validate_feature_name` (`qubes/api/admin.py:105-114` on main) uses `\A[a-zA-Z0-9_.+-]+\Z`, while its docstring and release4.3's inline check (`[a-zA-Z0-9_.-]`) leave out `+`. Qrexec policy matches feature arguments exactly, so no policy grant widens. A feature whose name contains `+` collides with the `+deferred` suffix that `admin.vm.feature.CheckWithTemplate` parses (`_get_template_feature_options`, `admin.py:1425`). That parsing is already tracked as qubes-issues#11374 and qubes-core-admin#1017 (ours; EXP-U36). Tracker note at most; no security impact demonstrated.

## O3: a refused USB assignment stays in memory

`DeviceCollection.assign()` (`qubes/devices.py:283` on main, `:253` on release4.3) adds the assignment to the set and only then fires `device-pre-assign:<class>`, a pre-event that may refuse. The usb-proxy's handler refuses every USB assignment that carries options (`qubesusbproxy/core3ext.py:764` on main, `:798` on release4.3, "USB device assignment does not support user options"). The refusal reaches the caller, but the assignment stays in `_set` and the next `app.save()` of any other call writes it to `qubes.xml`. A caller allowed to call `Assign` could have assigned the device without options anyway, so no security impact is demonstrated. Source reading only, not run; non-security, so a tracker note only. Searched: EXP-U2 finding-03, EXP-U18, EXP-U41 and the usb-proxy PR-65 notes mention pre-assign but not this order.

## Out of scope, noted

- Qube-requested reboot (`56b3b941`, committed on main 13 Dec 2026): a qube reboots itself and qubesd restarts it if `allowed_reboots` allows (default 0); `allowed_reboots_counter` is in `PROHIBITED_PROPERTIES`. It is not an Admin API call and was not reviewed beyond that.
- The default `rwx` GUI domain has full control by design (#11323), so handlers that only it and dom0 reach were read for robustness only (`INVENTORY.md`, rows marked "no boundary").
