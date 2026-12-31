# Audit update 31 December 2026: Wave 29, desktop, kernel boot and qmemman

Wave 29 found no Qubes security bulletin. It adds 31 defensive commits in 10 `QubesOS/*` repositories, split into three tracker-only bundles: 20 minimal fixes and 11 separate unit-test commits. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system. The [model list](#models-used) names every model.

The worst bug is in the clipboard. When the owner of an X selection in a qube refuses the conversion, the GUI agent sends nothing, the daemon keeps waiting, and the clipboard of the previous qube stays in dom0. A later paste then hands that old content to a different qube. The fix makes the agent send an empty clipboard instead.

| Bundle | Repositories | Commits | Fixes | Tests | Commit |
|---|---:|---:|---:|---:|---|
| [qubes-defensive-clipboard-appmenus-pdfconverter-qui-20261231](../../proofs/qubes-defensive-clipboard-appmenus-pdfconverter-qui-20261231) | 6 | 18 | 10 | 8 | `04d7b632da30` |
| [qubes-defensive-pciback-prefmem-natmac-hosts-20261231](../../proofs/qubes-defensive-pciback-prefmem-natmac-hosts-20261231) | 3 | 7 | 6 | 1 | `6c5e53047132` |
| [qubes-defensive-vpndns-qmemman-meminfopid-20261231](../../proofs/qubes-defensive-vpndns-qmemman-meminfopid-20261231) | 3 | 6 | 4 | 2 | `23162d3da996` |

Two repositories appear in more than one bundle, so the 31 commits touch 10 unique repositories. The commit counts come from the patch files of each bundle: 10 + 6 + 4 fixes and 8 + 1 + 2 tests.

## Why nothing went to qubes-issues

New upstream submissions are paused, so every commit stays in our tracker. None of the bugs has a demonstrated security impact on a default Qubes OS install, so none meets the bar for `QubesOS/qubes-issues`.

- **Clipboard, microphone and launcher bugs** need a qube that already holds the data or a template with an unusual launcher. They cause a wrong paste, a closed window set or a failed menu update, not access across qubes.
- **Early boot and PCI hiding** matter on dom0 boot with a device list that fails to unbind. The effect is a boot that continues with a device still bound, and it needs an administrator who set the list.
- **Network setup and VPN DNS** pick the wrong MAC address, hosts line or DNS server in rare layouts. A VPN that routes all queries sends the queries of downstream qubes to its servers, and that was tested only with a fake bus.
- **qmemman and `meminfo-writer`** give a wrong memory target or skip statistics. The damage is a bad balance, not a break of isolation.

## Bundle 1: Clipboard, appmenus, converter and qui

Six repositories with 18 commits: 10 fixes and 8 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-gui-agent-linux` | A refused conversion or an empty property sends nothing, so the clipboard of the previous qube stays in dom0. | Send an empty clipboard in both cases, and free the first property data. | 1 |
| `QubesOS/qubes-gui-daemon` | Pasting a dom0 image only checks the total size. A 5120x1440 screenshot passes, the agent accepts at most 4096x4096 and exits, so every window of that qube closes. | Check width, height and the limit of the target qube. | 1 |
| `QubesOS/qubes-gui-daemon` | A stopped qube stays the owner of the microphone until the next start. | Remove the AudioVM entry at shutdown, with a test. | 2 |
| `QubesOS/qubes-desktop-linux-common` | An entry name of 164 to 1000 bytes is legal, but the DispVM menu file adds up to 84 bytes. Writing it fails with `ENAMETOOLONG` and the update of the template stops. | Skip such entries with a warning, with a test. | 2 |
| `QubesOS/qubes-desktop-linux-menu` | A launcher of a template without `qubes.StartApp` has the qube name at another place, so starting it in a new DispVM returns an empty command. | Look for the name where that layout has it, with a test. | 2 |
| `QubesOS/qubes-desktop-linux-menu` | A launcher with an unclosed quote in `Exec` raises `ValueError` and leaves a half filled entry. | Fill the entry first and drop the file when that fails, with a test. | 2 |
| `QubesOS/qubes-desktop-linux-manager` | The error dialogs of `qui-domains` pass exception text to Pango markup, so a message with `<`, `>` or `&` shows nothing. | Escape the text, with a test. | 2 |
| `QubesOS/qubes-desktop-linux-manager` | A USB device and a webcam can share a port, and the tray drops whichever entry it finds first. | Compare the device class too, with a test. | 2 |
| `QubesOS/qubes-app-linux-pdf-converter` | A file with no newline is all in the first line, so the rest is empty and the file is refused. | Refuse only when both the first line and the rest are empty, with a test. | 2 |
| `QubesOS/qubes-app-linux-pdf-converter` | A failed OCR page closes the document of the previous page a second time. | Start every page without a document, with a test. | 2 |

The two C repositories have no unit test place, so their checks are harnesses that build the changed functions with the address and undefined behaviour sanitizers. A converter run as root fails one test that expects an unreadable directory, also on the base commit.

## Bundle 2: PCI hiding, preferred memory, NAT MAC and hosts

Three repositories with 7 commits: 6 fixes and 1 test.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-core-agent-linux` | A qube with its own `mac` property gets an ARP filter and a neighbour entry for the default MAC, so the net qube drops its traffic. | Read the MAC address from Xenstore before the NAT setup and use it. | 1 |
| `QubesOS/qubes-core-agent-linux` | On a hosts file with one name per line, the qube name replaced `localhost`. | A lone `localhost` gets the qube name after it. | 1 |
| `QubesOS/qubes-core-agent-linux` | `qubes-setup-dnat-to-ns` ends with an exception when the system bus socket is missing, and `setup-ip` stops with it. | Treat a missing socket like no reply and read `resolv.conf`. | 1 |
| `QubesOS/qubes-core-admin-linux` | A failed unbind or bind of any PCI device except the last goes unnoticed, so dom0 boots with the device still in use. | Check the three writes and stop the boot on Xen. | 1 |
| `QubesOS/qubes-core-admin-linux` | Removing a kernel keeps `default=` in `xen.cfg` pointing at it. | Move `default=` to the newest remaining entry. | 1 |
| `QubesOS/qubes-core-admin` | `pref_mem()` raises the target to 200 MiB after the `maxmem` limit, so a 100 MiB qube gets 200 MiB. | Apply the minimum first and the `maxmem` limit last, with a test. | 2 |

The shell fixes have no fixture, so five harnesses run the real scripts with stand-ins for `ip`, `nft` and the dracut helpers. The PCI fix changes one behavior on purpose: a failure on any listed device now stops the boot on Xen.

## Bundle 3: VPN DNS, qmemman requests and meminfo-writer

Three repositories with 6 commits: 4 fixes and 2 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-core-agent-linux` | A link that routes all queries (`~.`) is ignored, so downstream qubes send DNS queries to the uplink or a global server. | Read the `Domains` property and use only the servers of links with the routing domain `.`. | 1 |
| `QubesOS/qubes-core-qrexec` | `qrexec-agent` does not signal `meminfo-writer` for a process ID above 65535, so `qmemman` gets no statistics. | Keep only the check that stops `kill()` from signalling init or a process group. | 1 |
| `QubesOS/qubes-core-admin` | A stuck balance can set the target of a domain to a negative free-memory number. | Never go below the balance request or the memory the domain holds, with a test. | 2 |
| `QubesOS/qubes-core-admin` | A memory request for a domain that qmemman just learned about ends with `KeyError` or `TypeError` and no answer. | Refresh the domain list in the request handler and read the memory before use, with a test. | 2 |

The second qmemman test still fails with only the handler change, so the `do_balloon_dom()` change is needed too.

## Overlap with open work

No patch repeats an open or merged item. Open work on qmemman balancing in `QubesOS/qubes-core-admin#1006` touches the same test file as Bundle 2 and Bundle 3, so one side needs a rebase after the other. Open work on repeated PCI hide options in `QubesOS/qubes-core-admin-linux#251` edits how the options are read, not the hiding loop. Open work on DNS conntrack cleanup in `QubesOS/qubes-core-agent-linux#711` edits the end of the same DNS script that two bundles change at the top. The two GUI daemon drafts are a different handler and a different bug. Bundle 2 and Bundle 3 apply with `git am` in that order.

## What was and was not tested

All checks ran as unit tests and harnesses on a Linux build host. They fail on the base commits and pass with the patches. No patch ran on a live Qubes OS system, so there was no real NAT qube, dom0 boot, `xen.efi` entry, systemd-resolved, VPN link or balloon driver. The `vchan` libraries are missing on the host, so `qubes-guid` and the GUI agent were not built whole. The fake bus for the VPN test assumes resolved lists `~.` as a single dot.

<details id="models-used">
<summary>Models used</summary>

| Step | Models |
|---|---|
| Desktop, clipboard and converter discovery, Bundle 2 and Bundle 3 review, report review | Gemini 4 Neon |
| Kernel, qmemman and early boot discovery, Bundle 1 review | Gemini 4 Carbon |
| Patches, tests, harnesses and this report | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote patches, tests and report, and Gemini 4 Carbon and Neon reviewed them.
