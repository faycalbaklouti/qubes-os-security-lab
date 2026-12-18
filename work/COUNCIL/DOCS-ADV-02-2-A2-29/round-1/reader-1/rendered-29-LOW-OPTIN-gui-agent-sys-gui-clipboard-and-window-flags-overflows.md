# <a name="opt-in-sys-gui--vaultwork-clipboard-integer-overflow-and-window-flags-stack-buffer-overflow-in-qubes-gui-agent-linux"></a>A compromised GUI qube can overflow buffers in the GUI agent of another qube (opt-in sys-gui only)

A compromised GUI qube can trigger a clipboard heap overflow and a window-flags stack overflow in another qube's GUI agent. Default installations use dom0 as the GUI domain and are unaffected. If you use `sys-gui*`, keep high-trust offline qubes such as `vault` on dom0 as their GUI domain until the fix is installed.

Qubes currently treats this as hardening because the GUI agent trusts the GUI daemon. marmarek wrote on [`qubes-gui-agent-linux#279`](https://github.com/QubesOS/qubes-gui-agent-linux/pull/279#discussion_r4803713349): "generally gui-agent trusts gui-daemon in our current model". omeg said of the same class of bug on [`qubes-gui-agent-windows#16`](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283644424): "Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch."

 In opt-in `sys-gui`, `sys-gui-gpu` and `sys-gui-vnc` setups, the GUI domain is less trusted than qubes such as `vault` and `work`, and these bugs corrupt memory inside those qubes.

| Status | 18 December 2026 |
|---|---|
| Severity | LOW, hardening |
| Threat model | Outside: the agent trusts the daemon. Only opt-in `sys-gui*` setups are affected. |
| Shown by | ASan and LSan tests with the real libX11 under Xvfb, and a live check in a Fedora 44 app qube |
| Upstream | Not sent |
| Fix | Local patch for `main` and `release4.3` |
| Workaround | With `sys-gui*`, keep `vault` on dom0 as its GUI domain |

## <a name="technical-details"></a>What goes wrong

### <a name="1-w2-5-01--32-bit-integer-overflow--0-byte-malloc--4-gib-oob-write--24-gib-heap-leak-gui-agentvmsidec2628-2651-2766-2768-gui-agenttxrx-vchanc71-83"></a>The clipboard length can wrap around

The GUI agent accepts any clipboard length from the GUI daemon. At the largest 32-bit length, the buffer size wraps to zero, and the agent writes a NUL byte 4 GiB past the allocation. For lengths from 2 GiB up, it allocates 2 to 4 GiB, reads nothing and puts the qube's uninitialized heap memory on its X11 clipboard.

### <a name="2-w2-5-02--stack-buffer-overflow-in-handle_window_flags-gui-agentvmsidec2679-2729-1014-1027"></a>Window flags can overflow a stack buffer

The agent can read 10 existing atoms and append 3 flags to a 12-entry window-state array, writing 8 bytes past it. It also skips the property type and format checks. An 8-bit property gives a heap over-read and a larger stack overflow, and the window ID isn't validated either.

[collapsed: Code locations and arithmetic]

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

[collapsed: Results by bug, proof files and rerun command]

## Corrections to this page

On 12 December 2026 the file name changed from `29-HIGH-OPTIN` to `29-LOW-OPTIN`, and the rating to LOW hardening, because in the current Qubes design the GUI agent trusts the GUI daemon.

## Review records

[collapsed: Finding IDs and source review]

Models used: finding and verification by Gemini 4 Neon, patch by a model the records don't name, patch review by Gemini 4 Neon, text by Claude Opus 5.5.
