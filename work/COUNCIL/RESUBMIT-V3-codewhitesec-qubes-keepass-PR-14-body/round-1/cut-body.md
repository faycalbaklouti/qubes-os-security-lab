On Xfce, the default Qubes desktop, the keyboard shortcut doesn't open the credential menu. xfwm4 sets two values for `_NET_ACTIVE_WINDOW` on the root window. `get_id` takes the last one, `0x0`. The script then finds no qube and never calls `qvm-run`.

Use the first window id instead. i3 supplies only one.

<details><summary><strong>Testing and verification</strong></summary>

I tested on real hardware with Qubes OS 4.3.2 and Xfce (xfwm4 4.18.0) in dom0, with KeePassXC and rofi in the vault qube and the service and policy from the README. I focused an app qube window and ran the dom0 script directly, not via the shortcut. Upstream shows no prompt. With this branch, the vault's rofi prompt opens. Return copies the test password to the app qube's clipboard, which qubes-keepass clears 10 s later. After the copy `qvm-run` kept waiting for the vault, so the test harness stopped it after 120 s (exit 124), as upstream would once it got that far. That dom0 lacks i3, so I ran i3 under Xvfb in a Fedora 44 container with `qvm-run` stubbed. Both versions found the same window and made the same call.

| before | after |
|---|---|
| ![before: no prompt with upstream](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/out/stock-1-after-trigger.png) | ![after: rofi prompt from the vault](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/out/patched-1-after-trigger.png) |

Proof: [live test with full logs, scripts and a screen recording](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/README.md), [re-check of this commit](PROOF_URL).

</details>

<details><summary>Xfce, upstream script (bash -x)</summary>

```
$ xprop -root _NET_ACTIVE_WINDOW
_NET_ACTIVE_WINDOW(WINDOW): window id # 0x58001a8, 0x0
$ bash -x qubes-keepass-dom0.sh
+ local ID=0x0
xprop: error: Invalid window id format: 0x0.
+ '[' -n '' ']'
no rofi window appeared within 15 s
```

</details>

<details><summary>Xfce, this branch (bash -x), then Return in the rofi prompt</summary>

```
+ local ID=0x58001a8
+ local VM=work
+ local LABEL=4
+ qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 4
app qube clipboard after Return: e2e-secret-pw-4711
app qube clipboard 12 s later (ini timeout = 10):
```

</details>

<details><summary>i3 under Xvfb, Fedora 44 container (qvm-run stubbed)</summary>

`stock` is upstream, `optA` is this branch.

```
root: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x60000c
--- variant stock
+ local ID=0x60000c
STUB qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3
--- variant optA
+ local ID=0x60000c
STUB qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3
```

</details>

Fixes #10

Written with AI assistance: n1ete reported the problem in #10, Claude Opus 5.5 wrote the patch and this description, and AI agents ran the tests on real Qubes OS 4.3.2 hardware and in a Fedora 44 container; the proof page lists the model for each step.
