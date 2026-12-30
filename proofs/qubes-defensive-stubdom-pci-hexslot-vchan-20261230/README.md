# Stubdomain and PCI fixes across core-admin, the stub domain proxy and the GUI agent

Four small fixes where dom0 code and the HVM stub domain disagree about a value. Fixes and tests are separate commits where the repository has tests. The two C repositories have no unit tests, so each has a harness that fails on the base commit and passes with the patch.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-admin` | `xl pci-list` prints the virtual slot of a device in hexadecimal. The detach code matched decimal digits only, so for a device in slot `0a` or above it logged "already detached" and returned without detaching it. | Match hexadecimal digits in the slot and the function. |
| `qubes-core-admin` | `attached_devices()` cut the segment off the address that xen-pciback reports. A device port is the path from `sbdf_to_path()`, which also holds the bridges and a non-zero segment. For a device behind a bridge the two never match, so the device is listed as not attached anywhere. | Key the map with `sbdf_to_path()`, as `PCIDevice` does. |
| `qubes-vmm-xen-stubdom-linux` | When `read()` on the UNIX socket fails with `EAGAIN`, `vchan-socket-proxy` still added the returned `-1` to the number of buffered bytes. The next vchan write then used a negative size and the proxy exited. | Count the bytes only when `read()` returned some. |
| `qubes-gui-agent-xen-hvm-stubdom` | The loop that discards a message the agent does not handle subtracted the result of `libvchan_read()` from the bytes left. After a failed read the number grew and the loop never ended, so QEMU in the stub domain spun. | Stop at a read that returns 0 or less and wait for the next event, as the code around it does for a missing payload. |

The impact is small. The PCI fixes matter for dynamic PCI hot-detach and for devices behind bridges. The two C fixes are hardening for rare read failures. None of them is a security boundary break on a default installation.

## Checks

| Check | Without the patch | With the patch |
|---|---|---|
| `devices_pci.py`, `test_023_pre_detach_pci_hex_slot` | fails, the service is not called | passes |
| `devices_pci.py`, `test_024_attached_devices_behind_bridge` | fails, the key is `c6_00.0` instead of the path | passes |
| `vchan_proxy_eagain_harness.py` | the proxy exits with status 1 and nothing reaches the vchan | `HELLO` reaches the vchan and the proxy keeps running |
| `gui_agent_discard_harness.py` | `FAIL: the loop did not stop after 1000 reads` | all four cases print `ok:` |

The proxy harness builds the real `helpers/vchan-socket-proxy.c` with `-Wall -Wextra -Werror` and AddressSanitizer and UBSan against a small stand-in for libxenvchan. It wraps `read()` so that the first read from the socket fails with `EAGAIN`. The GUI agent harness cuts the discard block out of the real `qubes-gui.c`, because that file needs the QEMU tree, and builds it with the same flags against stand-ins for libvchan. The core-admin tests use the sysfs data that the repository already ships. I did not test on a live Qubes OS system.

## Left out

| Topic | Why it has no patch here |
|---|---|
| The dom0 copy of `vchan-socket-proxy` in `qubes-vmm-xen`, which parses the reconnect marker on bytes that come from the stub domain, keeps buffers between client sessions and exits without removing the QMP socket | It is the patch file `0607` of the Xen series, so a fix is a new patch on top of a patch. That needs a decision from the Xen packager. |
| `libxlDiskSectorSize()` in libvirt reads the `backend` path that the guest can write | libvirt declines contributions that derive from AI generated content. |
| Video memory subtracted from the maximum memory without an underflow check in `libxl_dm.c` | The check belongs in Xen and libvirt, and the Qubes side only needs a model dependent constant. It needs a decision on what the limit should be. |
| `start_qrexec_daemon(stubdom=True)` looks at the `qrexec` feature of the guest | Waiting for the stub domain agent would turn a start that works today into a failure when that agent is late. That is a behavior change for the maintainers to decide. |
| Several PCI segments in the QEMU device id of libxl | The test sysfs data has no second segment, so it cannot be proven here. |

## Earlier work and overlap

- `QubesOS/qubes-vmm-xen#224` fixes a libxenvchan crash when server init fails. It does not touch the proxy loop or the PCI code.
- Our earlier fixes to `helpers/vchan-socket-proxy.c` (do not wait after the last data, drop old data on a reconnect marker) change nearby lines. I applied them with these patches and everything applies cleanly.
- Our boot mode and `NotifyTools` fixes for `qubes-core-admin` touch other files. They apply together with these patches.
- `QubesOS/qubes-core-admin#1047` speeds up device listings and may touch the same area of `qubes/ext/pci.py`. These patches would need a rebase on top of it or the other way round.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output.
- `harnesses/` has the two harnesses above.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am` and runs every check. `verification.log` is its output.
- `style-check.log` has the checks of every commit message and patch series, and of this page.

Run it with `REPOS_SEARCH_PATH=/path/to/checkouts ./verify.sh`. The search path must hold the three patched repositories and `qubes-core-qrexec`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the findings | Gemini 4 Neon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote patches, tests and page, Gemini 4 Carbon reviewed.
