# Planned in-place edit: arkenoi/qubes-win-idd-driver#10

Lane TR2d. Live body read 2026-12-12 ~12:05 UTC (updated_at 11:17:09Z, no comments). No new run: the linked fix,
arkenoi/qubes-win-idd-driver#11, already carries a live end-to-end record on bare-metal Qubes OS 4.3.2 with full-screen
dom0 `:0` captures (lane L7, tracker 9241de6; I checked the two screen PNGs by eye: whole 1024x768 dom0 screen,
the dom0 window `[dom0] dom0 notes about e2e-l7-shot` is visible, non-blank).
The live run agrees with the issue. One phrase goes beyond what was shown live: "copying `vault`'s private volume".
The live run showed a shell in the tagged qube through `qubes.VMShell`. Copying the volume follows from the same policy
(`mgmt/10-win-idd-all.policy` at `6fc67415` line 119 allows `admin.vm.volume.CloneFrom` on `@tag:win-idd-testbed`)
but was not run, so the edit says so.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9241de62116739453556b717bd8bf7e5cf6e1441/proofs/arkenoi__qubes-win-idd-driver__11/README.md

## Change 1 (item 1, last sentence)

Replace:

```
Verified with the real Qubes qrexec policy engine: a compromised `win-idd-mgmt` can tag `vault` with `win-idd-testbed`, immediately unlocking `qubes.VMShell` and copying `vault`'s private volume.
```

with:

```
A compromised `win-idd-mgmt` can tag `vault` with `win-idd-testbed`, which immediately unlocks `qubes.VMShell` in `vault` (and, by the same policy, `admin.vm.volume.CloneFrom` on its volumes; that part was not run).
```

## Change 2 (item 2, last sentence)

Replace:

```
Verified on Xvfb with real X tools: a halted tagged qube named `user` returned a screenshot of a `dom0` `user@dom0: ~/secrets` terminal.
```

with:

```
So the management qube can get screenshots of `dom0` windows whose title contains the name of a halted testbed qube.
```

## Change 3 (insert directly before `Full output of the tests mentioned above`)

```
Both bugs were reproduced on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qubes-core-dom0 4.3.53) with real qrexec calls from a throwaway management qube, using `main` (`6fc67415`):

| Check on `main` | Result |
|---|---|
| mgmt calls `admin.vm.tag.Set+win-idd-testbed` on an unrelated qube, then `qubes.VMShell` | allowed, `shell in e2e-l7-victim as user` |
| testbed qube halted, a dom0 window titled `dom0 notes about e2e-l7-shot` open; mgmt calls `local.WinWindowShot+e2e-l7-shot` | returns a PNG of that dom0 window (`title-fallback(no _QUBES_VMNAME)`) |

Full dom0 screen during that run; the window that was returned to the management qube is [win-0.png](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/9241de62116739453556b717bd8bf7e5cf6e1441/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-captured-dom0-window.png):

![main: full dom0 screen while the service returned the dom0 window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/9241de62116739453556b717bd8bf7e5cf6e1441/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-dom0-screen.png)

The run with the fix, commands and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9241de62116739453556b717bd8bf7e5cf6e1441/proofs/arkenoi__qubes-win-idd-driver__11/README.md
```

## Change 4 (rename the two existing folds so readers know they are the earlier, non-dom0 runs)

- `<summary>Real qrexec policy parser</summary>` -> `<summary>Earlier run: real qrexec policy parser (not in dom0)</summary>`
- `<summary>Screenshot service under Xvfb</summary>` -> `<summary>Earlier run: screenshot service under Xvfb (not in dom0)</summary>`
- In the first fold, drop its now-redundant first line `The real Qubes qrexec policy parser, and the screenshot script with real X tools under Xvfb; not run in dom0.`
  (the summaries now say it). Keep both folds' content otherwise unchanged.

Verbatim source of the table rows: `proofs/arkenoi__qubes-win-idd-driver__11/out-base/run.log` at 9241de6
(`--- A2: ... shell in e2e-l7-victim as user rc=0`; `--- C1: ... win-0.png	title-fallback(no _QUBES_VMNAME)	0x4000003	0x9b2800	dom0 notes about e2e-l7-shot`).
`Written with AI assistance.` stays last.
