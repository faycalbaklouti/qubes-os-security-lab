# Examples to imitate

Real texts by Qubes maintainers and contributors that maintainers acted on, then two of ours rewritten to the rules, then counterexamples with the maintainers' words. Quotes are short; open the link for the whole text. Sizes are visible words as D6 counts them.

## 1. Pull request descriptions

| PR | Author | What it does well | Quote |
|---|---|---|---|
| [core-admin-client#439](https://github.com/QubesOS/qubes-core-admin-client/pull/439) | marmarek | Normal behaviour, the case that breaks it, why this design, the fix, `Fixes` line | "it doesn't make much sense to force everybody to add both to the policy" |
| [core-admin-linux#210](https://github.com/QubesOS/qubes-core-admin-linux/pull/210) | marmarek, 32 words | The behaviour change, then the reason, then `Fixes QubesOS/qubes-issues#10316` | "This usually means the requested package is already installed." |
| [core-admin#915](https://github.com/QubesOS/qubes-core-admin/pull/915) | fepitre, 55 words | What leaked and the fix in terms of existing calls | "Filter them like admin.Events and admin.vm.List" |
| [desktop-linux-menu#51](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/51) | DemiMarie | The input, the parser's documented limit, and why it isn't a security problem | "The worst that can happen is the creation of ill-formed markup" |
| [desktop-linux-manager#295](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/295) | first-time contributor | Problem, cause, fix, one alternative, an honest test note, a before/after screenshot pair | Marta: "thank you for the detailed and well-made PR and commit description!" |
| [core-admin-linux#178](https://github.com/QubesOS/qubes-core-admin-linux/pull/178) | contributor | The user's problem, the mechanism in a two-item list, the compatibility promise | "this will retain the exact previous behavior unless the user adds" an option |
| [gui-daemon#138](https://github.com/QubesOS/qubes-gui-daemon/pull/138) | DemiMarie, 61 words | Effect, likely reason, test scope in one sentence | "it is equivalent to always passing -b as a command-line argument, which I did test" |
| [core-admin#1028](https://github.com/QubesOS/qubes-core-admin/pull/1028) | ben-grande, 23 words | Cause, a `For:` link, `---`, and an honest test note | "Untested." |

A one-commit PR's body is usually the commit message ([core-admin#972](https://github.com/QubesOS/qubes-core-admin/pull/972) says only "See commit message"); a cross-repository change adds `Requires:` or `For:` lines with the companion PRs ([core-admin-client#496](https://github.com/QubesOS/qubes-core-admin-client/pull/496)).

## 2. A commit message

Ben's model for a first-time contributor ([core-admin#883](https://github.com/QubesOS/qubes-core-admin/pull/883)):

```
Accept lower case bool strings on utils.parse_bool

Method "qubes.property.bool" also accept these values.

Fixes: https://github.com/QubesOS/qubes-issues/issues/11045
```

He also asked for "a commit title that survives on itself" ([qubesos.github.io#273](https://github.com/QubesOS/qubesos.github.io/pull/273)). For the builder's issue notifier, write `Fixes QubesOS/qubes-issues#N` (no colon) when the commit fixes the issue.

## 3. Security sentences

| Where | Pattern | Quote |
|---|---|---|
| [linux-utils#65](https://github.com/QubesOS/qubes-linux-utils/pull/65), commit | who controls the input | "The remote filename is attacker-controlled, so it needs to be sanitized before displaying it." |
| [gui-daemon#189](https://github.com/QubesOS/qubes-gui-daemon/pull/189), commit | what the attacker gains | "This made it possible for the malicious VM to hide the border in some cases" |
| [core-vchan-xen#34](https://github.com/QubesOS/qubes-core-vchan-xen/pull/34) | why it is not a security issue | "It isn't a security issue, since 'domid' xenstore entry comes from a trusted dom0" |
| [core-qrexec#192](https://github.com/QubesOS/qubes-core-qrexec/pull/192) | how exploitable | "no reasonable way I know of for an attacker to trigger this failure" |
| [QSB-118](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-118-2026.txt) | effect across the boundary, one sentence | "that qube can inject an arbitrary command into dom0" |

## 4. Issues

| Issue | What it does well | Result | Quote |
|---|---|---|---|
| [#11298](https://github.com/QubesOS/qubes-issues/issues/11298) | 81 words, 6 click-level steps, a three-word Expected, verbatim traceback | fixed in 14 days | "When a disposable qube is killed the traceback for an uncaught QubesVMNotFoundError is displayed." |
| [#11113](https://github.com/QubesOS/qubes-issues/issues/11113) | GUI steps naming each menu, one-sentence Expected and Actual | fixed in 2.6 days | "Applying the salt state to create a sys-usb also turns on preloaded qubes." |
| [#10819](https://github.com/QubesOS/qubes-issues/issues/10819) | Trigger, steps from template to `qvm-start`, the decisive dmesg line, a workaround | fixed in 7.4 days | "The VM gets stuck during boot, on starting `qubes-early-vm-config.service`, and eventually times out." |
| [#11250](https://github.com/QubesOS/qubes-issues/issues/11250) | Security effect in one sentence, the untested step marked as untested | `security`, fixed in 31 days | "Block devices which have been attached to dom0 and are released afterwards can be attached to a domU." |

Titles that work: "Qube Manager crashes when it is running while updating qubes" ([#10568](https://github.com/QubesOS/qubes-issues/issues/10568)); "`qvm-template install` does not catch error when VM fails to start" ([#10184](https://github.com/QubesOS/qubes-issues/issues/10184)).

## 5. Replies

| Reply | Context | Quote |
|---|---|---|
| [core-qrexec#154](https://github.com/QubesOS/qubes-core-qrexec/pull/154) (DemiMarie) | after a change request, the whole reply | "Updated comments to explain that the _pointer_ and _length_ will remain valid, but the _data_ will not." |
| [desktop-linux-i3-settings-qubes#4](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/4) | after a design discussion | "Ok in 494cab1 I set `pactl` as the default volume control" |
| [core-admin-client#410](https://github.com/QubesOS/qubes-core-admin-client/pull/410) (rustybird) | a design point answered with evidence | "Nautilus adds `(2)`, and Thunar adds `(copy 1)`." |
| [#10711](https://github.com/QubesOS/qubes-issues/issues/10711) (maintainer's triage ask) | asking exactly what is missing | "Which template? What is the version of qubes-core-agent package?" |

## 6. Two of ours, rewritten to the rules

Facts come from the originals; the trailer shows the format of the model line, filled from the lane and council records when used.

Bug fix ([core-admin#1009](https://github.com/QubesOS/qubes-core-admin/pull/1009), merged the next day), title `pci: do not enable no-strict-reset/permissive for False [bug:mid]`:

> Attaching a PCI device with the permissive or no-strict-reset option set to False enabled the option instead of leaving it off. The libvirt template tested the strings for truthiness; `False` is documented as accepted in `qvm-device(1)`, and Salt's `qvm.prefs` stores it. Both options are now read like boolean properties.
>
> The new test renders the domain XML for ten values; it fails for `False`, `false`, `0` and `no` before the change and passes after. R4.3 is affected and the commit cherry-picks cleanly.
>
> Fixes QubesOS/qubes-issues#11357
>
> Models used: finding by <model>, verification by <model>, patch by <model>, review by <models>, text by <model>.
>
> Written with AI assistance.

Security fix ([core-admin#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029)), visible text only:

> Changing the net qube of a running HVM that uses its emulated network card doesn't move its traffic: packets keep going through the old net qube while Qube Manager shows the new value. qubesd now refuses the change until the qube stops.
>
> Security grounds: a compromised HVM that controls its own traffic keeps reaching the old net qube after the user moves it to none, sys-whonix or a VPN qube, when it uses an emulated card (Windows without QWT). Shown: 18 packets reached the old net qube in 20 s on Qubes OS 4.3.2.
>
> The emulated card uses a stubdomain vif, and a netvm change moves only the PV vif. The check refuses only while the stubdomain has a vif, so PV-driver HVMs still switch. Tested with a Fedora HVM using only its emulated card: stock leaks, patched refuses; Windows not tested. Record: (proof link)
>
> Related to QubesOS/qubes-issues#6829
>
> Models used: finding by <model>, verification by <model>, patch by <model>, review by <models>, text by <model>.
>
> Written with AI assistance.

A reply on a QubesOS repository ends `Written with AI assistance (<steps and models>).`, for example `Written with AI assistance (reply drafted by <model>, reviewed by <model>).`

## 7. Counterexamples, in the maintainers' words

| Item | What went wrong | Quote |
|---|---|---|
| [core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999) (ours) | duplicated logic; the answer to the review grew the PR | "This now iterates 3 times over the rules, and duplicates some of the code" |
| [core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006) (ours) | generated text | "Could you please write the PR description and commit messages instead of making AI do it?" |
| [core-admin#905](https://github.com/QubesOS/qubes-core-admin/pull/905) | verbose AI text | "reading descriptions feels like a burden, due to repetitiveness" |
| [desktop-linux-manager#340](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/340) | text not written for its reader | "the commit message / PR description is not written for us" |
| [#11365](https://github.com/QubesOS/qubes-issues/issues/11365) (ours) | wrong target and the wrong term | "I think this is not the right target, and is poorly worded." |
| [#11414](https://github.com/QubesOS/qubes-issues/issues/11414) (ours) | Expected asserted an undocumented design rule | "I'd say currently it works as intended." |
| [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) (ours) | two problems in one issue | "Please open separate issues for separate problems." |

Short AI-assisted text is welcome: "this is AI assisted, but perfectly concise" ([manager#470](https://github.com/QubesOS/qubes-manager/pull/470), marmarta).
