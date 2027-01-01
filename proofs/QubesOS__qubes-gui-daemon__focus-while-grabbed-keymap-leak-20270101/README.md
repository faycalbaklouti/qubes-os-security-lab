# qubes-guid sends held keys to a qube on FocusIn during a keyboard grab

A malicious running qube can receive the keys held down at the dom0 lock screen. The patch in this folder stops `qubes-guid` from sending them. The fix was run on Qubes OS 4.3.2 before and after, with a regression check and a reversal to the official package.

## Result

Keys were typed at dom0 while a process in the qube logged which keys `qubes-guid` reported as held. "Received" means the log shows the typed keys in order.

| Case | Typed | Official 4.3.23 | With the patch |
|---|---|---|---|
| Unlocked, pointer hover (the QubesOS/qubes-issues#11508 case) | `zqxj` | nothing received | nothing received |
| Locked, unlock dialog open, untrusted qube focused before the lock | `kvmpx` | `kvmpx` received | nothing received |
| Locked, unlock dialog open, vault qube focused before the lock, new window mapped | `qsbtestxyz` | `qsbtestxyz` received | nothing received |
| Locked, idle, pointer grab also held | `asdf` | `asdf` received | nothing received |
| Unlocked normal typing with Shift | `Hello123` | not run | `Hello123` typed (8 of 8 keys) |
| Normal typing with Shift after a lock and unlock | `World456` | not run | `World456` typed (8 of 8 keys) |
| Reversal: official 4.3.23 put back, vault focused before the lock | `revtest` | `revtest` received | not applicable |

A new window mapped behind the lock screen stayed invisible. The magenta test window showed 0 magenta pixels in 10 of 10 samples before, 10 of 10 after and 7 of 7 in the reversal.

## Environment

| Item | Value |
|---|---|
| Qubes OS | 4.3.2 (`qubes-release-4.3-6.fc41.noarch`), kernel `6.18.51-1.qubes.fc41.x86_64`, Xen 4.19.5 |
| Package under test | `qubes-gui-daemon-4.3.23-1.fc41.x86_64` from the official r4.3 security-testing repository (QubesOS/updates-status#7131), `rpm -V` clean |
| Desktop | `xfce4-screensaver-4.18.4-5.fc41.x86_64` and `xfwm4-4.18.0-4.fc41.x86_64`, default configuration |
| Official `qubes-guid` | sha256 `91291a9030fd0df1d2a2ee2de4bee8408b53ca9adcd50fd6368c82c4ab2a0b58` |
| Patched `qubes-guid` | Built from the v4.3.23 sources with the same change (identical `git patch-id`, `471a9384fc85502e5f9635edcfd13b259c5db1d6`), installed as `/usr/bin/qubes-guid`, sha256 `e8544ff204a57bbb20ba34149ff096b07fdf130de81058dec75f865ed0396dcf` |
| Keys | Hardware key events sent through QEMU to a Qubes OS guest on a KVM host |
| Timing | The oracle polls key state every few milliseconds, so memory merging (KSM) was off in dom0 and on the KVM host (`dom0_ksm=0`, `outer_host_ksm=0`) |

The patch is one commit on `QubesOS/qubes-gui-daemon` main. It also compiled with `-Wall -Wextra -Werror` there. Another model family reviewed this exact tree and passed it.

| Item | Value |
|---|---|
| Commit | `954b409b8107e5b9ffd1c4fff845fef77f3340ab` (PGP-signed with key `B0DB4EF9700ECD61DE927F40C639016166787AC6`; signing left the tree unchanged) |
| Base (main) | `74767b65a5d279487e5bbfd241035509a901f349` |
| Git tree | `24e850738ff2a347cdf3aac8318905130a577a58` |

## Files

| File | What it is |
|---|---|
| [`live-qubes-4.3.2.log`](live-qubes-4.3.2.log) | Full output of the four phases: before, after, regression, reversal |
| [`repro_focus_while_grabbed.py`](repro_focus_while_grabbed.py) | Minimal reproducer for the new-window case, run inside a qube while dom0 holds a keyboard grab. The logged runs used a longer harness, so this script was not part of them |
| [`0001-xside-do-not-send-held-keys-on-focus-during-a-grab.patch`](0001-xside-do-not-send-held-keys-on-focus-during-a-grab.patch) | The fix |

## Not tested

- Screen lockers other than Xfce's: i3lock, xscreensaver, kscreenlocker_greet.
- `sys-gui` and Wayland sessions.
- Bare-metal hardware. The guest ran on a KVM host.
- The tray (XEMBED) change, because no tray window was part of the runs.

Earlier runs under Xvfb with ASan and UBSan covered both grab types, core `XGrabKeyboard` and XI2 `XIGrabDevice`. They are not part of this log.

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Patch and all texts | Claude Sonnet 5.5 |
| Review of the patch (exact tree, verdict: ship) | GPT-6.3 Astra |
| Review of the plan for the texts and of the issue text | GPT-6.3 Astra |
| Review of the PR description | Gemini 4 Neon (GPT-6.3 Astra returned no usable answer first) |
| Reproducer script, live verification harness and run orchestration | Gemini 4 Neon |

</details>

Written with AI assistance: the AI wrote the patch and these texts, ran the live tests and reviewed them, and nothing was checked by hand.
