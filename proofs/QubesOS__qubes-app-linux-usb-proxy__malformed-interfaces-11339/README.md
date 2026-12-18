# qubes-app-linux-usb-proxy: a malformed `interfaces` value from a USB qube breaks USB listing and qube start (qubes-issues#11339)

A USB qube that reports a malformed interface code makes USB listing fail in dom0. A qube with a USB assignment from that USB qube then fails to start. The backend writes the value to `/qubes-usb-devices/<port>/interfaces` in QubesDB, and any non-hex character is enough. With the patch, dom0 lists the device with an unknown interface, and the qube starts. The runs were on Qubes OS 4.3.2 on physical hardware, and the logs are [`bare-metal/f01-before-stock.log`](bare-metal/f01-before-stock.log) and [`bare-metal/f01-after-patched.log`](bare-metal/f01-after-patched.log).

This is [QubesOS/qubes-issues#11339](https://github.com/QubesOS/qubes-issues/issues/11339). No security impact is claimed. The USB qube decides which interfaces it reports, so this is a denial of service by a broken or compromised USB qube against the qubes that hold an assignment from it. Restarting the USB qube clears it.

The fix is [QubesOS/qubes-app-linux-usb-proxy#66](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/66), opened on 12 December 2026, which links this page as its bare-metal record. The pull request now has the fix and its test in separate commits, with the same final tree. The [record of the commit split](../QubesOS__qubes-app-linux-usb-proxy__66-commit-split/README.md) has the unit runs for each commit.

## Result

The patch makes the loader turn any value that is not six lower-case hex digits into the "unknown interface" entry (`?******`). The stock package is `qubes-usb-proxy-dom0-4.3.6-1`.

### `qvm-usb list` with the value `:zz0101:`

| Build | Output |
|---|---|
| Stock | `Error: Failed to list 'usb' devices ...` |
| Patched | the device, as `?******: Manuf Serial1` |

### `qvm-start` of the qube with the assignment

| Build | Result |
|---|---|
| Stock | `Error: Got empty response from qubesd`, and the qube stays `Halted`. The journal has `Start failed: Invalid characters in interface encoding`. |
| Patched | exit 0, the qube is `Running`, and the journal has nothing new. |

### Regression: the well-formed value `:030101:`

| Build | Result |
|---|---|
| Stock | `Keyboard: Manuf Serial1`, start works |
| Patched | same |

In the logs, the device is `1-1` of the test USB qube, whose name begins with `e2e-`. Section 1 of each log is the normal-use check: a well-formed value, the assignment and the start.

Each log's journal extract has two `Traceback` lines. They come from the failed `qubes.USBAttach` of the fake device, since no real USB device is behind the QubesDB entry.

## Unit tests

The new test fails on unpatched upstream main at `4591e95` with `ProtocolError`. Its log is [`unit/f01-before-new-test-on-unpatched-main.log`](unit/f01-before-new-test-on-unpatched-main.log). With the patch, `TC_30_USBProxy_core3` passes 16/16 ([`unit/f01-after-usb-proxy-main-patched.log`](unit/f01-after-usb-proxy-main-patched.log)).

## Environment

- Qubes OS 4.3.2 on physical hardware, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0, recorded in every log header). This functional test measures no timing or memory.
- All runs shared one dom0 boot (`boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9`).
- The test qubes were throwaway AppVMs on a Fedora 44 template, removed afterwards.
- The name of the test machine is replaced by "bare-metal host 2" in the logs.

The stock packages are signed by the Qubes release key `1c3d9b627f3fada4` ([`bare-metal/swap-in.log`](bare-metal/swap-in.log)):

- `qubes-core-dom0-4.3.53-1.fc41`
- `qubes-usb-proxy-dom0-4.3.6-1.fc41`
- `python3-qubesadmin-4.3.36-1.fc41`
- `qubes-core-admin-client-4.3.36-1.fc41`

The patched packages were built from the same release tags plus the patch in this folder, with the release suffixes `u2vusb`, `u2vcore` and `u2vcli`. The build script and the RPM checksums are in [`scripts/`](scripts/). All four patched packages were installed together in one swap, from 16:30:41 to 16:32:55 UTC. Afterwards the stock packages were installed again, `rpm -V` was back to the baseline from before the swap, and qubesd was active ([`bare-metal/swap-out.log`](bare-metal/swap-out.log)).

## Files

- [`bare-metal/`](bare-metal/): the two end-to-end runs and the package swaps.
- [`unit/`](unit/): the unit runs.
- [`patch/qubes-app-linux-usb-proxy-main.patch`](patch/qubes-app-linux-usb-proxy-main.patch): the patch for `main`, with the test.
- [`patch/qubes-app-linux-usb-proxy-v4.3.6.patch`](patch/qubes-app-linux-usb-proxy-v4.3.6.patch): the variant applied to tag `v4.3.6` for the RPM build. The changed function is the same on main, on `release4.3` and at `v4.3.6`.
- [`scripts/`](scripts/): the test, build and patch scripts, and the RPM checksums.
- [`traces.md`](traces.md): the same runs as collapsed blocks, as pasted in the PR.

Models used: tests by Claude Fable 5.2, finding by Gemini 4 Carbon, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
