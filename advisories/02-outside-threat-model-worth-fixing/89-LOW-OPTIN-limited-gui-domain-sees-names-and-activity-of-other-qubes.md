# A GUI domain with read-only global permissions sees the names and activity of qubes outside its scope

Security grounds: an attacker who controls a GUI domain whose global Admin API permissions were lowered to read-only learns which qubes exist on the system and, on Qubes OS 4.3, how much CPU and memory each running qube uses. The policy lets such a GUI domain manage only the qubes assigned to it, and the Admin API filters `admin.vm.List` and `admin.Events` to that scope. Two other global read calls don't filter: `admin.pool.volume.List` returns the volume names of every qube, and on the 4.3 branch `admin.vm.Stats` streams the statistics of every running qube. The precondition is the opt-in read-only setup (`admin-global-permissions: ro` in the pillar of the GUI domain). The shipped pillar gives the GUI domain full control by design. On Qubes OS 4.3.2 with the stock package, `sys-gui` got 42 volume names, `vault` included, and 439 statistics events about six qubes outside its scope in four minutes. It read nothing from the volumes of those qubes and changed nothing.

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`bug:low`). The grounds above are stated as on every page in this folder. Both reviews rated this a bug, because only names and activity cross the scope, in an opt-in setup, and the GUI domain already shows and controls the windows of the qubes it manages. [Advisory 77][adv77] rates activity between ordinary qubes `sec:low`; here the observer is a GUI domain the user trusts with the windows of its qubes. |
| **Affected version** | Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53-1, tested. The 4.3 branch at 4.3.55 has the same code. Upstream `main` filters `admin.vm.Stats` since 12 October 2026 and still returns the whole volume list on 16 December 2026, by source reading. |
| **How it was proven** | Live on one private Qubes OS 4.3.2 system in KVM, stock package, `sys-gui` set up with the shipped Salt state and `admin-global-permissions: ro`. |
| **Verified fix** | None. The statistics fix on `main` was reviewed, not tested. The volume list has no fix anywhere. |
| **Upstream** | Not reported: since 14 December 2026 this audit sends only security fixes, and the maintainers [asked][devel] that findings from code analysis give way to problems users report. |

See the [proof folder][proof] for the scripts and logs, and the [audit notes][notes] for the other findings.

## Impact

The default Admin API policy groups services into four files by scope and write access ([`generate-admin-policy`][gen]). The GUI domain's Salt state adds the domain to `admin-local-rwx` for its own qubes and, with `admin-global-permissions: ro`, to `admin-global-ro` ([template-gui.jinja, lines 63-83][jinja]). `admin.vm.List`, `admin.Events`, `admin.vm.Stats` and `admin.pool.volume.List` are all global read services, so the GUI domain may call them on dom0. For the first two, the qubesd admin extension omits every qube the policy denies that service on ([ext/admin.py, lines 95 and 135][filters]). On 4.3, neither remaining call filters results. On `main`, the volume list is still unfiltered. The documentation promises nothing about what a read-only GUI domain may learn. The intent that a scoped caller sees only its scope is in those two filters and in the upstream commit that filtered the statistics "to support multiple sys-gui with different privileges" ([4c9e3d0b][fix-stats]).

A GUI domain limited to three qubes got this `admin.vm.Stats` stream from dom0 ([stats log][stats], parsed; six of the named qubes were outside its scope):

```text
(app) connection-established
dom0 vm-stats memory_kb=4177920 cpu_time=4247457 cpu_usage=0 cpu_usage_raw=0
sys-net vm-stats memory_kb=1007660 cpu_time=2478894 cpu_usage=0 cpu_usage_raw=0
sys-firewall vm-stats memory_kb=4079672 cpu_time=3691467 cpu_usage=0 cpu_usage_raw=0
```

In four minutes, 439 of the 625 events were about `vault`, `sys-net`, `sys-firewall`, `sys-audio` and two test qubes, none of which it may manage. The same GUI domain got 42 lines from `admin.pool.volume.List+vm-pool`, among them:

```text
qubes_dom0/vm-anon-whonix-private
qubes_dom0/vm-personal-private
qubes_dom0/vm-vault-private
qubes_dom0/vm-work-private
```

`sys-audio` isn't in `admin-global-ro`, so its statistics request was refused.

## Am I affected?

In dom0, for a GUI domain named `sys-gui` (use `sys-gui-gpu` or `sys-gui-vnc` for those variants):

```sh
grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-ro \
  /etc/qubes/policy.d/include/admin-global-rwx
```

