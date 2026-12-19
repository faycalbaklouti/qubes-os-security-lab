# <a name="paranoid-backup-restore-keeps-some-settings-and-netfake-ip-values-are-not-validated"></a>Paranoid backup restore can leave a restore-only tag on restored qubes, and `net.fake-ip` values are not validated

A backup restored in paranoid mode can leave a restore-only tag and some settings on the restored qubes, and dom0 accepts any text as a qube's fake IP address. If you restored an untrusted backup in paranoid mode, run the checks in [WORKAROUNDS.md, section 3][wa3].

This audit reports the leftover tag as a security issue: the pull request for its dom0 fix, [qubes-core-admin#1032][pr1032], carries the tag `[sec:low]`, and no maintainer has answered it yet. The attacker is a crafted backup that the user restores in paranoid mode. The disposable that parses it may set tags on the qubes it restores, so the backup can leave `backup-restore-mgmt` on a restored qube. That tag gives the qube restore-only rights in the policy of dom0, such as listing all qubes and creating qubes. A limited interface qube with admin rights on itself can also set the tag on itself, once its global admin permissions are narrowed from the default `rwx` to `ro` or removed. Both setups are uncommon.

Live runs on Qubes OS 4.3.2 showed both setups, and the fixes stopped them. On bare metal on 12 December 2026, a restored qube kept the tag with the stock client and could list all qubes ([proof][proof543]). On 14 December a limited interface qube tagged itself on bare metal ([proof][proof-tags]). The same day a restore in a virtual machine let a restored qube list all qubes and create one ([proof][proof1032]).

The second review pass had placed this page outside the Qubes threat model on 30 November 2026, before those runs. The page stays in this folder so that links to it keep working.

The missing `net.fake-ip` validation is not a security vulnerability under the Qubes threat model, because a bad value reaches only that qube's own network rules. It is still worth fixing, because the value ends up in firewall rules.

| <a name="status-after-the-second-review-pass"></a>Status | 15 December 2026 |
|---|---|
| Severity | MEDIUM for the paranoid restore, LOW for `net.fake-ip` |
| Threat model | Placed outside on 30 November 2026. The pull request of this audit for the dom0 fix is tagged `[sec:low]`. No maintainer has classified it yet. |
| Shown by | Live on Qubes OS 4.3.2, on bare metal and in a virtual machine, before and after the fixes. `net.fake-ip`: source reading. |
| Upstream | Two issues and four pull requests, all open. See [Upstream items](#upstream-items). |
| Fix | Patches in this repository, see [Fix](#fix) |
| Workaround | [WORKAROUNDS.md, section 3][wa3] |

## What breaks

### A paranoid restore keeps some settings

Both reviewers confirmed that a paranoid restore keeps some settings and the `backup-restore-mgmt` tag. Outside a running restore, the leftover Admin API rights reach only `admin.vm.List` and `admin.vm.Create.*`. While a restore runs, they also cover the qubes being restored ([proof][proof-tags]). MEDIUM is the highest rating a reviewer gave it.

### `net.fake-ip` values are not validated

dom0 does not validate `net.fake-ip` values, but they reach only that qube's own network rules. No security impact was shown, and the rating is LOW. Item 4 of [WORKAROUNDS.md, section 3][wa3] checks your own dom0 without changing anything. To see the missing validation, use a throwaway test qube as `<qube>`: in dom0, `qvm-features <qube> net.fake-ip not-an-address` exits 0 and writes the bad value. `qvm-features -D <qube> net.fake-ip` removes it again.

## How it was shown

The second review pass rests on source reading by both reviewers. No live test of a paranoid restore was run in that pass: every model refused it.

Later runs were live, on Qubes OS 4.3.2.

On 12 December 2026, on bare metal, a qube tagged `backup-restore-mgmt` was backed up and then restored in paranoid mode with the stock client 4.3.36. The restored qube kept the tag and could then call `admin.vm.List`. With [qubes-core-admin-client#543][pr543] applied to that client, the tag was gone and the call was refused ([proof][proof543]).

On 14 December, in a Qubes OS 4.3.2 install in a virtual machine, the same kind of restore with the signed dom0 package 4.3.55-1 let the restored qube list all qubes and create one. With [qubes-core-admin#1032][pr1032], built on the 4.3 branch, dom0 refused the tag. That restore then stopped with exit 1, because the client doesn't skip the tag yet. An ordinary paranoid restore still completed ([proof][proof1032]).

Also on 14 December, on bare metal, a limited interface qube added `backup-restore-mgmt` to itself and to a qube being restored with the stock package. With the fix dom0 refused both, and with the fix removed again both worked ([proof][proof-tags]).

The restore-tag filtering was also verified live in [Trace 52][t52], and the duplicate-IP protection in [Trace 55][t55].

## Upstream items

All items in this table except `#1010` were open on 19 December 2026.

| Item | Upstream | Tag |
|---|---|---|
| A restored qube can keep the restore tag | Issue [#11358][i11358] | `sec:low` |
| Only dom0 may change the restore tags | PR [core-admin#1032][pr1032] | `sec:low` |
| The client removes restore-only tags from restored qubes | PR [core-admin-client#543][pr543] | `sec:low` |
| Protected tags on newly created qubes | PR [core-admin#1010][pr1010], closed on 16 December | `bug:low` |
| Two running qubes with one IP | Issue [#11365][i11365], PR [core-admin#1011][pr1011] | `bug:low` |

The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026. `#1010` would have broken paranoid restore if merged with `#1032` ([proof][proof-tags]). Its filter also dropped protected tags that dom0 had set, so this audit closed it ([closing comment][c1010]).

The `net.fake-ip` validation has no upstream issue or pull request of this audit.

## Related findings

### A restored `disp-mgmt-<target>` qube gets root in `<target>`

This is a separate security finding of 14 December 2026. A backup restored with `qvm-backup-restore --paranoid-mode` can carry a qube named `disp-mgmt-<target>`. The next `qubesctl` run for that target then gives the restored qube root in the target. It was shown live on a Qubes OS 4.3.2 install in a virtual machine, before and after the fix. The report is [qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412) and the fix is PR [qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50), both `[sec:mid]`. There is a [proof](../../proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md) and a self-check in [WORKAROUNDS.md §25.1](../WORKAROUNDS.md#251-qubesctl-and-a-restored-disp-mgmt-qube).

### A report that was closed as intended behavior

A second report of 14 December 2026 said that a crafted backup can point a restored qube's `default_dispvm` at an existing disposable template ([qubes-issues#11414](https://github.com/QubesOS/qubes-issues/issues/11414)). A maintainer answered: "I'd say currently it works as intended." The issue and its pull request were closed the same day, so this audit does not count it as a finding.

### The retracted escalation

The earlier third-pass escalation, [`RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`](../retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md), was retracted from the QSB folder on 2 December 2026. In [Trace 14](../../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt), `backup-restore-mgmt` and `tag-created-vm-with` were staged by hand on the qube "untrusted". dom0 also deleted `backup-restore-in-progress` by hand ([bounded note](../../verification/maintainer-triage/11317-bounded-restore-observation.md)).

Three narrower defense-in-depth bugs remain open upstream as non-QSB issues in `qubes-core-admin` and `qubes-core-admin-client`: the protected-tag bypass on newly created qubes, the restore-tag filtering and the duplicate-IP firewall protection. They are the last three rows of the table above. On #11365 a maintainer answered that a clone keeping a manually set IP is expected, and that two qubes may share one as long as they don't run at the same time ([answer][c11365]). Its pull request, #1011, refuses only two running qubes with one IP. The `net.fake-ip` validation omission remains valid too.

## Fix

Commit 4 of the 4 in [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) lets only dom0 set or remove `backup-restore-*` tags, and commit 3 makes the `net.fake-*` validators run. Commit 13 of [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch) rejects a mapped address that is not IPv4. The third patch is [`patches/qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch). All were rebuilt or repaired and re-tested in the second review pass.

Newer verified patches replace parts of them.

The `net.fake-*`/`ipv6` handler commit became commit 2/2 of [`pass2-unified/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch). It was reworked so it does not duplicate the `net.fake-ip` handler of the [verified duplicate-IP patch](../../patches/verified/core-python/11317c-qubes-core-admin-duplicate-ip-firewall-main.patch).

The `backup-restore-*` tag commit became a [separate verified patch](../../patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch). Upstream, this audit split that work into two pull requests: #1032 lets only dom0 change the `backup-restore-*` tags, and #1010 skips protected tags in `tag-created-vm-with`.

The `vif-route-qubes` IPv4 check became commit 12/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch), with an identical `git patch-id`.

The restore-tag stripping in `qubes-core-admin-client.patch` is probably superseded by the [verified paranoid-restore patch](../../patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-main.patch). The two are not identical, and the overlap was not checked. Upstream, the client side is pull request #543, which drops the restore-only tags.

## Workaround

[WORKAROUNDS.md, section 3][wa3] has the checks for leftover restore tags and duplicate IP addresses and a policy workaround that needs no package rebuild.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether a qube could take over the instruction pointer (`RIP`) of a program in this code, or make it run a command. No tested case did either, before or after the fix (`PC_CONTROLLED = 0` observed). That code is Python 3 logic with XML and tag state, and on the tested Python and shell paths it does no native memory writes. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers the Python code of `qubesd` and the disposable-firewall, backup-restore, memory-manager and app-icon code, which several pages share.

`py_ast_boundary_check.py` scanned all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC). It found `0` `ctypes` pointer writes and `0` `eval`/`exec`/`compile`. It also found `0` `pickle`/`marshal` and `0` guest-interpolated `shell=True` calls.

In the mechanism checks `M10`/`M11` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), no tested template input executed code with Jinja2 `autoescape=True` (SSTI), and `lxml` rejected the tested external entities (`XXE`). In those tests `appicons_create` also rejected `.bashrc` and `/proc/self/mem` symlinks.

All `13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0`, before and after the fix.

The proof index files this result as Class A2 (memory-safe Python 3, Admin API and Pillow PNG logic): `PC_CONTROLLED = 0` on tested paths and `0` command executions, both before and after the fix.

The proof is [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The second review pass moved this page out of the Qubes threat-model folder. The first pass had rated the chain CRITICAL. That rating is withdrawn. |
| 2 December 2026 | The third-pass escalation was retracted from the QSB folder. |
| 14 December 2026 | The page still said that the leftover tag was not shown on a live system. The bare-metal run of 14 December showed a qube other than dom0 setting it, in the limited interface-qube setup. The separate `disp-mgmt` finding was added. |
| 15 December 2026 | The page said that the paranoid-restore path was not run end to end. Two live runs had done that: on bare metal on 12 December (client pull request #543) and in a virtual machine on 14 December (pull request #1032). The workaround is no longer called hardening against an attack that was not shown. |

## Review records

<details>
<summary>Second-pass ratings (ledger rows and who rated what)</summary>

The decisions and the evidence for each claim are in the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md), rows XSW-01 (paranoid restore) and XSW-02 (`net.fake-ip`).

XSW-01: both reviewers downgraded it (Gemini to MEDIUM). XSW-02: the Claude reviewer confirmed the missing validation, and Gemini placed it outside the threat model as LOW. The ledger moved both out of the threat-model folder. It records that the Claude side of both rows was done by Claude Opus 5.5, after Claude Fable 5.2 refused.

</details>

## First-pass text, superseded, kept for the record

<details>
<summary>The advisory as first published, before the second review pass. Its ratings, threat-model placement, proof claims and patch descriptions are out of date. Where it disagrees with the page above, the page above is correct.</summary>

### First-pass title: Paranoid Backup Restore Privilege Persistence & `net.fake-ip` `sys-firewall` `nftables` Injection

| | |
|---|---|
| **Severity** | **CRITICAL** (chain) / **HIGH** (each bug independently) |
| **Qubes Threat-Model Scope** | **In Qubes Threat Model** (`--paranoid-mode` explicitly isolates untrusted backups; `sys-firewall` enforces inter-qube network isolation) |
| **How It Was Proven** | **Live-verified on fully updated Qubes OS 4.3.2 (`latest + security-testing`) `dom0`** + source trace across 4 repositories + behavioral `pytest` regression tests (`3/3 PASS`) |
| **Interacting Packages** | `qubes-core-admin`, `qubes-core-admin-client`, `qubes-core-agent-linux` |
| **Verified Fix** | [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch), [`patches/qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch), [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch) |

### Plain-English summary

Two cross-package defects combine to break Qubes OS's `--paranoid-mode` untrusted-backup isolation and allow arbitrary `nftables` ruleset injection inside `sys-firewall`:

1. **Paranoid backup restore lets an untrusted backup create hidden, auto-starting qubes that keep `backup-restore-mgmt` `dom0` Admin API privileges forever (`XSW-01`):**
   When you restore an untrusted backup with `qvm-backup-restore --paranoid-mode`, Qubes runs the restore inside a throwaway Disposable VM tagged `@tag:backup-restore-mgmt`. Live `/etc/qubes/policy.d/85-admin-backup-restore.policy:15-18` grants that untrusted Disposable VM unrestricted `admin.vm.tag.Set *`, `admin.vm.property.Set *`, and `admin.vm.feature.Set *` on every restored qube. When restore finishes, `qubesadmin/backup/dispvm.py:254-271` removes `backup-restore-mgmt` **only from the Disposable VM**, never from the newly restored qubes. A malicious backup can tag a restored qube with `backup-restore-mgmt` (plus `anon-gateway` or any policy tag), hide it with `internal=1`, enable `autostart=True`, and set `virt_mode=pv` + `kernel=""`. On reboot, that hidden qube starts automatically and permanently holds `dom0` Admin API privileges (`admin.vm.Create.*`, `admin.vm.property.Set`, `admin.vm.feature.Set`, `admin.vm.volume.Import`, `qubes.RestoreById`).

2. **Dead IPv4 validation handlers in `qubes-core-admin` let unvalidated `net.fake-ip` values inject `nftables` rules into `sys-firewall` (`XSW-02`):**
   `qubes-core-admin/qubes/vm/mix/net.py:689-735` registers five handlers under `"feature-pre-set:net.fake-ip"`, `"feature-pre-set:net.fake-gateway"`, `"feature-pre-set:net.fake-netmask"`, `"feature-set:net.fake-ip"`, and `"feature-set:ipv6"`. However, `qubes/features.py:71,87` fires `"domain-feature-pre-set:*"` and `"domain-feature-set:*"` (with `feature=`, `value=`, not `name=`, `newvalue=`). All five handlers are completely dead code. Any caller with `admin.vm.feature.Set` (including a `--paranoid-mode` restore VM) can write arbitrary strings into `net.fake-ip`, which `dom0` copies to `sys-firewall`'s QubesDB (`/mapped-ip/<ip>/visible-ip`) and `vif-route-qubes` -> `vif-qubes-nat.sh:77` interpolates **unquoted** inside `netns nft "table netdev antispoof { ... ip saddr $appvm_ip ... }"`.

### Live Qubes OS 4.3.2 (`latest + security-testing`) Verification

Confirmed directly on the running Qubes OS 4.3.2 `dom0` lab (2026-11-30):

```text
# 1. Live dom0 policy grants unrestricted tag/feature/property Set to paranoid restore DispVM:
$ nl -ba /etc/qubes/policy.d/85-admin-backup-restore.policy | sed -n '15,18p'
    15  admin.vm.feature.Set            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
    16  admin.vm.firewall.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
    17  admin.vm.property.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
    18  admin.vm.tag.Set                *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0

# 2. Live dom0 accepts an arbitrary nftables injection payload in net.fake-ip with zero error:
$ qvm-features vault net.fake-ip '10.0.0.1 accept; } #' && echo ACCEPTED_PAYLOAD=$(qvm-features vault net.fake-ip)
ACCEPTED_PAYLOAD=10.0.0.1 accept; } #
$ qvm-features -D vault net.fake-ip
```

### Am I affected? (Safe `dom0` self-check)

```bash
# Check 1: Are any restored qubes unexpectedly carrying backup-restore-mgmt or invalid net.fake-ip?
qvm-ls --tags | grep -E 'backup-restore-mgmt|backup-restore-storage'
qvm-ls --raw-list | while read -r vm; do
  val=$(qvm-features "$vm" net.fake-ip 2>/dev/null || true)
  [ -n "$val" ] && echo "$vm: net.fake-ip=$val"
done

# Check 2: Does your dom0 net.py have the dead event handler name?
grep -n 'feature-pre-set:net.fake-ip' /usr/lib/python3.*/site-packages/qubes/vm/mix/net.py
```

If Check 2 prints `@qubes.events.handler("feature-pre-set:net.fake-ip")` (without `domain-`), your system is affected.

### Immediate Workaround & Fix

See [Workaround #3 in `advisories/WORKAROUNDS.md`](../WORKAROUNDS.md#3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01) for the drop-in `/etc/qubes/policy.d/30-hardened-backup-restore.policy` rule set you can deploy today without patching RPMs.

Permanent fixes in this repository:
- [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch): Denies privileged tags (`backup-restore-*`, `anon-gateway`, `whonix-updatevm`), sensitive features (`internal`, `whonix-*`, `net.fake-*`), and dangerous properties (`autostart`, `virt_mode`, `kernel`, `provides_network`) in `85-admin-backup-restore.policy`, and fixes all 5 dead handlers in `qubes/vm/mix/net.py` to `domain-feature-pre-set:*` / `domain-feature-set:*` with strict `ipaddress.IPv4Address` validation.
- [`patches/qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch): Strips `backup-restore-mgmt` and `backup-restore-storage` from restored qubes in `qubesadmin/backup/dispvm.py:finalize_tags()`.
- [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch): Validates `appvm_ip` and `appvm_gw_ip` against a strict IPv4 regex in `network/vif-route-qubes` before sourcing `vif-qubes-nat.sh`.

</details>

[wa3]: ../WORKAROUNDS.md#3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01
[proof-tags]: ../../proofs/QubesOS__qubes-core-admin__protect-backup-restore-tags/README.md
[proof543]: ../../proofs/QubesOS__qubes-core-admin-client__543/README.md
[proof1032]: ../../proofs/QubesOS__qubes-core-admin__1032-r2/README.md
[c11365]: https://github.com/QubesOS/qubes-issues/issues/11365#issuecomment-7621362182
[t52]: ../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt
[t55]: ../../traces/55-live-dom0-11365-clone-safe-duplicate-ip-firewall-guard.txt
[pr1032]: https://github.com/QubesOS/qubes-core-admin/pull/1032
[pr1010]: https://github.com/QubesOS/qubes-core-admin/pull/1010
[c1010]: https://github.com/QubesOS/qubes-core-admin/pull/1010#issuecomment-7767313801
[i11358]: https://github.com/QubesOS/qubes-issues/issues/11358
[pr543]: https://github.com/QubesOS/qubes-core-admin-client/pull/543
[i11365]: https://github.com/QubesOS/qubes-issues/issues/11365
[pr1011]: https://github.com/QubesOS/qubes-core-admin/pull/1011

Models used: review by Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
