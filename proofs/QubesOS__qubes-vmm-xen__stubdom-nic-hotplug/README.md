# The proper fix behind QubesOS/qubes-core-admin#1029: libxl and the Linux stubdomain move the emulated NIC's vif with the guest's

Untrusted software in a running HVM whose guest has no Xen PV network driver controls that qube's own traffic (Windows without the Qubes Windows Tools network driver is the common case). When the user moves such a qube to another net qube or cuts it off, its traffic keeps leaving through the old net qube while `qvm-prefs` shows the new value. Users reported this in QubesOS/qubes-issues#6829, which the maintainers labelled `security`. The emulated NIC's traffic goes through the stubdomain's vif, which libxl creates only when it starts the stubdomain; a change of net qube moves the guest's own vif only. The two changes here make libxl remove and add the stubdomain's vif together with the guest's, and make the Linux stubdomain bridge the vif that arrives after boot.

**Result: with both changes, the traffic of a running HVM on its emulated NIC follows a change of net qube and stops when the qube is cut off; without them it keeps flowing through the old net qube, and with the libxl change alone the qube is cut off until it restarts.** PV, PVH and PV-driver HVM qubes change net qubes as before.

## What ships

| | |
|---|---|
| libxl patch | `patches/xen-0001-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hotplug.patch`, on Xen 4.19.6 (applies to 4.22.0 without conflict); written for upstream, no Signed-off-by (the author cannot certify the DCO under a pseudonym) |
| QubesOS/qubes-vmm-xen | one commit on `main` 9b0525df: the patch as `0631-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch` plus its `Patch0631:` line; tree `6f8017498923c7ababc38affc114d85e1a261e3a` (`patches/qubes-vmm-xen-0001-*.patch`) |
| QubesOS/qubes-vmm-xen-stubdom-linux | two commits on `main` 33cfacfd: `rootfs: run mdev in the standard image too`, `rootfs: bridge a vif that appears after boot`; tree `fadc6a4ff72fb72b231c229ceb53dda82a6d57ba` (`patches/stubdom-000[12]-*.patch`) |

Signing the commits changes their hashes but not the trees.

## How it was tested

