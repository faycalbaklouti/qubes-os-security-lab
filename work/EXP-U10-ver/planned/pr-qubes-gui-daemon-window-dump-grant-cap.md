# Title
`gui-daemon: cap mapped grant pages per VM and handle gntdev ioctl errors [sec:mid]`

# Target
- Repository: `QubesOS/qubes-gui-daemon` (base branch `main` `4d8c2519ec70`; clean R4.3 `v4.3.20` backport also verified)
- Patch: `/srv/qubes-lab/runs/completion-20261212/EXP-U10-ver/patches/f01-qubes-gui-daemon-grant-cap-main.patch`
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e1282aa45a4a871ecf5efbc12aba4be0330183a/proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/README.md

# PR Body

A single compromised guest can map enough grant pages across multiple unmapped `1x1` windows to exhaust `dom0`'s entire Xen grant maptrack table (`gnttab_max_maptrack_frames=4096`, `1,048,576` handles), blocking new grant mappings for other VMs' windows and `dom0` Xen backends.

Linux `drivers/xen/gntdev.c` enforces `xen_gntdev.limit` (`65,536`) per single `IOCTL_GNTDEV_MAP_GRANT_REF` request only, and `qubes-guid` opens a fresh `/dev/xen/gntdev` fd per window with no per-VM limit across up to `windows_count_limit` (`500`) windows. Xen's 8-bit pin counter caps aliasing of any single grant reference at 64x on PV `dom0` (2 maptrack handles per mapped page, user and kernel PTEs; 128x on PVH). Because Qubes guests raise `xen_gntalloc.limit` to `1073741824`, a guest with 32 MiB (`8,192` distinct refs aliased 64x across 8 unmapped `1x1` windows = `524,288` pages) or 2 GiB of distinct refs can still claim all `1,048,576` PV maptrack entries in `dom0`. Also, `MAX_GRANT_REFS_COUNT` (`98,304`) exceeds `xen_gntdev.limit` (`65,536`), so `ioctl(IOCTL_GNTDEV_MAP_GRANT_REF)` errors currently exit `qubes-guid` via `err(1)` instead of taking the non-fatal `goto ack;` fallback already used for `xcb_shm_attach_fd` errors.

This change tracks simultaneously mapped grant pages per window and per VM (`DEFAULT_MAX_GRANT_PAGES_PER_VM = 131072`, 512 MiB, configurable via `max_grant_pages`), releases the count in `release_mapped_mfns()` and on `xcb_shm_attach_fd` errors, and handles quota refusals and `IOCTL_GNTDEV_MAP_GRANT_REF` failures non-fatally by releasing `inter_appviewer_lock` and sending `MSG_WINDOW_DUMP_ACK`.

