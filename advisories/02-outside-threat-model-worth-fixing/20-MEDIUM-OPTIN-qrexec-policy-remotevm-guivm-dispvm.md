# <a name="opt-in-remotevm-and-custom-dispvm-qrexec-policy-bypasses-plus-h02-02-intended-behaviour-and-h02-05-retraction"></a>qrexec policy: a call can reach another RemoteVM than the one approved, plus `@dispvm` rule bugs

A qrexec call to a RemoteVM can go to a different RemoteVM than the one the user picked in the dom0 prompt. A default installation has no RemoteVM and is not affected. If you use RemoteVMs, add the `deny` rules under [Immediate workaround](#immediate-workaround) until the fix is installed.

One item on this page is a security problem. A compromised qube that may reach a RemoteVM through an `ask` rule or an `allow target=` redirect can name another RemoteVM behind the same relay qube, and the call goes there. This needs a RemoteVM setup made by hand in which one relay qube serves two or more RemoteVMs, and in which the other system accepts the caller for more than one of them. It was shown on 13 December 2026 on live Qubes OS 4.3.2 installs in virtual machines with the official packages, on one system and across two. The page is in this folder because nothing on it can be reached on a default installation.

The other items are not security vulnerabilities under the Qubes threat model. They need a RemoteVM setup, custom policy rules that an administrator wrote in a form the policy engine does not honor, or a choice the user makes in the dom0 prompt. No shipped policy uses those forms. They are still worth fixing because a deny rule that is skipped without a message misleads the person who wrote it.

| Status | 20 December 2026 |
|---|---|
| Severity | The pull request of this audit for the RemoteVM item is tagged `[sec:mid]`. The live record of 13 December had proposed `[sec:low]`. The other confirmed bugs are LOW, with no security impact shown. |
| Threat model | One item breaks a boundary, in opt-in RemoteVM setups only. The others show no security impact. |
| Shown by | Live runs on Qubes OS 4.3.2 with the official packages on 13 December 2026 |
| Upstream | The RemoteVM fix [qubes-core-qrexec#263][pr263] is open. On 20 December 2026 marmarek requested changes and the audit replied. |
| Fix | That pull request. One more patch in this repository is not sent. |
| Workaround | Explicit `deny` rules for each RemoteVM, [WORKAROUNDS.md, section 25.4][wa254] |

## <a name="am-i-affected-safe-dom0-self-check"></a>Am I affected?

Both checks are safe to run in dom0:

```bash
# 1. Check whether you use opt-in RemoteVMs (H02-01) or non-dom0 GuiVMs (H02-02, intended behaviour; review your ask rules):
qvm-ls -O NAME,CLASS,GUIVM | grep -Ev '^(NAME|dom0)\b.*dom0$'

# 2. Check whether any custom policy uses @dispvm: as a source (H02-03) or @dispvm:/dom0/@adminvm deny rules (H02-04):
grep -rnE '@dispvm:|@adminvm' /etc/qubes/policy.d/ | grep -E '\bdeny\b|^\S+\s+\S+\s+@dispvm:'
```

The filter of the first command kept all 28 lines on a Qubes OS 4.3.2 test system, so read its columns instead of relying on the filter. The RemoteVM item applies only if a row has the class `RemoteVM`. An interface qube is in use only if the `GUIVM` column shows a qube other than dom0, and not `-`. To check for RemoteVMs alone, run `qvm-ls --raw-data --fields NAME,CLASS | grep RemoteVM`, as in [WORKAROUNDS.md, section 25.4][wa254]. No output means no RemoteVM exists and the RemoteVM item doesn't apply.

The second command prints policy lines with `@dispvm:` or `@adminvm` in a deny rule. It also prints lines that use `@dispvm:` as a source. Only lines that you or a guide added matter for the `@dispvm` items. The search misses `deny` rules that name `dom0` itself as the target, so check those separately.

## Plain-English summary

qrexec is how qubes call services in each other, under policy rules kept in dom0. The bugs below are in how `qubes-core-qrexec` evaluates and carries out those rules. They affect the opt-in `RemoteVM` feature and custom deny rules written by the administrator.

The four bugs below were confirmed in the installed `qubes-core-qrexec-dom0-4.3.15`, which comes with `qubes-core-dom0-4.3.53`. They were also confirmed in upstream `qubes-core-qrexec` at the audited commit `662cbf08f743`. The interface-qube item is intended behavior. None of them can be reached on an unmodified default Qubes OS 4.3.2 install.

### A RemoteVM call goes to the qube the caller named

When a call ends up at a RemoteVM, dom0 tells the relay qube which qube to reach. It passes the target the caller asked for, not the one the policy resolved. After an `ask` prompt or an `allow target=` redirect the two can differ.

Take a qube that calls `qubes.OpenInVM` or `qubes.Filecopy`. Its intended target is `remote-vault`. Under an `ask` rule the dom0 confirmation prompt lists the allowed targets without saying which one the caller asked for. The user may pick `remote-disposable` there. Under an `allow target=remote-disposable` rule the policy redirects the call instead. Either way the relayed service string still carries the untrusted target `remote-vault`.

This is the security item. A compromised qube that may reach one RemoteVM through the prompt or a redirect can name another RemoteVM behind the same relay qube, and the call goes there. The stock `ask` rules for `qubes.Filecopy`, `qubes.OpenInVM` and `qubes.OpenURL` are enough on the calling system. The other system still applies its own policy to the call.

### A dom0 service sees the relay qube as the caller

When a RemoteVM calls a service in dom0 through its relay qube, dom0 leaves out `policy_source=`. The dom0 service then runs as if the local relay qube had made the call.

No boundary break was found in the live run. By design the relay qube already speaks for the RemoteVMs behind it. This is a correctness bug.

### An interface qube is asked about every target the rule allows

This is intended behavior, not a bug. An opt-in interface qube (`GuiVM`, `sys-gui*`) is asked about every target the ask rule allows. That includes a `vault` that dom0 manages. The prompt is meant to list every target the policy allows.

To keep an interface qube from approving calls into qubes it does not manage, write a narrower rule such as `<service> * @tag:guivm-sys-gui @tag:guivm-sys-gui ask` instead of `@anyvm @anyvm ask`.

The upstream issue is [`QubesOS/qubes-issues#11367`](https://github.com/QubesOS/qubes-issues/issues/11367). marmarek [closed it as not planned](https://github.com/QubesOS/qubes-issues/issues/11367#issuecomment-7616750196) on 11 December 2026: "No, the prompt should include all targets that are allowed by the policy. [...] If you want limited set there, make the policy that allows only limited targets". He added a reason: "there are several use cases where you may want to allow just individual calls to specific qubes, not allowing such guivm to fully manage them."

This audit closed PR [`QubesOS/qubes-core-qrexec#260`](https://github.com/QubesOS/qubes-core-qrexec/pull/260) the same day. [`03-qubes-core-qrexec-guivm-ask-scope.diff`][guivmdiff] stays only as a record. Do not apply it.

### `@dispvm:` rules in the source column never match

The policy documentation and the Policy Editor GUI list `@dispvm:<template>` and `@dispvm:@tag:<tag>` as valid source-qube tokens. `qubes-policy-lint` accepts them without error. They never match any disposable. An administrator `deny` rule written with that syntax silently fails open. An `allow` rule written that way never applies, which is what the user report [qubes-issues#11017](https://github.com/QubesOS/qubes-issues/issues/11017) is about.

This was confirmed live. The maintainers decided in [qubes-issues#11017](https://github.com/QubesOS/qubes-issues/issues/11017) that `@dispvm` doesn't belong in the source column and that the fix is a warning. No shipped policy uses these tokens as a source.

### `@dispvm` targets in deny rules

A deny rule for `@dispvm:uuid:<uuid>` never matches a call to `@dispvm`. And when a deny rule sits above an `ask` rule, the `ask` prompt can still offer the denied disposable template or dom0 as a target.

The live check of 13 December 2026 confirmed the prompt case for two rule shapes: a deny for `@dispvm:<template>`, and a deny for dom0, each above an ask rule. For the third shape, a deny for `@dispvm` above `@anyvm ask`, it found no bug. A rule for `@dispvm` matches only a request for `@dispvm` ([record][live]).

In these prompt cases the calling qube can't pick the denied target itself. The user has to pick it in the dom0 prompt, so no attacker controls the outcome. The `@dispvm:uuid:` case needs no prompt. It needs a `deny` rule that names the disposable template by its UUID, and no tool writes such rules. With that rule, a call to `@dispvm` still ran in a new disposable in the live check of 13 December 2026 ([record][live]). The first prompt case is already being fixed upstream by another contributor in [`qubes-core-qrexec#250`](https://github.com/QubesOS/qubes-core-qrexec/pull/250), which is an open draft. The default `80-whonix.policy` is not affected.

## Who is affected

The RemoteVM target item affects only systems where RemoteVM was set up by hand. One relay qube must serve two or more RemoteVMs, and the other system must accept the caller for more than one of them. On the receiving system an `ask` rule does not work for a remote caller, which [qubes-issues#10913](https://github.com/QubesOS/qubes-issues/issues/10913) reports and which is open. So the prompt on the calling system is the only place where a person confirms such a call.

The interface-qube behavior needs an opt-in `GuiVM` other than dom0, such as `sys-gui*`. Meanwhile `vault` stays on dom0.

The caller-name item needs only a RemoteVM. The `@dispvm` items need custom administrator policy rules. The `@dispvm:` source tokens and a `deny` rule that names a disposable template by its UUID fail without any prompt. The two confirmed prompt cases need a deny rule for a named disposable template or for dom0, above an ask rule.

The affected package is `qubes-core-qrexec`. The audit read commit `662cbf08f743`, and the test system had `qubes-core-qrexec-dom0-4.3.15-1.fc41` installed.

## Immediate workaround

Until the fix is installed, add an explicit `deny` rule on the calling system for each RemoteVM a qube must not reach. Put it in a policy file that comes before the stock rules, for example `qubes.Filecopy * work other-remote deny` in `/etc/qubes/policy.d/30-user.policy`. A deny for the named target is honored. On the receiving system, allow each remote caller only for the qubes it may reach. Both were checked live ([record][live]), and [WORKAROUNDS.md, section 25.4][wa254] has the same steps.

## Fix and post-mitigation verification

The current fix is PR [`qubes-core-qrexec#263`][pr263], for the RemoteVM target item. It also fixes the user report [qubes-issues#10914](https://github.com/QubesOS/qubes-issues/issues/10914), where a call to a RemoteVM fails if the original target was `@default`.

On 20 December 2026 marmarek requested changes. On the changed line, he asked: "`self.target` as in the non-remote case?" ([review][review263])

The audit replied that day: the fix keeps the name because the relay finds a RemoteVM only by name ([reply][reply263]). After an `allow target=uuid:...` rule, `self.target` still holds the UUID, so the relay would refuse the call. Using `self.target` fails the PR's UUID redirect test.

The test ran before the fix, with it, and after reverting it, on one system and across two ([proof][proof263]). After it is installed, `rerun-kit/repro-run.sh` from the proof folder prints `RESULT: PASS`.

A [separate patch](../../proofs/advisory-20-remotevm-dispvm-live-verdicts/patches/remotevm-dom0-policy-source-main.patch) fixes the caller name that a dom0 service sees. It is not sent upstream, because nobody has reported the problem.

### The older combined patches

The older combined patches are superseded, and their `@dispvm:` source part is withdrawn. They are [`h02-qubes-core-qrexec-policy-main.patch`](../../patches/verified/core-python/h02-qubes-core-qrexec-policy-main.patch) for `main` and [`r43`](../../patches/verified/core-python/h02-qubes-core-qrexec-policy-r43.patch) for `release4.3`.

They are paired with a [verified `qubes-core-admin` patch](../../patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch), which adds the `SystemInfoCache` `DispVM.template` export and `uuid:` normalization ([index and logs](../../patches/verified/core-python/README.md)). They supersede the earlier [`07-qubes-core-qrexec-policy-fixes.patch`](../../patches/third-pass/07-qubes-core-qrexec-policy-fixes.patch).

<details>
<summary>What the older combined patches change</summary>

The patches change `self.target` resolution and add `policy_source=` for `dom0` in `AllowResolution.execute()`.

They add interface-qube target and icon filtering in `AgentAskResolution.execute()`. This part changes intended behavior. Leave it out.

They add `@dispvm:` source resolution / rejection.

They add `[8:]` prefix slicing in `DispVMTemplate.match()`.

They add per-rule `@dispvm`/`@adminvm` normalization inside `collect_targets_for_ask()`.

</details>

### <a name="verify-after-patching"></a>Verify the older combined patches

These commands check the older combined patches, not PR `#263`. Run `pytest -v reproducers/H02-01-to-04-qrexec-policy/test_h02_findings.py` and `python3 reproducers/H02-01-to-04-qrexec-policy/fuzz_policy_invariants.py`.

## How it was shown

On 13 December 2026 every remaining finding was run on the official `qubes-core-qrexec-4.3.15-1` on Qubes OS 4.3.2 installs in virtual machines ([record][live]).

Before that, the findings had been shown with the real `qubes-core-qrexec` policy parser, by independent re-derivation with negative controls. The folder [`reproducers/H02-01-to-04-qrexec-policy/`](../../reproducers/H02-01-to-04-qrexec-policy/) holds two tests. `test_h02_findings.py` reports `7/7 passed`. The other is the 936-case invariant fuzzer `fuzz_policy_invariants.py`. By its original criteria the fuzzer flagged 163 combinations as deny bypasses, across 4 root causes. The live check later found no bug in one of the shapes.

The code was also compared line by line with the live dom0 package `qubes-core-qrexec-dom0-4.3.15` and with `/etc/qubes/policy.d/*`.

On 11 December 2026 the interface-qube behavior was observed on bare-metal Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1.fc41`, [`Trace 59`][t59]). The observation covers the `ask` target and `icons` scope. It applies to both `sys-gui` and `sys-gui-gpu`. The change of the closed PR was tested there too.

## Technical details

The four folds below give the code paths, the root cause and the test runs for each item.

<a name="1-remotevm-target-substitution--missing-policy_source-h02-01"></a>
<details>
<summary>RemoteVM: target substitution and the missing <code>policy_source=</code></summary>

The code paths are `qubes-core-qrexec/qrexec/policy/parser.py:795-805, 849-858`, `daemon/qrexec-daemon.c:1207-1255`, `agent/qrexec-client-vm.c:110, 266-267` and `qrexec/tools/qrexec_policy_exec.py:94-101`. They were verified identical in live `4.3.15`.

The target override is at `parser.py:849`. `AllowResolution.execute()` computes `service = f"{transport_rpc}+{request.target}+{request.service}{request.argument}"`. It uses the caller-controlled `request.target` instead of `uuid_to_name(domains, self.target)`.

In an independent parser run, `AskResolution.handle_user_response(True, 'remote-disposable').execute()` returned `service=qubesair.SSHProxy+remote-vault+qubes.OpenInVM+` with `target=relay-vm`. A policy rule `allow target=remote-disposable` produced the same bypass.

The dom0 attribution confusion is at `parser.py:795-805`. The `is_dom0(target)` branch returns without appending `policy_source={request.source}`, unlike lines `820-821`, `860-861`, `873-874`. `qrexec-daemon.c:1221-1225` therefore sets `source_domain = remote_domain_name`, which is the `relayvm`.

A negative control confirmed that an explicit `remote-vault dom0 deny` still raises `AccessDenied`. A `relayvm` can only impersonate RemoteVMs whose `relayvm` property points to it.

</details>

<a name="2-opt-in-guivm-policyask-scope-h02-02-not-a-bug-intended-behaviour"></a>
<details>
<summary>Interface qube: <code>policy.Ask</code> scope, intended behavior</summary>

The trace and test below are kept as an observation of how the policy works, not as a bug.

The code paths are `qrexec/tools/qrexec_policy_exec.py:61-117`, `qrexec/tools/qrexec_policy_daemon.py:247-260` and `qrexec/policy/parser.py:939-944`. They were verified identical in live `4.3.15`.

`policy.EvalGUI` enforces `'guivm-' + remote_domain` on both source and intended target. `AgentAskResolution.execute()` looks up only `guivm = domains[self.request.source]['guivm']`, populates `params['icons']` from every domain in `system_info['domains']`, and sends unfiltered `targets_for_ask`. `handle_user_response()` checks only membership in that unfiltered list and proceeds to `execute()` with no second policy pass.

So `policy.Ask` goes solely to the interface qube of the source qube, with an unfiltered `targets_for_ask` list that includes the `dom0`-managed `vault`. Its `icons` map lists every qube in `system_info`, including hidden `internal=1` preloaded disposables. By design the interface qube answers the prompt. It can answer `allow:vault`, and an `@anyvm @anyvm ask` service then runs inside `vault` without a prompt in `dom0`.

`test_h02_02_guivm_unilateral_ask_approval_into_dom0_vault_and_vm_leak` confirmed this. `handle_request(source='untrusted', intended_target='vault', service_and_arg='qubes.OpenInVM+')` invoked `policy.Ask` on `sys-gui`, exposed `vault` and `disp-preload-hidden` in `params['icons']`, and returned `result=allow\ntarget=vault` with zero call to `dom0`.

On 11 December 2026 this was observed live on bare-metal Qubes OS 4.3.2 with stock `4.3.15-1.fc41` ([`Trace 59`][t59]): the interface qube approved the call into the `dom0`-managed `vault` on its own. The run also confirmed that [`03-qubes-core-qrexec-guivm-ask-scope.diff`][guivmdiff] refuses the call in both `sys-gui-gpu` and `sys-gui` layouts. That diff is PR [`qubes-core-qrexec#260`](https://github.com/QubesOS/qubes-core-qrexec/pull/260), with `422` `pytest` tests and `pylint 10.00/10`.

</details>

<a name="3-dispvmtemplate-and-dispvmtagtag-source-tokens-silently-fail-open-h02-03"></a>
<details>
<summary><code>@dispvm:&lt;template&gt;</code> and <code>@dispvm:@tag:&lt;tag&gt;</code> source tokens</summary>

The code paths are `qrexec/policy/parser.py:628-654, 675-702, 1601` and `doc/multifile-policy.markdown:43-44`.

Both `DispVMTemplate.match()` (line `651`) and `DispVMTag.match()` (line `690`) return `False` when `not isinstance(other, DispVMTemplate)`. That is the case for plain-string source names (`disp1234`, `sys-usb`). `Rule.is_match_but_target()` passes plain string `request.source` (e.g. `'disp1234'`), and `system_info` does not even include the template of a DispVM.

`qubes-policy-lint` accepted `@dispvm:default-dvm` and `@dispvm:@tag:untrusted-dvm-tag` source deny rules with 0 errors. Yet `Policy.evaluate()` allowed `disp1234` through to fallback `allow`. As a negative control, a literal `disp1234` source deny raised `AccessDenied`.

</details>

<a name="4-dispvmuuid-prefix-bug--late-normalization-in-collect_targets_for_ask-h02-04"></a>
<details>
<summary><code>@dispvm:uuid:</code> prefix and late normalization in <code>collect_targets_for_ask()</code></summary>

The code paths are `qrexec/policy/parser.py:646-650, 1880-1918`. They were verified identical in live `4.3.15`. There are two root causes.

The first is a missing `[8:]` prefix slice in `DispVMTemplate.match()` (`parser.py:646-650`). When matching against `@dispvm`, `match_strings(system_info['domains'], self, other_template)` passes strings **with** the `@dispvm:` prefix still attached, unlike line `653`, which slices `[8:]`. Because `'@dispvm:uuid:<uuid>'` does not start with `'uuid:'`, `match_strings()` falls back to literal string comparison and returns `False`. That bypasses `@dispvm:uuid:<uuid> deny` on a direct `@dispvm` call.

The verifier corrected the scope: bare `work @dispvm deny` DOES block a direct `@dispvm` invocation. The direct zero-interaction bypass applies specifically to `@dispvm:uuid:<uuid>` denies.

The second is in `AbstractPolicy.collect_targets_for_ask()` (`parser.py:1880-1918`). The `@dispvm -> @dispvm:<default_dispvm>` and `@adminvm -> dom0` normalization happens **after** the reversed-rules `difference_update()` loop.

Consequently `work @dispvm:default-dvm deny` leaves `@dispvm`, which later expands back to `@dispvm:default-dvm`. `work @dispvm deny` leaves `@dispvm:default-dvm`. And `work dom0 deny` above `@anyvm @adminvm ask` (or `work @adminvm deny` above `@anyvm * ask`) leaves `dom0` in `targets_for_ask`.

All four shapes were independently re-derived against the real parser and flagged by `fuzz_policy_invariants.py` under its original criteria. Of 936 combinations it flagged 163 as deny bypasses before the fix, and 0 with the older combined patches. Default `80-whonix.policy` (`@tag:anon-vm @anyvm deny`) expands both forms and is NOT bypassed.

The live check of 13 December 2026 confirmed the `@dispvm:default-dvm` and `dom0` shapes. It classified the `work @dispvm deny` shape as not a bug, because a rule for `@dispvm` matches only a request for `@dispvm` ([record][live]).

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of a program, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The fold lists the components it covered. Findings in other components were not part of it. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`).

`py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC). It found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite `M9`/`M10` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect. Neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs.

`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class A2. It counts `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts and `0` dynamic-code sinks across 249 Python files / 91,373 LOC, with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 11 December 2026 | The interface-qube prompt item was closed upstream as intended behavior. |
| 12 December 2026 | The severity was re-checked after that and stayed MEDIUM for an opt-in page. |
| 13 December 2026 | Live verdicts replaced the earlier severities. Only the RemoteVM target item is a security problem. |
| 13 December 2026 | The claim that a compromised relay qube can bypass `relay-vm dom0 deny` for the RemoteVMs it relays is withdrawn. |
| 13 December 2026 | The `@dispvm:` source part of the older combined patches is withdrawn. |
| 15 December 2026 | The page did not yet say that the live check of 13 December found no bug in one of the three prompt shapes, a deny for `@dispvm` above `@anyvm ask`. It now does. The self-check text now says how to read the output of the first command, which lists every qube. |
| 15 December 2026 | The page said that the bugs are in upstream `origin/HEAD`. That was the audited commit. The live result of the direct `@dispvm:uuid:` case was added. |

Before the live verdicts this page rated the findings **MEDIUM** overall, and **HIGH** inside opt-in RemoteVM deployments for the RemoteVM item. The re-check of 12 December 2026 described the remaining findings as fail-open policy bugs in opt-in RemoteVM setups or in custom administrator deny rules. They had been shown with the real policy parser in unit tests and a fuzzer, not live, which still fit MEDIUM for an opt-in page.

An earlier version of this page said that the live end-to-end `RemoteVM` case remained unit-test verified. The live runs of 13 December replaced that.

### <a name="explicit-retraction-h02-05-mid-paranoid-restore-30s-auto-boot-via-preload-dispvm-max--refuted"></a>Retracted: a preloaded disposable starting during a paranoid-mode restore

The hunter report originally proposed a `HIGH` finding for the default install. It claimed that setting `preload-dispvm-max=1` on a restored qube during `qvm-backup-restore --paranoid-mode` immediately boots a hidden networked disposable **during** the restore window, breaking the paranoid-mode airgap. The claim spoke of an automatic boot within 30 seconds.

The verifier disproved this live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53`) in three steps.

1. Baseline control: creating a halted disposable template (`template_for_dispvms=True`) and setting `preload-dispvm-max=1` caused `qubesd` to create and start a disposable within ~8 seconds.
2. Decisive live disproof: adding the tag `backup-restore-in-progress` and re-setting `preload-dispvm-max=1` caused `qubesd` to log the two lines below. Every qube created during `--paranoid-mode` carries that tag via `tag-created-vm-with`.
   ```text
   vm.disp2859: Starting qube disp2859
   ERROR: vm.disp2859: Start failed: Restore of this domain in progress, cannot start
   ```
3. Why containment held mid-restore: `DispVM.__init__` at `qubes/vm/dispvm.py:390-421` copies template tags with `self.tags.update(template.tags)`, so the preloaded `dispXXXX` inherits `backup-restore-in-progress`. `BackupRestoreExtension.on_domain_pre_start()` at `qubes/ext/backup_restore.py:27-38` blocks starting any domain with that tag.

The claim is therefore **RETRACTED** as a mid-restore paranoid-mode airgap escape.

One part does remain real and was verified separately. `preload-dispvm-max` and `autostart` are NOT stripped when `finalize_tags()` removes `backup-restore-in-progress`. Hidden preloaded disposables then boot automatically **immediately during non-paranoid restore**, or **after paranoid restore** on suspend/resume, `qubesd` restart, or property changes. See [`RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`](../retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md).

## Review records

<details>
<summary>The third-pass findings, their verifier verdict and the earlier ratings (links)</summary>

The finding IDs in the third-pass ledger are `H02-01` to `H02-05`. `H02-01` is the RemoteVM item: part A is the target substitution and part B the missing `policy_source=`. `H02-02` is the interface-qube prompt. `H02-03` is the `@dispvm:` source item, and `H02-04` the `@dispvm` deny rule item. `H02-05` is the retracted claim.

The earlier ratings were **HIGH** in opt-in RemoteVM setups for `H02-01` and **MEDIUM** for its Part B, **MEDIUM** for `H02-03` and **MEDIUM** for `H02-04`.

The hunter report is [`h02-qrexec-policy`](../../verification/adversarial-review/third-pass/h02-qrexec-policy-result.json). The verifier from the opposite model family is [`v02-qrexec-policy`](../../verification/adversarial-review/third-pass/v02-qrexec-policy-verdict.json): `4 CONFIRMED_NON_QSB`, `1 REFUTED`. It confirmed all four surviving bugs as `CONFIRMED_NON_QSB` and **refuted `H02-05` live**. The part of that claim that remains real was verified by `v05b-backup-restore`.

The records name the pairing of model families for the third pass, not the model of each step.

</details>

[pr263]: https://github.com/QubesOS/qubes-core-qrexec/pull/263
[review263]: https://github.com/QubesOS/qubes-core-qrexec/pull/263#discussion_r4993427594
[reply263]: https://github.com/QubesOS/qubes-core-qrexec/pull/263#discussion_r4994996191
[live]: ../../proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md
[proof263]: ../../proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md
[t59]: ../../traces/59-baremetal-track04-gui-mfndump-and-sysgui-h02.txt
[guivmdiff]: ../../patches/verified/baremetal-and-community-20261211/03-qubes-core-qrexec-guivm-ask-scope.diff
[wa254]: ../WORKAROUNDS.md#254-remotevm-calls-sent-to-another-remotevm

Models used: finding and verification by Claude Fable 5.2 or Claude Opus 5.5 paired with Gemini 4 Carbon or Gemini 4 Neon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
