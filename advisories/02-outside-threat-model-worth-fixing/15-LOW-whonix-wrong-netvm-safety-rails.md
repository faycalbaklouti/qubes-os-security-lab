# Whonix: safety rails against connecting an anonymous qube to the wrong network

Qubes OS lets the dom0 user connect a Whonix workstation qube to a net qube whose chain of net qubes does not reach a Whonix gateway. Its traffic can then bypass Tor and leave with your real address. To check your qubes now, run the command in the [Am I affected?](#am-i-affected) section.

These bugs are not security vulnerabilities under the Qubes threat model, because no attacker can trigger them. Every case starts with the dom0 user choosing a wrong setting. They are still worth fixing because the mistake is easy to make and can expose your real address.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW, hardening |
| Threat model | Outside. Nothing here can be triggered by an attacker. |
| Shown by | 4 unit tests of the first version, failing before the fix and passing after, with stand-in objects instead of a running Qubes OS system. The current 4 commits pass `pytest` on `main` and `release4.3`. Not reproduced on a live Qubes OS system. |
| Upstream | Not sent |
| Fix | One patch in this repository. It makes these mistakes harder to make. |

## Plain-English summary

A Whonix workstation qube is only anonymous while its network goes through a Whonix gateway. Qubes OS does not stop you from pointing it at `sys-firewall` instead. If you do, its traffic no longer goes through Tor. That is a user mistake, not a vulnerability, but it is an easy and costly one, so guard rails are worth having.

## Am I affected?

In dom0, list the qubes tagged `anon-vm` with their net qubes:

```bash
qvm-ls --tags anon-vm --fields NAME,NETVM
```

The command was run on a Qubes OS 4.3.2 system on 15 December 2026, and it lists each qube tagged `anon-vm` with its net qube. A Whonix workstation that you set up by hand can lack the tag (see below), so check such qubes separately. For each workstation, follow the chain of net qubes from the one shown: a Whonix gateway (by default `sys-whonix`) or `-` for no network is fine. The qube is anonymous only if the chain of net qubes reaches a Whonix gateway, for example through a VPN qube whose net qube is `sys-whonix`. A chain that does not reach one, such as `sys-firewall`, means that qube is not anonymous. Fix it with `qvm-prefs <qube> netvm sys-whonix`.

## What goes wrong

### <a name="dom0-accepts-a-non-whonix-network-qube-for-a-whonix-workstation"></a>dom0 accepts a non-Whonix net qube for a Whonix workstation

dom0 lets you set the net qube of a Whonix workstation to a non-Whonix qube, or reset it to the system default. This needs the trusted dom0 user to do it. There is no attacker path. It is hardening.

### A disposable opened from an anonymous qube may not be anonymous

Opening a link or file from an anonymous qube in a disposable can offer a non-anonymous disposable as the default choice. This needs the default disposable template to have been changed in dom0, and the user to accept the prompt. Rating: LOW.

### Whonix tags are not applied when a feature is set by hand

This happens when the feature is set with `qvm-features`. It is real, but only on that manual path, and only until `qubesd` restarts. Rating: LOW.

### A gateway role inherited from the template is not recognized

A gateway that inherits its Whonix role from its template is not recognized as a gateway, so new workstations use the default gateway instead. This is real. Traffic still goes through Tor either way.

### <a name="the-whonix-gateway-firewall-fails-open"></a>When the Whonix gateway firewall can fail open

The review downgraded this claim. If the firewall fails to load, the gateway installs a drop-everything rule. The gateway is open only if `nft` itself fails or the unit is masked. This part belongs to the Whonix project and has no patch here.

## Fix and how it was tested

[`patches/qubes-core-admin-addon-whonix.patch`](../../patches/qubes-core-admin-addon-whonix.patch) has 4 commits, from `af9bb85` to `c988068`, which touch 4 files. Commit 1, `af9bb85`, makes the four changes of this page. Commits 2 to 4 are the Whonix and Kicksecure fixes of [page 03](03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md#whonix-and-kicksecure-tags).

Commit 1 refuses a net qube for a Whonix workstation, and refuses to start the workstation, unless that net qube is a Whonix gateway or its own chain of net qubes reaches one. A VPN qube in front of `sys-whonix` is therefore accepted, and the qube feature `whonix-allow-clearnet-netvm=1` turns the check off. The commit also restricts the disposable rule in `80-whonix.policy` to anonymous disposables. It applies the Whonix tags when the feature is set by hand, and it recognizes a gateway role inherited from the template.

For the first version, the single commit `3bde673`, 4 unit tests fail before the patch and pass after. The first review ran them again and confirmed that. It also checked the policy change against the real policy engine. It noted that the tests call the handlers directly with stand-in objects, and that one of them only searches the policy text.

### Verified successors

The same 4 commits, with an identical `git patch-id`, are verified with strict `git am` on `main` and `release4.3`. They are [`pass2-unified/qubes-core-admin-addon-whonix-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-addon-whonix-r43.patch). `pylint` gives 0 warnings, and `pytest` passes 10/10 and 9/9.

### Upstream

The patch was not sent. It is hardening against mistakes of the dom0 user, and there is no attacker. The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

### Open review points

Changing the system-wide default net qube is not guarded. A running workstation that uses the default would switch without a check.

The patch has a side effect. A rule that names an anonymous disposable template explicitly changes from "deny" to "ask".

The second-pass sweep found a stronger side effect in the version it read. Its check refused every net qube without the Whonix gateway role, so a VPN qube placed in front of `sys-whonix` was refused too. The current patch follows the chain of net qubes instead. It accepts a workstation whose chain reaches a Whonix gateway, and the feature `whonix-allow-clearnet-netvm` turns the check off.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether the Whonix and Kicksecure issues checked with this page allow a takeover of the CPU instruction pointer (`RIP`), or shell execution, across the boundary from a workstation to its gateway. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The fold lists the Whonix and Kicksecure components it covers. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers `onion-grater`, `sdwdate`, `whonix-firewall`, `tirdad`, `replace-ips` and `qubes-core-admin-addon-whonix`.

`elf_cfg_check.py --assert-zero-indirect-calls` on Kbuild and userspace `tirdad.o` plus `sclockadj.o` found `0` dynamic indirect calls and `0` indirect jumps. `livepatch` redirects via `ftrace` `RET` to immutable `.text`, matching the booted Clang kCFI `6.18.65` verification.

`py_ast_boundary_check.py --assert-clean` covers all 21 upstream Whonix Python files: `100%` `yaml.safe_load`, and `0` `eval`/`exec`/`shell=True`.

The mechanism checks `M10`/`M11` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)) add two results. `!!python/object/apply` raises `ConstructorError`. `replace-ips` rejects `.bashrc` & `/proc/self/mem` symlinks and FIFOs (`O_DIRECTORY | O_NOFOLLOW` / `O_NONBLOCK`).

Together these give `PC_CONTROLLED = 0` and `0` command executions, before and after the fix.

The proof index files this result as Class A1 for the `tirdad` kernel C module and `sclockadj.c` (`0` dynamic indirect calls). The Whonix Python, Bash, `yaml.safe_load` and `nf_tables` code is Class A2. The result is `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-16-whonix-kicksecure.md`](../../verification/pc-control-proofs/proofs/lane-16-whonix-kicksecure.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-16-whonix-kicksecure.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py
```

</details>

## Corrections to this page

An earlier HIGH label and an "in threat model" claim were both rejected by review.

On 12 December 2026 the upstream status of the patch was added.

## Review records

<details>
<summary>The reviews and the first-pass audit notes (links)</summary>

The first review covers this page and downgraded every item: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md).

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 08". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Original first-pass audit notes: [`audit/phase2/whonix-leaks.md`](../../audit/phase2/whonix-leaks.md).

</details>

Models used: review by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