Tested on live Qubes OS 4.3.2 PV `dom0` (Xen `4.19.6`, Linux `6.18.66-2.qubes.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, real `Xorg :0` with `shmoverride.so`) and in a Fedora 41 `Xvfb` ASan/UBSan harness against `main` (`4d8c251`): with 128 guest pages (`512 KiB`) aliased 64x across 4 unmapped `1x1` windows, stock mapped 4 `gntdev` VMAs (`8,192` pages / `32.0 MiB`) in `Xorg`; patched with `max_grant_pages=4096` capped `Xorg` at 2 VMAs (`4,096` pages / `16.0 MiB`), refused windows 3-4 with `MSG_WINDOW_DUMP_ACK`, released quota on `MSG_DESTROY`, and mapped a normal `800x600` window cleanly. To protect the shared lab `dom0`, full `1,048,576`-entry maptrack exhaustion was not intentionally triggered. Full proof: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e1282aa45a4a871ecf5efbc12aba4be0330183a/proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/README.md).

<details>
<summary>Live Qubes OS 4.3.2 PV dom0 Xen 4.19 and Xorg :0 /proc/maps trace</summary>

```text
=== ENVIRONMENT (Qubes OS 4.3.2 dom0, boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a) ===
HOST=dom0 GUEST_TYPE=PV
6.18.66-2.qubes.fc41.x86_64
xen_version            : 4.19.6
xen_commandline        : placeholder console=vga,com1 com1=115200,8n1 loglvl=all guest_loglvl=all spec-ctrl=no noreboot sync_console dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
qubes-gui-daemon-4.3.20-1.fc41.x86_64
qubes-gui-dom0-4.3.20-1.fc41.x86_64
xen_gntdev.limit=65536
guest xen_gntalloc.limit=1073741824

=== PART 1: Direct Xen 4.19 PV dom0 /dev/xen/gntdev + /dev/xen/gntalloc probe ===
alloc count=2 ok first_ref=1152 last_ref=154
R1=1152 R2=154
--- Test 1: 1 ref aliased 63x ---
count=63 ioctl ok, mmap ok, first word=0x51b00000
--- Test 2: 1 ref aliased 64x ---
count=64 ioctl ok, mmap ok, first word=0x51b00000
--- Test 3: 1 ref aliased 65x ---
count=65 ioctl ok, mmap FAILED errno=22 (Invalid argument)
--- Test 4: 1 ref aliased 65536x ---
count=65536 ioctl ok, mmap FAILED errno=22 (Invalid argument)
--- Test 5: 2 refs aliased 63x each (126 total) ---
count=126 ioctl ok, mmap ok, first word=0x51b00000
--- Test 6: 2 refs aliased 64x each (128 total) ---
count=128 ioctl ok, mmap ok, first word=0x51b00000
--- Test 7: 2 refs aliased 65x each (130 total) ---
count=130 ioctl ok, mmap FAILED errno=22 (Invalid argument)
--- Test 8: 65537 refs (exceeds xen_gntdev.limit=65536) ---
count=65537 ioctl FAILED errno=22 (Invalid argument)
--- Test 9: two separate gntdev fds in parallel mapping R1 (64x + 1x) ---
count=64 ioctl ok, mmap ok, first word=0x51b00000
second fd mapping 1x R1 while first holds 64x:
count=1 ioctl ok, mmap FAILED errno=22 (Invalid argument)
--- Test 10: two separate gntdev fds in parallel mapping R1 (32x + 32x) ---
count=32 ioctl ok, mmap ok, first word=0x51b00000
second fd mapping 32x R1 while first holds 32x:
count=32 ioctl ok, mmap ok, first word=0x51b00000
--- Test 11: guest allocating 8192 distinct refs (32 MiB) ---
alloc count=8192 ok first_ref=1494 last_ref=8328
--- Test 12: guest allocating 65536 distinct refs (256 MiB) ---
alloc count=65536 ok first_ref=8328 last_ref=65672

=== PART 2: Live qubes-guid + real Xorg :0 /proc/2825/maps (128 guest pages = 512 KiB, 4 unmapped 1x1 windows x 2048 pages = 64x PV amplification) ===
--- BEFORE (stock /usr/bin/qubes-guid 4.3.20-1.fc41) ---
-- Xorg /proc/2825/maps gntdev VMAs during hold --
  VMA #1: 8192 KiB (2048 pages)
  VMA #2: 8192 KiB (2048 pages)
  VMA #3: 8192 KiB (2048 pages)
  VMA #4: 8192 KiB (2048 pages)
  TOTAL gntdev VMAs in Xorg: count=4 pages=8192 (32.0 MiB)
MSG_WINDOW_DUMP for 0x600187(0x1): 1024x2048, type = 0
MSG_WINDOW_DUMP for 0x600188(0x2): 1024x2048, type = 0
MSG_WINDOW_DUMP for 0x60018a(0x3): 1024x2048, type = 0
MSG_WINDOW_DUMP for 0x60018c(0x4): 1024x2048, type = 0
MSG_WINDOW_DUMP for 0x60018e(0xa): 800x600, type = 0

--- AFTER (patched v4.3.20 qubes-guid with max_grant_pages=4096) ---
-- Xorg /proc/2825/maps gntdev VMAs during hold --
  VMA #1: 8192 KiB (2048 pages)
  VMA #2: 8192 KiB (2048 pages)
  TOTAL gntdev VMAs in Xorg: count=2 pages=4096 (16.0 MiB)
MSG_WINDOW_DUMP for 0x600187(0x1): 1024x2048, type = 0
MSG_WINDOW_DUMP for 0x600188(0x2): 1024x2048, type = 0
MSG_WINDOW_DUMP for 0x60018a(0x3): 1024x2048, type = 0
qubes-guid-r43-f01: refusing MSG_WINDOW_DUMP of 2048 grant pages for window 0x3 (currently mapped 4096, limit 4096)
MSG_WINDOW_DUMP for 0x60018c(0x4): 1024x2048, type = 0
qubes-guid-r43-f01: refusing MSG_WINDOW_DUMP of 2048 grant pages for window 0x4 (currently mapped 4096, limit 4096)
MSG_WINDOW_DUMP for 0x60018e(0xa): 800x600, type = 0

=== CLEANUP ===
rpm -V qubes-gui-daemon: []
```

</details>

<details>
<summary>Fedora 41 ASan/UBSan Xvfb trace (main 4d8c251, stock vs patched)</summary>

```text
=== ASan/UBSan Xvfb F01 BEFORE (stock main 4d8c251) ===
Created 0x200005(0x1) ovr=0 x/y 0/0 w/h 800/600
h_stock: ioctl(IOCTL_GNTDEV_MAP_GRANT_REF): No space left on device
[F01-VICTIM-EXIT] exited=1 code=1
Created 0x200005(0xa) ovr=0 x/y 0/0 w/h 1920/1080
Created 0x200006(0x14) ovr=0 x/y 0/0 w/h 1/1
Created 0x200008(0x15) ovr=0 x/y 0/0 w/h 1/1
Created 0x20000a(0x16) ovr=0 x/y 0/0 w/h 1/1
[F01-REG] normal 1080p window mapped=2025 calls=1
[F01-QUOTA] after 3x65536 attempts: total_gntdev_pages_mapped=198633 calls=4
=== ASan/UBSan Xvfb F01 AFTER (clean patched main) ===
[F01-VICTIM] SURVIVED gntdev ENOSPC! tx_len=12 (expected MSG_WINDOW_DUMP_ACK=12)
Created 0x200005(0x1) ovr=0 x/y 0/0 w/h 800/600
h_patched: ioctl(IOCTL_GNTDEV_MAP_GRANT_REF) failed for window 0x1 (470 pages): No space left on device
[F01-VICTIM-EXIT] exited=1 code=0
Created 0x200005(0xa) ovr=0 x/y 0/0 w/h 1920/1080
Created 0x200006(0x14) ovr=0 x/y 0/0 w/h 1/1
Created 0x200008(0x15) ovr=0 x/y 0/0 w/h 1/1
h_patched: refusing MSG_WINDOW_DUMP of 65536 grant pages for window 0x15 (currently mapped 67561, limit 131072)
Created 0x20000a(0x16) ovr=0 x/y 0/0 w/h 1/1
h_patched: refusing MSG_WINDOW_DUMP of 65536 grant pages for window 0x16 (currently mapped 67561, limit 131072)
[F01-REG] normal 1080p window mapped=2025 calls=1
[F01-QUOTA] after 3x65536 attempts: total_gntdev_pages_mapped=67561 calls=2
```

</details>

Written with AI assistance.
