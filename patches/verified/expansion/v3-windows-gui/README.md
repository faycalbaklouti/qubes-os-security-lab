# Qubes Windows Tools GUI agent: an out-of-bounds read after the desktop resolution shrinks

When a Windows qube lowers its resolution, the GUI agent reads past its grant-reference array and reports the old screen size to `qubes-guid`. When the resolution increases, it sends too few grants. [`qubes-gui-agent-windows-gw1.patch`](qubes-gui-agent-windows-gw1.patch) takes the size from the capture that allocated the array.

Qubes Windows Tools are opt-in, and this sits outside the Qubes security bulletin bar, in [advisory 40](../../../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md). The evidence is a sanitizer test bound to the real source. The patch was not compiled for or run inside a live Windows HVM.

## What goes wrong

When the guest shrinks its framebuffer from `1920x1080` to `800x600`, `StartFrameProcessing()` allocates `469` grant references (`1,876` bytes) in `CAPTURE_CONTEXT` for `800x600`. `SendScreenGrants()` still reads the stale globals `g_ScreenWidth` / `g_ScreenHeight` (`2,025` grants, `8,100` bytes). It reads past the end of `context->GrantRefs` (`AddressSanitizer: heap-buffer-overflow, READ of size 8100, 0 bytes after a 1876-byte region`) and announces the stale dimensions to `qubes-guid`. After resizing up to `2560x1440`, it sends only `2,025` of `3,600` grants.

## What the patch changes

`SendScreenGrants()` uses `context->Resolution` for both the grant count and the announced dimensions. The same `CAPTURE_CONTEXT` allocated `context->GrantRefs`. `StartFrameProcessing()` updates both globals from the captured resolution. `SetVideoMode()` already returns `"No change"` when the requested mode matches `g_ScreenWidth` / `g_ScreenHeight`, so seamless mode can't loop.

## Where it was sent

The same `+` and `-` lines appear in [`05-qubes-gui-agent-windows-screen-grants-size.diff`](../../qwt-win64-upstream/05-qubes-gui-agent-windows-screen-grants-size.diff), sent as pull request [qubes-gui-agent-windows#15](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15). On 10 December 2026, maintainer omeg requested one more change and approved the pull request. It was open on 18 December 2026.

## Applying and testing the patch

The patch applies with `git am --whitespace=error` onto `QubesOS/qubes-gui-agent-windows` `origin/HEAD` (`e32cf3a072`, `v4.2.3`), as recorded in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json). It also stacks in either order with [`../../saturation/s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch`](../../saturation/s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch), and both orders give the same tree, `3b5fb5df58`.

A single-thread Linux harness compiles the real `ShareFramebuffer`, `SendScreenGrants` and `StartFrameProcessing` functions with GCC 13.3 and Clang 18.1, using `-Wall -Wextra -Werror -fsanitize=address,undefined`. The single-threaded test changes the globals mid-call to simulate another thread's update. It starts no Windows worker thread.

Two model families reviewed the patch: both `PASS`.

<details>
<summary>Review records</summary>

[`google/gemini-4-carbon`](../../../../verification/verified-patches/expansion/reviews/gemini-4-carbon-v3-unified-and-gw1-review.md) and [`anthropic/claude-fable-5-2`](../../../../verification/verified-patches/expansion/reviews/fable-5-2-v3-unified-and-gw1-review.md).

</details>

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
