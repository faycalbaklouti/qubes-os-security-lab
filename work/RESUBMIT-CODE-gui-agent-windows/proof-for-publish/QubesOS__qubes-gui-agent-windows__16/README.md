# QubesOS/qubes-gui-agent-windows#16: keypress handling in three arms (Wine harness)

A keypress message with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode it crashes. With 256 itself it sends a wrong key (scancode `0x58`, which is F12). With the PR, `HandleKeypress()` ignores such a keycode with a warning and sends nothing, and valid keycodes behave as before.

This is a harness test, not a live Windows qube. It compiles the agent's real keypress handler and the two functions it calls, copied verbatim from each tree, together with the real keymap tables, and runs them under Wine 10.0. Only the vchan read is replaced: it delivers one `MSG_KEYPRESS` with the keycode given on the command line, and a CapsLock state that matches the local one, so no CapsLock toggle happens. `SendInput()` calls are printed, then passed to Wine's `SendInput()`.

| keycode | `master` e32cf3a0 | PR head dc8ae589 | PR head reverted |
|---|---|---|---|
| `0x26` (A) | scancode `0x1e` sent | scancode `0x1e` sent | scancode `0x1e` sent |
| `0xff` (last table entry) | scancode `0x0` sent | scancode `0x0` sent | scancode `0x0` sent |
| `0x100` | scancode `0x58` sent (read past the table) | ignored with a warning, nothing sent | scancode `0x58` sent |
| `0x41414141` | access violation, exit code 5 | ignored with a warning, nothing sent, exit code 0 | access violation, exit code 5 |

The PR head's warning reads `HandleKeypress: ignoring invalid keycode 0x41414141`, so the check runs in `HandleKeypress()` before any other processing of the message. The reverted tree is byte for byte the `master` tree (`3b6ae519e55b1fdd6405633733a4f6d07d055a34`).

## Sources

| arm | gui-agent-windows tree | `gui-agent/vchan-handlers.c` sha256 |
|---|---|---|
| `master` e32cf3a072f760793d6d1440830a6216ca95faf8 | `3b6ae519e55b1fdd6405633733a4f6d07d055a34` | `4602bdf9d9649c1a...` |
| PR head dc8ae589b996051196587172613a72ddc943ce24 | `28c40f8126bcf6c951ca34147380ec7ff86e199d` | `ed69801475a25417...` |
| PR head with `git revert` of its commit | `3b6ae519e55b1fdd6405633733a4f6d07d055a34` | `4602bdf9d9649c1a...` |

The driver, the function extractor, the header shims and the container definition are the published Trace 49 reproducer files in `reproducers/trace49-qwt-wine10/`. The logging library comes from qubes-windows-utils `4bc6bebc827efdca5b97f9136152ad97ba0bd731`. The protocol header comes from qubes-gui-common `f8237f662f1b8dd66388bad6616b5764be705a14`. The build and run scripts of this run are in `scripts/`. The image is built from the reproducer's `Containerfile` (Debian trixie, mingw-w64, Wine 10.0~repack-6).

Run on 15 Dec 2026:

```
podman build -t rcga-qwt-wine -f Containerfile .
for a in a-base b-head c-reverted; do podman run --rm -v $PWD:/h:Z rcga-qwt-wine bash /h/build/build-f5.sh $a; done
for a in a-base b-head c-reverted; do podman run --rm -v $PWD:/h:Z rcga-qwt-wine bash /h/build/run-f5.sh $a; done
```

Each arm's tree is unpacked with `git archive`, and its tree hash is saved next to it.

## Output

<details><summary>master e32cf3a0</summary>

```
### arm a-base, gui-agent-windows tree 3b6ae519e55b1fdd6405633733a4f6d07d055a34, wine-10.0 (Debian 10.0~repack-6)
--- f5-keypress.exe 0x26
    [gui daemon] MSG_KEYPRESS keycode 0x26 (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x1e flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0xff
    [gui daemon] MSG_KEYPRESS keycode 0xff (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x0 flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0x100
    [gui daemon] MSG_KEYPRESS keycode 0x100 (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x58 flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0x41414141
    [gui daemon] MSG_KEYPRESS keycode 0x41414141 (keymap table has 256 entries)
    [crash] access violation reading address 00000001C282BAA2
    exit code: 5 (0x5)
```

</details>

<details><summary>PR head dc8ae589</summary>

```
### arm b-head, gui-agent-windows tree 28c40f8126bcf6c951ca34147380ec7ff86e199d, wine-10.0 (Debian 10.0~repack-6)
--- f5-keypress.exe 0x26
    [gui daemon] MSG_KEYPRESS keycode 0x26 (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x1e flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0xff
    [gui daemon] MSG_KEYPRESS keycode 0xff (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x0 flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0x100
    [gui daemon] MSG_KEYPRESS keycode 0x100 (keymap table has 256 entries)
    [agent] HandleKeypress returned 0
    [20261215.145812.469-36-W] HandleKeypress: ignoring invalid keycode 0x100
    exit code: 0 (0x0)
--- f5-keypress.exe 0x41414141
    [gui daemon] MSG_KEYPRESS keycode 0x41414141 (keymap table has 256 entries)
    [agent] HandleKeypress returned 0
    [20261215.145813.887-36-W] HandleKeypress: ignoring invalid keycode 0x41414141
    exit code: 0 (0x0)
```

</details>

<details><summary>PR head reverted</summary>

```
### arm c-reverted, gui-agent-windows tree 3b6ae519e55b1fdd6405633733a4f6d07d055a34, wine-10.0 (Debian 10.0~repack-6)
--- f5-keypress.exe 0x26
    [gui daemon] MSG_KEYPRESS keycode 0x26 (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x1e flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0xff
    [gui daemon] MSG_KEYPRESS keycode 0xff (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x0 flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0x100
    [gui daemon] MSG_KEYPRESS keycode 0x100 (keymap table has 256 entries)
    [agent] SendInput: vk 0x0 scancode 0x58 flags 0x8
    [agent] HandleKeypress returned 0
    exit code: 0 (0x0)
--- f5-keypress.exe 0x41414141
    [gui daemon] MSG_KEYPRESS keycode 0x41414141 (keymap table has 256 entries)
    [crash] access violation reading address 00000001C282BAA2
    exit code: 5 (0x5)
```

</details>

Build logs (tree hash, source file hash, binary hashes) are in `runs/`.

## What this does not show

- It doesn't run in a Windows qube. The GUI daemon side is the harness's vchan read, not a real GUI daemon. The agent built with the EWDK and the Windows input stack are not part of it.
- The CapsLock path for an invalid keycode is not exercised, because the harness sends a matching CapsLock state. The diff shows that the head returns before the CapsLock sync.
- On `master`, keycode `0x100` doesn't crash here. It reads the word after the scancode table and sends whatever key that word holds, which depends on the memory layout of the build.

Models used: verification by Claude Opus 5.5 (this run, reusing the Trace 49 driver from an earlier audit pass whose model the records don't name), text by Claude Opus 5.5.