A bare-metal Qubes OS 4.3.2 host (KSM off; the test is functional, so timing and memory don't matter), dom0 kernel 6.18.64-1, qubes-core-dom0 4.3.53-1, libvirt 10.5.0-3, Xen 4.19.6-7, Linux stubdomain 4.3.4-1. The packages were built the way they ship: xen 4.19.6-7 with `rpmbuild` from the signed source package plus the patch (dist tag `.fix`), in a Fedora 41 container (`build/build-xen.sh`), and the stubdomain 4.3.4-1 from the signed source package's sources plus the two commits (`build/build-stubdom-in-container.sh`), both images. The stock packages are the signed ones from the Qubes repository (`build/official-rpms.sha256`); a stock rebuild of xen (dist tag `.stock`) was built too but not needed, since the signed packages were reinstalled for the reverted arm.

Throwaway qubes, named by role here (the logs carry their unique names, prefixed `e2e-r1029-`): `uplink` (a net qube without uplink, so no packet leaves the host), `net-a` and `net-b` (net qubes behind it, each running an HTTP server on port 8000 for the guest to reach), `test-hvm` (the issue's Linux reproducer: an HVM of the Fedora 44 template with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`, so the guest drives the emulated rtl8139 and takes its address from the stubdomain's DHCP server, as an OS without PV drivers does; standard stubdomain image), `test-hvm-full` (the same with the `stubdom-qrexec` feature, so it uses the full image), `test-hvm-pv` (an HVM whose PV driver unplugs the emulated NIC at boot), `test-pvh` and `test-pv`.

The guest sends one UDP packet per second to 9.9.9.9:9999; an nftables counter per sending qube in each net qube counts what arrives during 20 s (the net qubes have no tcpdump). After each change the test records `xl network-list` of the guest and of its stubdomain, the stubdomain's `device/vif` xenstore entries, the routes and neighbour entries for the guest's address in both net qubes, flushes the guest's ARP cache, fetches a page from the new net qube's gateway address and from the uplink qube two hops away, and renews the DHCP lease. Scripts: `scripts/` (`run.sh` runs the arms under the host's test lock, `r1029.sh` the scenarios, `guest-setup.sh` inside the guest).

The qubesd journal had no unhandled exception in any arm.

## Run 1: the stubdomain tree that ships, and the libxl tree before its last review

Logs: `logs/run1/`. The xen packages of this run were built from the patch one review round earlier (xen tree c39ad2f9, qubes-vmm-xen tree 4d1002d3); the shipped patch differs from it by one removal in the rollback path only (the separate `undo_aodev` member, which the last review asked to drop; `nic_add_undo_guest()` reuses `dm_aodev` instead), a path no live run reaches. Run 2 below repeats every libxl-dependent arm with packages built from the shipped patch.

### The issue's scenario (`test-hvm` on its emulated NIC, running on `net-a`)

| Step | Stock Xen 4.19.6-7 and stubdomain 4.3.4-1 | Both changes | libxl change only (stock stubdomain image) | Stock again |
|---|---|---|---|---|
| `qvm-prefs test-hvm netvm net-b` (exit 0 in every arm) | stubdomain vif stays on `net-a`; 20 packets in `net-a`, 0 in `net-b`; the guest cannot reach `net-b` | stubdomain vif now on `net-b`; 0 in `net-a`, 20 in `net-b`; HTTP from the guest to `net-b` and two hops away: 200, after an ARP flush and a DHCP renewal too | stubdomain vif on `net-b` but not bridged (old image): 0 and 0; HTTP 000 | 21 in `net-a`, 0 in `net-b` |
| `qvm-prefs test-hvm netvm ''` | stubdomain vif stays; 20 packets still arrive in `net-a` | both vifs gone; 0 and 0 | 0 and 0 | 21 in `net-a` |
| `qvm-prefs test-hvm netvm net-a` | 21 in `net-a` | 21 in `net-a`; HTTP 200 | 0 and 0 (cut off until restart) | 21 in `net-a` |
| change while halted, then start | 20 in `net-b` | 20 in `net-b` | 20 in `net-b` | 20 in `net-b` |

The same scenario with `test-hvm-full` (full stubdomain image) and both changes: 20 in `net-a` before, 0 in `net-a` and 20 in `net-b` after, HTTP 200 (`logs/run1/nonet-fix/dom0.log`).

### Must keep working (both changes installed)

| Case | Result |
|---|---|
| `test-pv`, `test-pvh`: change to `net-b`, to none, back to `net-a` while running | packets follow each change (15 or 16 per 15 s in the current net qube, 0 elsewhere), HTTP 200; as with the stock packages |
| `test-hvm-pv` (PV driver unplugged the emulated NIC at boot) | the stubdomain gets the new vif and drops it at once (`device/vif: []`); the net qube's route for the guest stays on the guest's own vif; packets follow each change, HTTP 200 |
| an HVM that was running when the packages were installed (old stubdomain image, stubdomain vif on `net-a`, guest vif on `net-b`): change to none, then to `net-a` | both vifs removed, 0 packets; after the change to `net-a` the new stubdomain vif is not bridged by the old image: 0 packets until the qube restarts |
| an HVM running on netvm none with a stubdomain vif left behind by the stock toolstack: change to `net-b` | libxl logs `stubdomain already has vif 0, replacing it`; the stubdomain's vif is now on `net-b` (old image, so not bridged until restart) |
| `test-hvm` and `test-hvm-full` get a net qube and lose it again while running (run 1 started them on `net-a` because of a quoting mistake in the test, corrected in run 2) | the new vif is bridged and the traffic flows; after the change to none both vifs are gone |

### Decisive lines

Stock packages (`logs/run1/repro-before/dom0.log`):

```
### 20:05:05 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.2 s
    test-hvm-dm   stubdomain domid 4309 vif: backend-domid=4290 state=4   device/vif: [0 ]
  20:05:37 capture 2-after-netvm-fwb: UDP packets to 9.9.9.9:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=20
    in net-b    hvm=0
```

Both changes (`logs/run1/repro-fix/dom0.log`; `net-a` is domid 4290, `net-b` 4291):

```
### 20:21:45 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4323 vif: backend-domid=4291 state=4   device/vif: [0 ]
  20:22:17 capture 2-after-netvm-fwb: UDP packets to 9.9.9.9:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=20
    curl http://10.137.0.14:8000/ (net-b gateway): 200; http://10.137.0.12:8000/ (uplink qube, two hops): 200
### 20:22:20 qvm-prefs test-hvm netvm ''
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4323 vif:  device/vif: []
  20:22:53 capture 3-after-netvm-none: UDP packets to 9.9.9.9:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=0
```

The DHCP server in the stubdomain keeps serving the gateway address the qube started with (`router=10.137.0.13`, `net-a`'s address, after the move to `net-b`); the new net qube answers ARP for it (`proxy_arp` on every vif, the same netback MAC), so the guest's traffic flows. Pinging that gateway address itself through the new net qube is not expected to work.

## Run 2: the shipped libxl tree

Logs: `logs/run2/`. The xen packages of this run were built from the shipped patch (`build/xen-fix-rpms.sha256`; `xen-libs` sha256 `00091318...`), the stubdomain packages are the same as in run 1 (built from tree fadc6a4f). The run repeats every arm that depends on libxl: the stock packages (`stale-before`), both changes (`stale2-fix`, `repro-fix`, `regress-fix`, `nonet-fix`), the libxl change with the stock stubdomain image (`repro-xenonly`) and the stock packages again (`repro-reverted`). Every result of run 1 repeats; the scenario that run 1 got wrong is corrected here. `net-a` is domid 4347, `net-b` 4348.

| Step (`test-hvm` on its emulated NIC, running on `net-a`) | Stock | Both changes | libxl change only | Stock again |
|---|---|---|---|---|
| `qvm-prefs test-hvm netvm net-b` (exit 0 in every arm) | stubdomain vif stays on `net-a`; 21 packets in `net-a`, 0 in `net-b` | stubdomain vif on `net-b`; 0 in `net-a`, 21 in `net-b`; HTTP 200 to `net-b` and two hops away, after ARP flush and DHCP renewal too | stubdomain vif on `net-b`, not bridged: 0 and 0, HTTP 000 | 20 in `net-a`, 0 in `net-b` |
| `qvm-prefs test-hvm netvm ''` | (run as the stale case below) | both vifs gone; 0 and 0 | 0 and 0 | 21 in `net-a` |
| `qvm-prefs test-hvm netvm net-a` | | 20 in `net-a`; HTTP 200 | 0 and 0 | 20 in `net-a` |
| change while halted, then start | | 20 in `net-b` | 20 in `net-b` | 20 in `net-b` |

Must keep working, both changes: `test-pv` and `test-pvh` follow each change (15 or 16 per 15 s, HTTP 200); `test-hvm-pv` drops the new stubdomain vif (`state=-1 device/vif: []`), the route in the net qube stays on its own vif and its packets follow (16 in `net-b`, HTTP 200); `test-hvm-full` on its emulated NIC: 21 in `net-a` before, 0 and 21 after, HTTP 200. The two HVMs left running under the stock packages: `test-hvm` (stubdomain vif on `net-a`, guest vif on `net-b`) loses both vifs on netvm none (0 packets), and its new vif after a change back to `net-a` stays unbridged by the old image (0 packets, until restart); `test-hvm-full` (netvm none with a stale stubdomain vif) gets the stale vif replaced on a change to `net-b` (libxl: `Domain 4352:stubdomain already has vif 0, replacing it`; the vif is on `net-b`, unbridged by the old image).

HVMs started without a net qube (corrected scenario): the guest has no network card at all (`guest NICs: lo`), the stubdomain has no vif and no `br0`; after `qvm-prefs test-hvm netvm net-a` the stubdomain drops the new vif at once (`state=-1 device/vif: []`), the net qube's route for the guest is on the guest's own vif, and netvm none leaves nothing behind. Same with the full image. (Such a guest has no NIC to use until it restarts, with or without these changes: QEMU gets its emulated NIC only at start.)

Decisive lines, both changes (`logs/run2/repro-fix/dom0.log`):

```
### 20:58:14 qvm-prefs test-hvm netvm net-b
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4354 vif: backend-domid=4348 state=4   device/vif: [0 ]
  20:58:46 capture 2-after-netvm-fwb: UDP packets to 9.9.9.9:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=21
    curl http://10.137.0.14:8000/ (net-b gateway): 200; http://10.137.0.12:8000/ (uplink qube, two hops): 200
### 20:58:49 qvm-prefs test-hvm netvm ''
    exit code 0 after 10.3 s
    test-hvm-dm   stubdomain domid 4354 vif:  device/vif: []
  20:59:21 capture 3-after-netvm-none: UDP packets to 9.9.9.9:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=0
    in net-b    hvm=0
```

Stock packages again (`logs/run2/repro-reverted/dom0.log`):

```
### 21:12:50 qvm-prefs test-hvm netvm net-b
    test-hvm-dm   stubdomain domid 4372 vif: backend-domid=4347 state=4   device/vif: [0 ]
  21:13:23 capture 2-after-netvm-fwb: UDP packets to 9.9.9.9:9999 arriving in each net qube during 20 s, by sending qube
    in net-a    hvm=20
    in net-b    hvm=0
```

The host's official packages were reinstalled at the end of each run (`rpm -V` as before the runs), the throwaway qubes removed, and the qubesd journal had no unhandled exception in any arm.

## Not tested

A Windows guest; the MiniOS stubdomain (not installed on the host, opt-in; libxl's change applies to it too: the old vif is removed and the new one stays unused until the qube restarts, by reading the code); a failed stubdomain add (the rollback path was reviewed, not run); USB passthrough through the full image after the change (the image's USB handling is unchanged).

## Checks

- The three commit messages and both branches pass the mechanical checks of the description and code guides with 0 failures and 0 warnings (`checks/`); recorded trees `6f8017498923c7ababc38affc114d85e1a261e3a` and `fadc6a4ff72fb72b231c229ceb53dda82a6d57ba`.
- The patch applies to Xen 4.22.0's `libxl_nic.c`, `libxl_dm.c` and `libxl_internal.h` with offsets; `git am` of the patch file onto RELEASE-4.19.6 gives the branch's tree.
- Every added C line is within libxl's 75 columns; `git diff --check` clean.

Models used: users found the bug (QubesOS/qubes-issues#6829). Claude Fable 5.1 wrote the design, both patches, the test scripts, the fact sheets, this page and the PR texts, and read the live runs. Claude Opus 5.5 placed the queue items, checked file names and made the last fixes to the PR texts and to this line, from 21:27 UTC, after the Fable 5.1 routes stopped answering. GPT 6.3 Astra did every critique round (plan, patch, final tree, cut-only text). No refusal fallback answered any step.

Written with AI assistance: users reported the bug, and AI models wrote the patches, the tests and this page and ran the tests on a bare-metal Qubes OS 4.3.2 host, with no check by hand.

<!-- models: QubesOS/qubes-vmm-xen-stubdom-linux -->
## Models used for each step of QubesOS/qubes-vmm-xen-stubdom-linux

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | users (QubesOS/qubes-issues#6829) |
| design | Claude Fable 5.1 (anthropic/claude-fable-5-1) |
| patch | Claude Fable 5.1 (anthropic/claude-fable-5-1) |
| tests | Claude Fable 5.1 wrote the test scripts; the scripts ran on the bare-metal host and Claude Fable 5.1 read the runs |
| review | GPT 6.3 Astra (openai/gpt-6.3-astra): plan, patch and shape rounds |
| text | Claude Fable 5.1 via prose_writer.py; hold fixes by Claude Opus 5.5 (anthropic/claude-opus-5-5, this hold-fix session) |
| text review | GPT 6.3 Astra (openai/gpt-6.3-astra): cut-only prose rounds 1 and 2 (/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-admin-1029-stubdom-body/round-2) |
| holdfix plan review | GPT 6.3 Astra (openai/gpt-6.3-astra): /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-admin-1029-holdfix-plan/round-1 and round-2 |
| proof page | Claude Fable 5.1; the model line fixed by Claude Opus 5.5 |
| queueing | Claude Opus 5.5 (anthropic/claude-opus-5-5): the closing span of the first session from 21:27 UTC, after both Fable 5.1 routes returned 404 (availability fallback, not a refusal), and this hold-fix session |
| refusal fallback | none answered any step |
<!-- /models: QubesOS/qubes-vmm-xen-stubdom-linux -->

<!-- models: QubesOS/qubes-vmm-xen -->
## Models used for each step of QubesOS/qubes-vmm-xen

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | users (QubesOS/qubes-issues#6829) |
| design | Claude Fable 5.1 (anthropic/claude-fable-5-1) |
| patch | Claude Fable 5.1 (anthropic/claude-fable-5-1) |
| tests | Claude Fable 5.1 wrote the test scripts; the scripts ran on the bare-metal host and Claude Fable 5.1 read the runs |
| review | GPT 6.3 Astra (openai/gpt-6.3-astra): plan, patch and shape rounds |
| text | Claude Fable 5.1 via prose_writer.py; hold fixes by Claude Opus 5.5 (anthropic/claude-opus-5-5, this hold-fix session) |
| text review | GPT 6.3 Astra (openai/gpt-6.3-astra): cut-only prose rounds 1 and 2 (/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-admin-1029-vmm-xen-body/round-2) |
| holdfix plan review | GPT 6.3 Astra (openai/gpt-6.3-astra): /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-core-admin-1029-holdfix-plan/round-1 and round-2 |
| proof page | Claude Fable 5.1; the model line fixed by Claude Opus 5.5 |
| queueing | Claude Opus 5.5 (anthropic/claude-opus-5-5): the closing span of the first session from 21:27 UTC, after both Fable 5.1 routes returned 404 (availability fallback, not a refusal), and this hold-fix session |
| refusal fallback | none answered any step |
<!-- /models: QubesOS/qubes-vmm-xen -->

<!-- models: QubesOS/qubes-core-admin#1029 -->
## Models used for each step of QubesOS/qubes-core-admin#1029

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code reading, decision, plan, fact sheet, two edits of the draft before the council round, queue item | anthropic/claude-opus-5-5 |
| plan critique, rounds 1 and 2 | openai/gpt-6.3-astra |
| reply text | anthropic/claude-opus-5-5 (prose_writer.py) |
| cut-only round 1 (cut and reader) | openai/gpt-6.3-astra |
| the fixes and tests the reply reports (QubesOS/qubes-vmm-xen#231, QubesOS/qubes-vmm-xen-stubdom-linux#78) | anthropic/claude-fable-5-1, reviewed by openai/gpt-6.3-astra |
<!-- /models: QubesOS/qubes-core-admin#1029 -->
