# Linux mainline re-check of our Xen/USB-IP kernel patches (10 December 2026)

## Bottom line

- **Both bugs we proved live on Linux 6.18.64 are already fixed in Linus' mainline tree.** They were fixed on 9 December 2026 as Xen security advisories XSA-544 (blkback/events use-after-free, our `11315`) and XSA-546 (netback multicast list race, our `11328a`). The related netback hash-cache `BUG_ON` (our `11328c`) is fixed as XSA-547.
- **No live-proven kernel bug from our set is still open on mainline.** The patches that are still open (`11328b`, `11329a`, most of `11329b`, and others) have only source-level or model evidence. Traces 27, 34 and 35 are post-fix runs; they do not show a pre-fix failure.
- **None of these upstream fixes is in 6.18.66**, the kernel Qubes R4.3 currently ships. Qubes users stay exposed until the stable/XSA backports land.
- **Our tracker patches cannot be sent upstream as they are.** They have no `Signed-off-by:`, they are authored by an AI bot identity, and they use `Fixes: #<qubes issue>` instead of a commit ID. Mainline rules forbid an AI agent from signing off; a human must review, sign off with a known identity, and send.

## 1. What was checked

| Item | Value |
|---|---|
| Tree | `torvalds/linux.git` `master` |
| Commit | `07aa4b02beee4a457f4d96b3a26d1a51faa2538f` (`v7.4-rc6-40-g07aa4b02beee`, committed 9 Dec 2026 16:29 -0800) |
| Fetched | 10 Dec 2026. First `--depth=50`, then deepened to `v6.18` for history. A separate blob-less history clone (GitHub mirror, same commit IDs) was used only to look up `Fixes:` commits. |
| Stable reference | `v6.18.65` and `v6.18.66` tags from `stable/linux.git`, compared file by file |
| Patches checked | All 37 in-tree kernel patches: 14 in [`patches/verified/linux-kernel/`](../../patches/verified/linux-kernel/README.md), 10 in-tree ones in [`patches/verified/saturation/s3-linux-kernel/`](../../patches/verified/saturation/s3-linux-kernel/), and 13 in [`patches/verified/post-saturation/p2-linux-618/`](../../patches/verified/post-saturation/p2-linux-618/README.md). The 10 out-of-tree and packaging files in `s3-linux-kernel/` (`v4l2loopback`, `dummy_psu`, `u2mfn`, the Qubes spec patch) do not target `linux.git` and were skipped. |
| Not done | No mainline kernel was booted. No dom0 or lab VM was touched. Nothing was emailed or pushed. |

## 2. Live-proven bugs: status on mainline

| Our patch | What breaks (plain English) | Live evidence we have | Mainline status | Upstream fix |
|---|---|---|---|---|
| `11315` blkback + events UAF | A guest can make dom0 free its virtual-disk device object while event-channel IRQs still point at it. | **Live pre-fix:** Trace 17 (kprobe-matched post-free calls on 6.18.64). Post-fix: Trace 34 (6.18.65-patched). | **FIXED** (XSA-544) | `d03e35d8317a` xen/events: take xenbus device reference for events. `9a4a429a9682` xen/blkback: avoid freeing xenbus-device before end of use. Merged by `a05103f55401` (Merge tag 'xsa544-tag'), 9 Dec 2026. |
| `11328a` netback multicast lock | A networked qube can corrupt the multicast list in its NetVM's kernel through two queues at once. This crashes the NetVM. | **Live pre-fix:** Trace 25 (`list_del corruption`, kernel panic on 6.18.64). Post-fix: Trace 27 (2 x 10,000 rounds clean). | **FIXED** (XSA-546) | `eefd1a52182c` xen-netback: serialise multicast filter list updates across queues. It builds on `bfddc420afe8` (XSA-527, defers the list free until after teardown). |
| `11328c` netback hash cache | Reconnecting without, then with, a control ring can hit `BUG_ON(vif->hash.cache.count)`. | Source and ASan model only. Trace 27 is a post-fix run. | **FIXED** (XSA-547) | `d369d8cad458` xen-netback: reset the hash configuration when the control ring goes away. |

Notes:

