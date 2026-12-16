# <a name="app-menu-icon-path-handling-existing-pngs-can-be-re-tinted-outside-their-qube-11324"></a>App menu icons: a menu entry with a slash can re-tint an existing PNG outside its qube (#11324)

A crafted menu entry that contains a slash can make the app-menu icon generator in dom0 re-tint an existing PNG outside the icon directory of that qube. No setting changes this. A read-only way to look at your own menu entries is in the [Am I affected?](#am-i-affected) section.

This bug is not shown to be a security vulnerability under the Qubes threat model. In every test dom0 itself set the menu entry: first in a direct call of the icon function, then on 12 December 2026 with the real dom0 commands on bare metal. The two paths that could bring such an entry from elsewhere, the Admin API of a management qube and backup restore, were not run. The only effect shown is that an existing PNG is opened and re-tinted. The bug is still worth fixing, because a menu entry should never reach a file outside the icon directory of its qube.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW |
| Threat model | Outside as shown. No path from a qube or from a backup was run. |
| Shown by | A direct call of the real function in dom0, and the real dom0 commands on bare metal, before and after pull request #84 |
| Upstream | [qubes-desktop-linux-common#84][pr84] is open. This audit closed issue [#11324][i11324] as not planned. |
| Fix | Two verified patches in this repository, tested live in dom0 on 3 December 2026, and pull request #84, tested on bare metal on 12 December 2026 |

## Plain-English summary

A crafted menu entry containing `/` can make the app-menu icon generator use a PNG outside the icon directory of that qube. In the tests an existing icon of another qube was re-tinted, both by a direct call of the real function and by `qvm-appmenus --update` in dom0. It did not change the trusted window border of Qubes OS or write attacker-chosen bytes.

## <a name="read-only-self-check-and-missing-gates"></a>Am I affected?

In `dom0`, check installed versions and inspect (do not set) unusual menu feature values:

```bash
rpm -q qubes-desktop-linux-common
vm=your-test-qube  # replace with the name of a VM you already own
qvm-features "$vm" menu-items
```

An entry containing a literal `/` is suspicious but **does not alone prove an exploit or that another icon changed**. Do not set a malicious feature or restore an untrusted backup just to try this on a production system.

To reproduce the bounded function behavior safely, follow the [throwaway-host commands, exact branch hashes and expected output][cand].

## <a name="bounded-evidence-and-source-path-nuance"></a>What was shown and what was not

The original direct-call test ran on the installed `qubes-desktop-linux-common-4.3.1-1.fc41`, in a temporary dom0-based directory. It changed the color of the sibling PNG. It did not trigger the admin API or backup restore. The [original test](../../reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py) and the [17-issue audit matrix](../../verification/maintainer-triage/README.md) record that limit.

On 12 December 2026 the real dom0 commands were run on bare-metal Qubes OS 4.3.2 ([proof][proof84]). The test used a build of upstream `main`. In that run, `qvm-features` gave one test qube a menu entry with `../../`. `qvm-appmenus --update` for that qube then re-tinted a Firefox icon of another qube from blue to red. With pull request #84 the icon stayed unchanged, and ordinary menu entries still got their icons.

A full chain from a management qube calling `admin.vm.feature.Set` to `qvm-appmenus`, or from a malicious backup, was **not** executed live. No arbitrary file contents, window-border spoofing, dom0 privilege escalation, or impact beyond opening/re-tinting an existing PNG was demonstrated.

On 2 December 2026 the live dom0 package `qubes-desktop-linux-common-4.3.1-1.fc41` was confirmed to match `r4.3/current`.

### Which file is written

Both tested layouts, `main` and `release4.3`, were affected. A `../../` or absolute path escapes the directory of the qube. The source and destination icons are then the same file (`src_icon == dst_icon`), so an existing PNG is re-tinted **in place**.

A single `../` can instead write a re-tinted *copy* of an existing template PNG in another directory, if that directory exists. The store layout of PR #81 can also have distinct source and destination.

In **all tested cases**, the output was a Pillow-encoded version of an existing PNG, not arbitrary bytes. Treat any different path geometry as untested, not proof of a wider write.

## Fix and how it was tested

The verified standalone `main` and `release4.3` patches are [`11324-qubes-desktop-linux-common-appicons-main.patch`](../../patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-main.patch) and [`r43`](../../patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-r43.patch) ([index and logs][idx]).

They were verified live in `dom0` on 3 December 2026 ([Trace 31][t31]). They block `../` icon traversal while preserving `_private.png` and normal icons. The same trace also ran a real `qvm-backup-restore --paranoid-mode` end to end, for the separate restore fixes. That restore carried no crafted menu entry.

The fix was submitted upstream on 10 December 2026 as PGP-signed PR [`qubes-desktop-linux-common#84`][pr84], CI passing. That pull request is open, and its end-to-end run of 12 December is described above.

This audit had closed issue #11324 itself on 4 December 2026 as not planned. Its reason: `menu-items` can be set only by dom0 or a privileged management qube, and `qubes.GetAppmenus` already cleans the desktop file names of a qube ([comment][c11324]).

The old [patch 08](../../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch) is WITHDRAWN. DO NOT APPLY it. It rejects valid menu names and fails to apply to `release4.3`/PR #81. Its strict regex remains withdrawn.

### The earlier review-only candidate

The standalone patches supersede an earlier candidate, which was never installed on a live system. The fold has its tests.

<details>
<summary>The earlier review-only candidate and its tests (superseded)</summary>

The [`main`/`release4.3` review-only patch and raw logs][cand] call real `Appmenus.appicons_create()` and use real Pillow image decode/re-tint.

Three traversal subtests fail on the original function and pass after the new `if x and '/' not in x` filter. Valid `_private.desktop`, names containing `..` without a slash, and ordinary icons remain working. PR #81 compatibility was also checked.

For that earlier 2-Dec candidate, no source patch was installed on the live test system. The live post-fix run of 3 December in `dom0`, on [`11324-qubes-desktop-linux-common-appicons-{main,r43}.patch`][idx], is recorded in [Trace 31][t31].

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether a qube could take over the instruction pointer (`RIP`) of a program in this code, or make it run a command. No tested case did either, before or after the fix (`PC_CONTROLLED = 0` observed). That code is Python 3 logic with XML and tag state, and on the tested Python paths it does no native memory writes. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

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

A multi-step check also covered the chain from a paranoid restore through `appicons_create` to the Pillow PNG barrier ([chain proof](../../verification/pc-control-proofs/proofs/lane-24-chain-windows-qwt-and-restore-wyng.md), [Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)). It confirms that Pillow rejects non-image scripts with `UnidentifiedImageError` and serializes valid inputs strictly as `\x89PNG` binary data. The result for `dom0` is `PC_CONTROLLED = 0`.

## Corrections to this page

| Date | Correction |
|---|---|
| 2 December 2026 | The scope was narrowed to what the direct call showed. |
| 2 December 2026 | The old patch 08 was withdrawn. |
| 2 December 2026 | The former impact statement about which file is written was corrected. |
| 12 December 2026 | The severity was lowered to LOW, and the file was renamed from `21-MEDIUM`. |
| 12 December 2026 | The upstream state was added. |
| 15 December 2026 | The page described the evidence as a direct call only. A bare-metal run of 12 December had also used the real dom0 commands. The reason why #11324 was closed was added. |

The severity is LOW because dom0 itself set the menu entry in every test. The admin API and backup-restore paths were not run, and the only effect shown is re-tinting an existing PNG.

## Review records

<details>
<summary>The third-pass finding and its verifier verdict (links)</summary>

The finding ID in the third-pass ledger is `H05B-03`. The hunter report is [`h05b-backup-restore`](../../verification/adversarial-review/third-pass/h05b-backup-restore-result.json), and the verifier from the opposite model family is [`v05b-backup-restore`](../../verification/adversarial-review/third-pass/v05b-backup-restore-verdict.json).

The records name the pairing of model families for the third pass, not the model of each step.

</details>

[pr84]: https://github.com/QubesOS/qubes-desktop-linux-common/pull/84
[i11324]: https://github.com/QubesOS/qubes-issues/issues/11324
[c11324]: https://github.com/QubesOS/qubes-issues/issues/11324#issuecomment-7415412088
[proof84]: ../../proofs/QubesOS__qubes-desktop-linux-common__84/README.md
[cand]: ../../verification/maintainer-triage/candidates/11324/README.md
[idx]: ../../patches/verified/core-python/README.md
[t31]: ../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt

Models used: finding and verification by Claude Fable 5.2 or Claude Opus 5.5 paired with Gemini 4 Carbon or Gemini 4 Neon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
