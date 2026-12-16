# FACTS: codewhitesec/qubes-keepass#14 "Find the focused window on Xfce [bug:mid]"

Audience: the repository's maintainer (qtc-de, Tobias Neitzel), who wrote the script. His merged PR bodies are one to three plain sentences (#12, #4, #6). Keep the visible part that short.

## Visible facts (V)
- Symptom: on Xfce, the default Qubes OS desktop, the keyboard shortcut for qubes-keepass-dom0.sh does nothing: the credential menu from the vault never opens. Reported in #10 by n1ete; the maintainer expected Xfce to work and asked whether the `qvm-run` call at the end is reached.
- Cause: xfwm4 sets `_NET_ACTIVE_WINDOW` on the root window with two values, so `xprop -root _NET_ACTIVE_WINDOW` prints `window id # 0x58001a8, 0x0`. `get_id` keeps the last word, `0x0`, so the script finds no `_QUBES_VMNAME` and never reaches `qvm-run`. i3 prints one value (`window id # 0x80000c`), which is why it works there.
- Change: `get_id` takes the first window id after `# ` and drops anything after a comma, with the same parameter expansion `get_xprop` already uses. With i3 the first id is the only one, so i3 behaves as before.
- Reference line at the end: `Fixes #10`

## Testing and verification (T, bold fold, three to five plain sentences, the two screenshots, the proof links)
- Real hardware, Qubes OS 4.3.2, dom0 Xfce with xfwm4 4.18.0. A vault qube with KeePassXC 2.8.0 (Secret Service on, test database unlocked), rofi 2.0.0 and this repository's `qubes-keepass.py` and `.ini`; an app qube with the README's `custom.QubesKeepass` service; the README's dom0 policy rule.
- I started the dom0 script directly with an app qube window focused, as the README FAQ suggests (no keyboard shortcut), then pressed Return in the rofi prompt.
- Upstream: `get_id` returns `0x0` and no prompt appears. With the fix: the vault's rofi prompt appears, Return puts the test password into the app qube's clipboard, and qubes-keepass clears it again after the configured 10 s.
- Limit: after the copy, `qvm-run` keeps waiting for `qubes-keepass.py` in the vault, so the test harness stopped it after 120 s (exit 124). Upstream would do the same once it gets that far; from a keyboard shortcut it runs in the background.
- i3 isn't installed in that dom0. It was checked with real i3 under Xvfb in a Fedora 44 container (i3 4.25.1, `qvm-run` stubbed): the same window id and the same `qvm-run` call before and after.
- Screenshots (whole dom0 screen), to embed as a before/after pair:
  - before: `![before: no prompt with upstream](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/out/stock-1-after-trigger.png)`
  - after: `![after: rofi prompt from the vault](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/out/patched-1-after-trigger.png)`
- Proof links: the live test, with full logs, scripts, screenshots and a screen recording: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b3e3b4d4a0ed5e29e2f5946c0091e6de47eb7a8/proofs/codewhitesec__qubes-keepass__xfce-window-id/README.md . The re-check (this commit has the same tree as the tested patch, plus the Fedora 44 container run and shellcheck): PROOF_URL

## Trace folds (F, plain summaries, below the bold fold; quote exactly these lines, nothing more)
Qube names in the logs are lab names; in the folds they are shortened to their roles (`vault`, `work`), as given here.

Fold 1, summary "Xfce, upstream script (bash -x)":
```
$ xprop -root _NET_ACTIVE_WINDOW
_NET_ACTIVE_WINDOW(WINDOW): window id # 0x58001a8, 0x0
$ bash -x qubes-keepass-dom0.sh
+ local ID=0x0
xprop: error: Invalid window id format: 0x0.
+ '[' -n '' ']'
no rofi window appeared within 15 s
```

Fold 2, summary "Xfce, this branch (bash -x), then Return in the rofi prompt":
```
+ local ID=0x58001a8
+ local VM=work
+ local LABEL=4
+ qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 4
app qube clipboard after Return: e2e-secret-pw-4711
app qube clipboard 12 s later (ini timeout = 10):
```

Fold 3, summary "i3 under Xvfb, Fedora 44 container (qvm-run stubbed)", with one line above the block: `stock` is upstream, `optA` is this branch.
```
root: _NET_ACTIVE_WINDOW(WINDOW): window id # 0x60000c
--- variant stock
+ local ID=0x60000c
STUB qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3
--- variant optA
+ local ID=0x60000c
STUB qvm-run --no-shell vault /home/user/.local/bin/qubes-keepass.py work --trust-level 3
```

## Leave out (X)
- No security claim: it's a functional bug, kind `bug`.
- No history of the PR, no mention of the rewrite, earlier bodies, other options considered, lab or host names, KSM, shellcheck counts in the visible text, model names (they go only in the last sentence, which the lane adds).
- Don't write the AI disclosure sentence; the lane adds it after `Fixes #10`.