- Upstream `9a4a429a9682` takes the device reference in `connect_ring()` and drops it in `xen_blkif_disconnect()`. Our patch took it in `probe()` instead. Both close the path seen in Trace 17, because the rings and IRQs exist only after `connect_ring()`. Our extra `rebind_evtchn_irq()` change is not needed on mainline. Its only callers (`hvc_xen.c`, `xenbus_comms.c`) bind IRQs without a xenbus device.
- Upstream uses a plain `spin_lock()` for the multicast list where we used `spin_lock_bh()`. Both update paths run only from NAPI poll, so the plain lock is enough.
- None of the XSA-544…547 commits carries a `Reported-by:` tag. `eefd1a52182c` and `d369d8cad458` were authored by Jiwoo Kim. We cannot tell from the tree whether our report played any part.
- `eefd1a52182c` and `d369d8cad458` carry `Cc: stable`. The XSA-544 and XSA-545 commits do not. **None of them is in `v6.18.66` or `v6.18.67`** (checked on 10 Dec 2026). On 10 Dec 2026 we sent an `Option 2` stable backport request for XSA-544 (`d03e35d8317a`, `9a4a429a9682`) to `stable@vger.kernel.org` — confirmed queued by Greg KH (`"Now queued up."`) the same morning — and opened PGP-signed Qubes kernel PRs [`qubes-linux-kernel#1426`](https://github.com/QubesOS/qubes-linux-kernel/pull/1426) (**merged** by `@marmarek` into `7.3.7-2` on `main` and `6.18.66-2` `0cc679f494` on `stable-6.18`, closing `#11315`) and [`qubes-linux-kernel#1427`](https://github.com/QubesOS/qubes-linux-kernel/pull/1427) (`@marmarek` applied XSA-546 directly in `7.3.7-2` / `6.18.66-2` `57f9b7d155`, while DoS-only XSA-547 follows normal `stable` updates; all `34/34` remaining verified kernel patches build cleanly on `6.18.66-2` with `-Werror` in [Trace 52](../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt)).

## 3. Every in-tree patch against mainline

`git apply --check` was run per patch on master. Where it failed, `patch --dry-run -F3` and `git apply --3way` were used to find out whether upstream had changed the same lines or only nearby code.

### 3a. Already fixed upstream (5)

| Patch | Upstream commit |
|---|---|
| `linux-kernel/11315` | `d03e35d8317a` + `9a4a429a9682` (XSA-544) |
| `linux-kernel/11328a` | `eefd1a52182c` (XSA-546) |
| `linux-kernel/11328c` | `d369d8cad458` (XSA-547) fixes the `BUG_ON`. Our extra hunks (key bounce buffer, cache-size changes at runtime) are unproven hardening, not a fix for a shown bug. |
| `s3/S3-02-K2` pciback config offsets | `dfcc1c2997ba` xen/pciback: fix config space access validation (XSA-545) |
| `p2/0006` gntdev `copy_to_user()` deadlock | `7620a997e485` xen/gntdev: fix deadlock between map ioctl and mmap (also in 6.18.66) |

### 3b. Partly fixed upstream (5)

| Patch | Fixed part (commit) | Still open on master |
|---|---|---|
| `linux-kernel/11329b` blkfront | Split-request double completion on resume: `5d72720365f9` | Stale `grants_used[]`/`indirect_grants[]` pointers, discard shadows and split halves in `blkif_free_ring()`, bounce-page deferral |
| `linux-kernel/11329c` usbip-core | ISO out-of-bounds in `usbip_pad_iso()`/`usbip_recv_iso()`: `74a2287209a8`, `591c1d972d8f`, `1897852293fa` | Our extra checks (OUT-pipe skip, monotonic frames, `usbip_recv_xbuff()` length) are unproven hardening |
| `s3/0005` gntalloc | Unsigned counters: `51d111301a3a` | `add_grefs()` page leak and `gref_size` underflow on failure. With unsigned counters, the underflow now wraps to a huge value. |
| `s3/0001` netback control ring | `ctrl_irq` unbound before hash reset: `d369d8cad458` | No `RING_REQUEST_PROD_OVERFLOW()` check in `xenvif_ctrl_action()` |
| `s3/0002` netback hash mapping | Hash reset on disconnect: `d369d8cad458` | Bounce buffer and validation of guest mapping entries |

### 3c. Still open; the patch applies cleanly to master (17)

`11328b` (netback `xdp-headroom`), `11329a` (netfront RX double fetch), `11331f` (pciback `op_work` flush), `s3/0003` (privcmd `mremap`), `s3/0006` (xenbus transaction end), `s3/0007` (blkback ring activation), `S3-01-K1` (usbip `stub_rx`), and `p2/0001`, `0002`, `0003`, `0005`, `0007`, `0009`, `0010`, `0011`, `0012`, `0013`.

### 3d. Still open; needs a rebase because nearby code changed (9)

| Patch | Why it does not apply |
|---|---|
| `11329d` vhci | `vhci_urb_enqueue()` context differs |
| `11331b` gntalloc | `kmalloc_obj()` conversion |
| `11331c` gntdev | Map ioctl rewritten by `7620a997e485`; allocator helper conversion |
| `11331d` evtchn | `delayed_free_irq()` context changed by XSA-544 |
| `11331e` privcmd | `CONFIG_XEN_AUTO_XLATE` removed (`4d3d4ee612e2`). `24daca4fc07f` (XSA-487) fixes a different privcmd bug (VMA split). |
| `11331g` scsiback | Context drift only (3-way apply is clean). `ca978f8a93d4`/`66aefc277ebb` fix other paths. |
| `s3/0004` gntdev-dmabuf | Context drift only (3-way apply is clean) |
| `p2/0004` usbip | `kmalloc_objs()` conversion |
| `p2/0008` pciback AER | Stacks on `11331f` (same function) |

### 3e. Not applicable to mainline (1)

`s3/S3-05-K3` patches Qubes' own `xen-pciback-pm-suspend.patch`, which mainline does not have.

## 4. Build and `checkpatch.pl` checks on three still-open source/model patches

**No live-proven bug remains open,** so strictly there was nothing to run here. The checks were still run on the three still-open items from the `11328`/`11329` set, to show where they stand. **These are drafts, not submissions.**

Branch `mainline-check-open` in `wt-open/` (base `07aa4b02beee`). Files are in `drafts-unsigned/`.

| Draft | Source | `git apply --check` | `checkpatch.pl --strict --no-signoff` | `KCFLAGS=-Werror` build |
|---|---|---|---|---|
| `0001` xen-netback: bound frontend xdp-headroom and use one headroom per skb | `11328b` unchanged | OK | 0 errors, 0 warnings, 0 checks | `xen-netback.o` OK |
| `0002` xen-netfront: do not read RX continuation responses twice | `11329a` unchanged | OK | 0 / 0 / 0 | `xen-netfront.o` OK |
| `0003` xen-blkfront: fix grant bookkeeping in ring cleanup | `11329b` minus the resume hunk already fixed by `5d72720365f9` | OK | 0 / 0 / 1 CHECK (paren alignment; aligning it would exceed 100 columns) | `xen-blkfront.o` OK |

How these checks were run:

- Commit messages were rewritten in kernel style. They have no `Signed-off-by:`, an AI-assistance note, and real `Fixes:` IDs:
  - `1c9535c701fb` ("xen networking: add XDP offset adjustment to xen-netback")
  - `8446066bf8c1` ("xen/netfront: read response from backend only once")
  - `6c5aa6fc4def` ("xen networking: add basic XDP support for xen-netfront")
- Default `checkpatch.pl` reports one expected `ERROR: Missing Signed-off-by` per patch. A human must add it.
- In the shallow tree, the `Fixes:` IDs show as "unknown commit". Running with `GIT_DIR=linux-history.git` resolves them (`checkpatch-drafts-fullhistory.txt`).
- Build: GCC 13.3, x86_64 defconfig plus Xen dom0/backend/frontend and USB/IP options as modules (`build/xen-frag.config`). The targets were `drivers/block/xen-blkback/`, `drivers/block/xen-blkfront.o`, `drivers/xen/` (includes `events/`), `drivers/net/xen-netback/`, `drivers/net/xen-netfront.o`, `drivers/usb/usbip/` and `arch/x86/xen/`. Results: unpatched master gave 0 warnings and exit 0; patched gave 0 warnings and exit 0 (`build/baseline-build.log`, `build/patched-build-final.log`). This also compiles the upstream XSA-544 code in `events_base.o` and `xen-blkback`. Objects were built; `modpost`/`.ko` linking was not run.
- `get_maintainer.pl` output is in `get-maintainer-drafts.txt` and `get-maintainer.txt`:
  - `0001` (netback): Wei Liu, Paul Durrant, netdev maintainers, and the XDP maintainers (keyword match). Lists: xen-devel, netdev, bpf.
  - `0002` (netfront): Juergen Gross, Stefano Stabellini, netdev maintainers, XDP maintainers. Lists: xen-devel, netdev, bpf.
  - `0003` (blkfront): Roger Pau Monné, Juergen Gross, Stefano Stabellini, Jens Axboe. Lists: xen-devel, linux-block.

Why the drafts are not ready to send:

1. No runtime test on mainline and no pre-fix reproducer for any of them. Their only evidence is source review and ASan models built from 6.18.65 code. `coding-assistants.rst` step 3 and `security-bugs.rst` both say reports without a reproducer are likely to be ignored.
2. `0002` mixes two fixes (single fetch, XDP bounds). `0003` mixes at least four (stale grant pointers, discard shadows, split halves, bounce-page deferral, `sector_size` parsing). `0003` also adds a bare `{ }` block in `blkfront_connect()` that reviewers will likely reject. `submitting-patches.rst` "Separate your changes" requires one logical change per patch. Each split patch needs its own `Fixes:` tag. For the bounce-page part of `0003`, `2400617da7ee` ("xen/blkfront: force data bouncing when backend is untrusted") is a candidate origin. It was **not** confirmed, and the other parts have no candidate yet.
3. netdev fixes must be marked `[PATCH net]` (`maintainer-netdev.rst`).

## 5. What the mainline rules say (as of `07aa4b02beee`)

| Rule | Source in `Documentation/process/` | What it means for us |
|---|---|---|
| "AI agents MUST NOT add Signed-off-by tags. Only humans can legally certify the DCO." | `coding-assistants.rst` | No tracker patch may be sent under the `sisyphus-dev-ai` identity. A human reviews, signs off, and takes responsibility. |
| `Signed-off-by:` must use "a known identity (sorry, no anonymous contributions.)" | `submitting-patches.rst`, DCO section | The current text asks for a *known identity*. It does not say "real legal name". A pseudonym a person uses consistently and publicly fits the wording. An anonymous or bot identity does not. `Co-developed-by:` must be followed by that person's own `Signed-off-by:`, so an AI cannot be a co-developer either. |
| No `Assisted-by:` tag | `1e035297ffda` "docs: remove Assisted-by references" (14 Oct 2026) | Disclose tool use in the changelog or cover letter instead (`generated-content.rst`: which tools, which parts, how tested). |
| `Fixes:` takes a 12+ character commit ID and subject | `submitting-patches.rst` | `Fixes: #11328` is invalid. Link the Qubes issue with `Link:` or `Closes:` (public URL). |
| AI-found bugs must be treated as **public** | `security-bugs.rst` (`7223b970e1c7`, 27 Nov 2026) | No private embargo via `security@kernel.org`. Send the fix publicly to maintainers and lists, with a commit message that does not explain how to exploit the bug. |
| Never post a reproducer or exploit publicly; share it privately with maintainers | `security-bugs.rst`, `threat-model.rst` | **Conflict:** our GitHub repo already publishes reproducers. Treat this as something to fix, or at least to disclose. |
| Report must name a stable version (commit ID or exact version), not "latest" or a distro kernel | `security-bugs.rst` | Cite `v7.4-rc6-40-g07aa4b02beee` or a kernel.org stable tag, not "6.18.64-1.qubes". |
| Plain text only: no Markdown, HTML, attachments or archives; concise; facts only | `security-bugs.rst` | Do not paste advisories from the repo into email. |
| First report: send only one, wait for confirmation; Cc the security team on a first *private* report; never Cc `security@kernel.org` on a public message | `security-bugs.rst` | Applies if anything is reported privately. |
| One logical change per patch; `checkpatch.pl` clean; maintainers from `get_maintainer.pl` | `submitting-patches.rst`, `coding-assistants.rst` steps 5–7 | Drafts meet the checkpatch and build parts only (see section 4). |
| State what could not be done (no build, no test, no reproducer) | `coding-assistants.rst` step 8 | Put this in each patch's notes below `---`. |
| Bug in mainline already → ask stable by email with commit ID (Option 2) | `stable-kernel-rules.rst` | The way to ask for the XSA-544 pair in 6.18.y, if it is still missing after the XSA process. |


## 6. Caveats

- "Fixed upstream" means the mainline source now contains a fix for the same root cause, judged by reading the code and commit messages. No mainline kernel was booted and no live test was re-run.
- "Still open" means the mainline code still contains the pattern our patch changes. For everything except `11315` and `11328a`, that pattern was never shown to fail on a running system.
- The `Fixes:` IDs in the drafts were found by reading `git log` on the touched files. `1c9535c701fb` was checked line by line (it added the headroom clamp and the offset use). `8446066bf8c1` was checked to leave a second `RING_COPY_RESPONSE()` in `xennet_fill_frags()`. `6c5aa6fc4def` is the commit that added netfront XDP.
- The host builds used a generic x86_64 config, not the Qubes kernel config.
