# Global Config on `main`: the new CTAP rule allows every PIN command, and three low-priority bugs in the U2F tab

The development version of Global Config gives each qube that is enabled for the CTAP proxy the right to call the PIN service of the security key with any argument. That includes setting and changing the PIN. The released version, 4.3.26 in Qubes OS 4.3.2, writes no rule for that service. The same change makes the tab list its own deny rules as errors after U2F is switched off.

Items 1, 2 and 4 are only on `main`, in no release. Item 3 is in 4.3.26 too, and it has no effect under the default policy. None of the four is a Qubes OS security issue: item 1 is a design note and items 2 to 4 are low-priority bugs. All four are notes for whoever finishes the two changes that meet here, and they belong to the [CTAP and U2F proxy audit](../../docs/audits/exp-u44-2026-12-14.md) of 14 December 2026.

## What was found

1. For each enabled qube the tab saves `ctap.ClientPin * <qube> <USB qube> allow`. With the released proxy this allows all PIN commands. With [QubesOS/qubes-app-u2f#44](https://github.com/QubesOS/qubes-app-u2f/pull/44) the wildcard also matches the arguments for setting and changing the PIN (`+set-pin`, `+change-pin`). Evidence: a run of the real class from a checkout, the policy parser on the test machine, and the source.
2. When the tab loads a policy file, it lists every rule for the info or the PIN service whose source is `@anyvm` as an error. Its own file for "U2F off" has two such rules. The tab also lists deny rules for single PIN commands, which [#44][r1] makes possible, as errors when their source is `@anyvm`. Evidence: a run of the real class from a checkout, and the loop alone on the test machine.
3. The "U2F off" file denies `policy.RegisterArgument +u2f.Register`. The proxy registers `+u2f.Authenticate`, which is also what the tab writes when registration is off. This line is in 4.3.26 too. Evidence: the source, and the saved file in the run.
4. The check for conflicting policy files looks at three services and not at the two new ones. A rule for the PIN service in another file would not be reported. Evidence: the source only.

The first pass of the audit found items 1, 3 and 4. The second pass confirmed them and found item 2.

Item 1 is not a bug. The [commit that added the rule](https://github.com/QubesOS/qubes-desktop-linux-manager/commit/a8d226d9b8176bdb4e2b861d39fd1973f7811d45) implements the two CTAP services for the tab, its tests expect the rule, and [QubesOS/qubes-issues#8604](https://github.com/QubesOS/qubes-issues/issues/8604) asked for it. Without the rule a qube can't give the PIN through the proxy. In the test, a key with a PIN refused a CTAP2 registration that came without the PIN. But the rule removes a protection that the project lead named on [QubesOS/qubes-issues#11131](https://github.com/QubesOS/qubes-issues/issues/11131#issuecomment-5746383956) in September 2026. He wrote that the service "is not allowed by default qrexec policy (it isn't added by qubes-global-config when you enable U2F/CTAP proxy for a given qube)". The [PIN proof](../QubesOS__qubes-app-u2f__clientpin-and-request-size/README.md) shows what a qube can do with that service.

Item 3 changes nothing by itself. The default policy of Qubes OS 4.3 already denies `policy.RegisterArgument` with every argument ([`90-default.policy`, lines 13 to 15](https://github.com/QubesOS/qubes-core-admin/blob/v4.3.53/qubes-rpc-policy/90-default.policy#L13-L15)), so the call is refused with or without that line.

## Observed

The run below uses the handler class of the U2F tab, `U2FPolicyHandler`, from qubes-desktop-linux-manager at `364dc8a`. It runs with the fixtures of the tests in that repository: the real GTK builder under Xvfb, and mocks for the Admin API and the policy files. The saved rules go to the policy parser of qubes-core-qrexec v4.3.15. Full output: [global-config-check.txt](logs/global-config-check.txt).

```text
--- rules that save() writes with the qubes 'vault' and 'fedora-35' enabled
ctap.ClientPin	*	fedora-35	sys-usb	allow
ctap.GetInfo	*	fedora-35	sys-usb	allow
ctap.ClientPin	*	vault	sys-usb	allow
ctap.GetInfo	*	vault	sys-usb	allow
u2f.Register	*	@anyvm	@anyvm	deny
policy.RegisterArgument	+u2f.Authenticate	@anyvm	@anyvm	deny
  ctap.ClientPin +get-pin-retries  vault -> sys-usb: AllowResolution
  ctap.ClientPin +set-pin          vault -> sys-usb: AllowResolution
  ctap.ClientPin +change-pin       vault -> sys-usb: AllowResolution
  ctap.ClientPin +                 vault -> sys-usb: AllowResolution
```

```text
--- rules that save() writes when U2F is switched off
u2f.Authenticate	*	@anyvm	@anyvm	deny
u2f.Register	*	@anyvm	@anyvm	deny
policy.RegisterArgument	+u2f.Register	@anyvm	@anyvm	deny
ctap.GetInfo	*	@anyvm	@anyvm	deny
ctap.ClientPin	*	@anyvm	@anyvm	deny

loading that file again: error box visible = True, rules listed:
  'ctap.GetInfo\t*\t@anyvm\t@anyvm\tdeny'
  'ctap.ClientPin\t*\t@anyvm\t@anyvm\tdeny'

loading the three lines without the ctap rules: error box visible = False, rules listed: []
```

The same run shows that deny rules for `+set-pin` and `+change-pin` above the generated rules are honored by the parser, and that the tab then lists those two rules as errors.

The second pass ran the policy parser of the dom0 package `qubes-core-qrexec-dom0-4.3.15-1.fc41` on the test machine and got the same answers ([01_env_and_f03.log](logs/second-pass/01_env_and_f03.log), section 2). Its section 3 ran a copy of the loading loop, not the class.

## Which version does what

| | Rules for the info and PIN services | "U2F off" file |
|---|---|---|
| 4.3.26 (tag [`v4.3.26`][r2], installed on the test machine) | no | three lines |
| `main` at [`364dc8a`][r3] | an allow rule per enabled qube | [five lines][r4] |

The commit is [`a8d226d`](https://github.com/QubesOS/qubes-desktop-linux-manager/commit/a8d226d9b8176bdb4e2b861d39fd1973f7811d45), "Implement ctap.GetInfo and ctap.ClientPin". It reached `main` on 12 December 2026 with [QubesOS/qubes-desktop-linux-manager#317](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/317). On 14 December 2026 it was in no version tag and not on the `release4.3` branch.

The loading loop is at [lines 636 to 642](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qubes_config/global_config/usb_devices.py#L636-L642): it looks up the rule's source as a qube name, and `@anyvm` is not one. The conflict check is at [lines 358 to 368](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qubes_config/global_config/usb_devices.py#L358-L368).

## How to reproduce

On a Linux system with Python 3, GTK 3, GtkSourceView 4, pytest, Xvfb and the `ansible-runner` Python package:

```sh
git clone https://github.com/QubesOS/qubes-desktop-linux-manager && git -C qubes-desktop-linux-manager checkout 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2
git clone https://github.com/QubesOS/qubes-core-admin-client && git -C qubes-core-admin-client checkout 1fa992e94c714f9e32c9ca99d9c3c8ba6578ba4d
git clone https://github.com/QubesOS/qubes-core-qrexec && git -C qubes-core-qrexec checkout v4.3.15
cp test_ctap_policy_check.py qubes-desktop-linux-manager/qubes_config/tests/
cd qubes-desktop-linux-manager
PYTHONPATH=../qubes-core-admin-client:../qubes-core-qrexec xvfb-run -a python3 -m pytest -s -q qubes_config/tests/test_ctap_policy_check.py
```

Expected: the output above and `3 passed`. [`scripts/test_ctap_policy_check.py`](scripts/test_ctap_policy_check.py) is the test file. In the same setup the 18 U2F tests of the repository pass. Those tests expect the rules of item 1 and the file of item 3.

## Not tested

- No package was built from `main` and no Qubes OS system ran it. The tab was not opened on a screen. Item 4 is read from the source.
- [qubes-app-u2f#44][r1] was not installed. The argument names `set-pin` and `change-pin` are taken from its description.
- KSM was off on the test machine. Nothing in this proof depends on timing or memory.

## Files

- `logs/global-config-check.txt`: the run of the real class, with the commits and tool versions.
- `logs/second-pass/01_env_and_f03.log`: the second pass on the test machine, with package versions.
- `scripts/test_ctap_policy_check.py`: the three tests.

In the second-pass log the host name is `<lab-host>`. Nothing else in it was changed.

[r1]: https://github.com/QubesOS/qubes-app-u2f/pull/44
[r2]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/v4.3.26/qubes_config/global_config/usb_devices.py#L266-L270
[r3]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qubes_config/global_config/usb_devices.py#L739-L756
[r4]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qubes_config/global_config/usb_devices.py#L276-L282

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, tests by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
