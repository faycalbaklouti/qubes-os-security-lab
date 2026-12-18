# <a name="opt-in-sys-gui--vaultwork-clipboard-integer-overflow-and-window-flags-stack-buffer-overflow-in-qubes-gui-agent-linux"></a>A compromised GUI qube can overflow buffers in the GUI agent of another qube (opt-in sys-gui only)

A compromised GUI qube can trigger a clipboard heap overflow and a window-flags stack overflow in another qube's GUI agent. Default installations use dom0 as the GUI domain and are unaffected. If you use `sys-gui*`, keep high-trust offline qubes such as `vault` on dom0 as their GUI domain until the fix is installed.

This is not a security vulnerability under the Qubes threat model, because in the current design the GUI agent in a qube trusts the GUI daemon. marmarek wrote on [`qubes-gui-agent-linux#279`](https://github.com/QubesOS/qubes-gui-agent-linux/pull/279#discussion_r4803713349): "generally gui-agent trusts gui-daemon in our current model". omeg said of the same class of bug on [`qubes-gui-agent-windows#16`](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283644424): "Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch."

It is still worth fixing as defence in depth. In opt-in `sys-gui`, `sys-gui-gpu` and `sys-gui-vnc` setups, the GUI domain is less trusted than qubes such as `vault` and `work`, and these bugs corrupt memory inside those qubes.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW, hardening |
| Threat model | Outside: the agent trusts the daemon. Only opt-in `sys-gui*` setups are affected. |
| Shown by | ASan and LSan tests with the real libX11 under Xvfb, and a live check in a Fedora 44 app qube |
| Upstream | Not sent |
| Fix | A patch in this repository for `main` and `release4.3` |
| Workaround | With `sys-gui*`, keep `vault` on dom0 as its GUI domain |

## <a name="technical-details"></a>What goes wrong

### <a name="1-w2-5-01--32-bit-integer-overflow--0-byte-malloc--4-gib-oob-write--24-gib-heap-leak-gui-agentvmsidec2628-2651-2766-2768-gui-agenttxrx-vchanc71-83"></a>The clipboard length can wrap around

The GUI agent accepts any clipboard length from the GUI daemon. At the largest 32-bit length, the buffer size wraps to zero, and the agent writes a NUL byte 4 GiB past the allocation. For lengths from 2 GiB up, it allocates 2 to 4 GiB, reads nothing and puts the qube's uninitialized heap memory on its X11 clipboard.

### <a name="2-w2-5-02--stack-buffer-overflow-in-handle_window_flags-gui-agentvmsidec2679-2729-1014-1027"></a>Window flags can overflow a stack buffer

The agent can read 10 existing atoms and append 3 flags to a 12-entry window-state array, writing 8 bytes past it. It also skips the property type and format checks. An 8-bit property gives a heap over-read and a larger stack overflow, and the window ID isn't validated either.

<details>
<summary>Code locations and arithmetic</summary>

The clipboard bug is in `gui-agent/vmside.c:2628-2651, 2766-2768` and `gui-agent/txrx-vchan.c:71-83`. `handle_clipboard_data()` receives `hdr.untrusted_len` (`uint32_t`) as `unsigned int len` with no upper bound check. At `len == 0xFFFFFFFF`, `malloc(len + 1)` wraps in 32-bit arithmetic to `malloc(0)`. `read_data()` takes a signed `int size` (`-1`), so `while (written < size)` reads `0` bytes, and `g->clipboard_data[len] = 0` writes a NUL byte at `ptr + 0xFFFFFFFF`. For `len` in `[0x80000000, 0xFFFFFFFE]`, `malloc(len + 1)` allocates 2–4 GiB while `read_data()` reads `0` bytes (`size < 0`), which puts uninitialized guest heap memory directly onto the qube's X11 clipboard.

The window-flags bug is in `gui-agent/vmside.c:2679-2729, 1014-1027`. `Atom new_state_list[12]` holds 12 entries, while `XGetWindowProperty(..., 0, 10, ...)` reads up to 10 existing atoms. Appending all 3 flags (`FULLSCREEN`, `DEMANDS_ATTENTION`, `MINIMIZE`) advances `j` to `13`, writing 8 bytes past `new_state_list[12]` on the stack.

Neither `handle_window_flags()` nor `send_window_state()` checks `act_type == XA_ATOM && act_fmt == 32`. An 8-bit formatted property of up to 40 bytes yields `nitems == 40`, causing a 280-byte heap read out of bounds of `state_list` and a 224-byte stack buffer overflow. `winid` is not validated with `lookup_window()` either.

Source reviewed: upstream `qubes-gui-agent-linux` 4.4.2.

</details>

## <a name="immediate-workaround--fix"></a>Workaround

If you use `sys-gui*`, keep high-trust offline qubes such as `vault` on dom0 as their GUI domain until the fix is installed. In dom0:

```bash
qvm-prefs vault guivm dom0
```

## Fix and how it was tested

The fix is [`11330b-qubes-gui-agent-linux-clipboard-flags-main.patch`](../../patches/verified/userspace-c/11330b-qubes-gui-agent-linux-clipboard-flags-main.patch), with [`r43`](../../patches/verified/userspace-c/11330b-qubes-gui-agent-linux-clipboard-flags-r43.patch) for `release4.3` ([patch index](../../patches/verified/userspace-c/README.md)). It bounds the clipboard length, checks `act_type == XA_ATOM && act_fmt == 32`, and handles any number of atoms safely.

It replaces the [old patch 24, which remains WITHDRAWN: do not apply it](../../patches/fourth-pass/24-qubes-gui-agent-linux-clipboard-and-window-flags.patch) ([WITHDRAWN.md](../../patches/WITHDRAWN.md)). Patch 24 didn't validate the property type, format and item count.

The patched `qubes-gui` builds on Fedora 44 and 41 with `-Wall -Wextra -Werror -fsanitize=address,undefined`. With the real `libX11` under Xvfb, its ASan and LSan tests go from `4/5 FAIL` to `5/5 PASS` ([log](../../verification/verified-patches/userspace-c/11330b-gui-agent-build-and-test.log)). In a live `fedora-44-xfce` app qube, the patched agent preserved 51 `_NET_WM_STATE` atoms ([Trace 29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt)).

## Upstream

The patch was not sent. This audit's only pull request in `qubes-gui-agent-linux` is [#280](https://github.com/QubesOS/qubes-gui-agent-linux/pull/280), a performance change ([list of submissions](../../docs/submissions.md)). The Windows pull request that omeg reviewed, [`qubes-gui-agent-windows#16`](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16), is a different fix for keycodes. He approved it on 10 December 2026, and it is still open.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

In the tested cases, neither bug gave a compromised GUI domain control of the qube's instruction pointer before or after the fix (`PC_CONTROLLED = 0`). The clipboard write faults on unmapped memory 4 GiB away, and the window-flags write puts at most one atom into stack alignment padding. The separate 8-bit property case is caught by Fedora's stack protector before the function returns.

<details>
<summary>Results by bug, proof files and rerun command</summary>

The proof also covers related audio and notification bugs. It files the result as Class A1 / B / C: `0` cross-boundary `PC` control before the fixes, under Fedora `-fstack-protector-strong -fcf-protection=full`, and `PC_CONTROLLED = 0` in all cases after them.

In `#11330b`, the cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`). `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding, 8 bytes *below* `%fs:0x28` (`PC_CONTROLLED = 0`).

The intra-qube `09-LOW` case (`act_fmt == 8`) is caught before `leave`/`ret` by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`), including two-frame `RBP`-pivot attempts ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`).

Other bugs in the proof: `#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability). `#11330c` (`pacat-simple-vchan`) hits a deterministic `pa_assert` `SIGABRT`. `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind. The `pipewire-qubes` `qdb_watch_source` unload use-after-free is local teardown inside one qube only (`Class B`).

After the fixes (`-DFIX_APPLIED`), all subtests exit `0`, even under `-fno-stack-protector`, with `PC_CONTROLLED = 0`.

The proof is [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md), with its JSON verdict [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To rerun from a repository clone:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
```

</details>

## Corrections to this page

On 12 December 2026 the file name changed from `29-HIGH-OPTIN` to `29-LOW-OPTIN`, and the rating to LOW hardening, because in the current Qubes design the GUI agent trusts the GUI daemon.

## Review records

<details>
<summary>Finding IDs and source review</summary>

The finding IDs of both bugs are in the [master ledger of the fourth pass](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md). The source verification is [`w2-5-dom0-c-binaries`](../../verification/adversarial-review/fourth-pass/w2-5-dom0-c-binaries-result.json).

</details>

Models used: finding and verification by Gemini 4 Neon, patch by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.