Lines in `admin-global-ro` mean the GUI domain has global read access, and both calls answer it with the whole system. Lines in `admin-global-rwx` mean it has full control, the shipped default ([advisory 84][adv84]).

To see it from inside the GUI domain:

```sh
qrexec-client-vm dom0 admin.pool.volume.List+vm-pool </dev/null | tr '\0' '\n'
```

If this prints the volumes of qubes the GUI domain doesn't manage, you are affected. The test returned `0` and 42 volume names ([volume list][vols]). If your storage pool isn't named `vm-pool`, `qrexec-client-vm dom0 admin.pool.List </dev/null | tr '\0' '\n'` lists the pools.

## Workaround

In dom0, deny both services to the GUI domain in `/etc/qubes/policy.d/30-limit-gui-domain.policy`:

```text
admin.pool.volume.List  *  sys-gui  @adminvm  deny
admin.vm.Stats          *  sys-gui  @adminvm  deny
```

The first matching rule in filename order wins, so these rules precede `90-admin-default.policy`. This workaround was not tested. The GUI domain's Qubes Domains tray widget then loses its CPU and memory figures, which come from `admin.vm.Stats` ([domains.py, line 1439][tray]), and tools that list the volumes of a pool through the client library stop working there. dom0 is not affected.

## Verify

Run the second command of "Am I affected?" again from inside the GUI domain. It should print `Request refused`. The same for `qrexec-client-vm dom0 admin.vm.Stats </dev/null`.

## Fix state

`admin.vm.Stats` is filtered per qube on upstream `main` since [4c9e3d0b][fix-stats] ("Filter admin.vm.Stats per qube", 12 October 2026): a caller gets the statistics of the qubes the policy lets it call `admin.vm.Stats` on. The 4.3 branch doesn't have that commit at 4.3.55.

`admin.pool.volume.List` has no filter on `main` at [fb2b66d8][main-vols] (16 December 2026). A fix would add a handler for `admin-permission:admin.pool.volume.List` to the admin extension that keeps a volume only if the caller may call `admin.vm.volume.List` on the qube that owns it, like the handlers for `admin.vm.List` and `admin.vm.Stats`; kernel volumes belong to no qube and would stay.


## Technical details

The links point at qubes-core-admin `release4.3` at `d092db8b` (4.3.55) unless they say `main`.

| What happens | Code |
|---|---|
| `admin.pool.volume.List` and `admin.vm.Stats` are global read services | [admin.py, lines 816-819][vols-r43] and [lines 2101-2104][stats-r43] |
| The default policy includes `admin-global-ro` for such services | [`generate-admin-policy`][gen] |
| The GUI domain's state adds it to `admin-global-ro` when the pillar says `ro` | [template-gui.jinja, lines 63-83][jinja] |
| `admin.vm.List` and `admin.Events` are filtered per qube | [ext/admin.py, lines 95 and 135][filters] |
| `admin.vm.Stats` is filtered per qube on `main` only | [ext/admin.py on main, line 177][stats-main] |
| `admin.pool.volume.List` returns every volume of the pool on `main` too | [admin.py on main, lines 1082-1088][main-vols] |

## What was not tested

- A dom0 built from `main`. Only the two source files were reviewed.
- `sys-gui-gpu` and `sys-gui-vnc`. Their states use the same policy macro, with their own name.
- The workaround.
- Pools other than `vm-pool`.

[proof]: ../../proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/README.md
[stats]: ../../proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/events-sys-gui-ev-stats.txt
[vols]: ../../proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/f03-pool-volume-list-sys-gui.log
[notes]: ../../docs/audits/dom0-core-and-xen-notes-2026-12-13.md
[adv77]: 77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md
[adv84]: 84-LOW-OPTIN-sys-gui-keeps-global-admin-write-access.md
[gen]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes-rpc-policy/generate-admin-policy
[jinja]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/template-gui.jinja#L63-L83
[filters]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/ext/admin.py#L95-L135
[vols-r43]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/api/admin.py#L816-L819
[stats-r43]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/api/admin.py#L2101-L2104
[stats-main]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/admin.py#L177
[main-vols]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L1082-L1088
[fix-stats]: https://github.com/QubesOS/qubes-core-admin/commit/4c9e3d0b7ea1f9642102f4ceffbb80d68ffdaa76
[tray]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/tray/domains.py#L1439
[devel]: https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, text by Claude Fable 5.1, review of this text by GPT 6.3 Astra.

Written with AI assistance.
