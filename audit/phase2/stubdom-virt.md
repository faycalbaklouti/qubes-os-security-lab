> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [dom0 stability](../../advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-dom0-libvirt-kernel-stubdom-stability.md).

# Phase 2 review: stubdom-linux, core-libvirt, linux-kernel

Scope: read-only review of `qubes-vmm-xen-stubdom-linux` (33cfacf), `qubes-core-libvirt` (7f44946), `qubes-linux-kernel` (74975ed). Paths are relative to `/srv/qubes-lab/repos/`; snippets are verbatim. Patches were read against QEMU v11.1.3, libvirt v12.8.0 and upstream Linux/Xen, where they apply cleanly.

Result: no CRITICAL or HIGH defect; 2 MEDIUM, 7 LOW. None was shown reachable by an unprivileged guest. Submodule dirs (`qemu/gui-agent`, `pulseaudio/gui-agent`, `qrexec`, `usbproxy`) are empty here and were not reviewed.

## Findings

### F1 MEDIUM: `<emulator type>` parse frees `tmp` twice and accepts unknown types
- Class: double free, use-after-free, fail-open policy parse
- Where: `qubes-core-libvirt/0003-libxl-Stubdom-emulator-type.patch:77-83`
```c
+    if ((tmp = virXPathString("string(./devices/emulator/@type)", ctxt))) {
+        def->emulator_type = virDomainEmulatorTypeTypeFromString(tmp);
+        g_free(tmp);
+        if (def->emulator_type < 0) {
+            virReportError(VIR_ERR_CONFIG_UNSUPPORTED,
+                           _("Unknown emulator type '%1$s'"), tmp);
+        }
```
- Root cause: `tmp` is `g_autofree` in `virDomainDefParseXML`; it is freed here, not reset, and not reassigned for about 650 lines. Every `return NULL` in between frees it again inside libvirtd (dom0); the first is at patch 0010, lines 28-31. The error message reads the freed string. The enum has no negative values, so `< 0` is never true with GCC (checked) and nothing returns: an unknown type matches neither stubdom value in `libxl_conf.c`, so the stubdomain request is dropped silently.
- Coverage: `%check` runs the upstream suite (`libvirt.spec.in:1777-1784`), but only patch 0014 touches `tests/`; no fixture has `<emulator type=...>`.
- Fix and test: parse into an `int`; on `< 0` report and `return NULL`; then `g_clear_pointer(&tmp, g_free)`. Negative `libxlxml2domconfigtest` fixtures: `type='bogus'` and `type='stubdom-linux' memory='x'` must fail cleanly under ASan.

### F2 MEDIUM: pciback suspend callback dereferences NULL driver data
- Class: null-pointer dereference (dom0 kernel)
- Where: `qubes-linux-kernel/xen-pciback-pm-suspend.patch:59-63`
```c
+	struct xen_pcibk_dev_data *dev_data = pci_get_drvdata(pci_dev);
+
+	pci_save_state(pci_dev);
+
+	if (dev_data->pm_suspend) {
```
- Root cause: the patch's sysfs handlers check `if (!dev_data)` (lines 132, 191); the callback does not. Upstream `pcistub_seize()` defers init for devices claimed at boot (`xen-pciback.hide=`); if `pcistub_init_device()` then fails, `pcistub_init_devices_late()` leaves the driver bound with NULL drvdata. The next dom0 suspend faults in the noirq phase; `config-qubes:52` sets `CONFIG_PANIC_ON_OOPS=y`.
- Coverage: no tests in the repo (CI is build plus openQA).
- Fix and test: `if (!dev_data) return 0;` after `pci_save_state()`. KUnit case calling the callback with NULL drvdata; openQA suspend run with one hidden device whose init is forced to fail.

### F3 LOW: vchan-socket-proxy adds a `read()` error to the buffer length
- Class: integer/size handling leading to out-of-bounds access (latent)
- Where: `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:345-349,364-366`
```c
            ret = read(state->input_fd, inbuf + insiz, BUFSIZE - insiz);
            if (ret < 0 && errno != EAGAIN)
                exit(1);
            if (verbose)
                fprintf(stderr, "from-unix: %.*s\n", ret, inbuf + insiz);
            if (ret)
                insiz += ret;
            vchan_wr(state->ctrl);
```
- Root cause: on `EAGAIN`, `ret == -1` reaches both uses. Negative precision makes `%s` unbounded (`rootfs/init:212` passes `--verbose`); `insiz` becomes -1, goes to `libxenvchan_write()` as `size_t`, and the next read targets `inbuf - 1`. Fault injection on a byte-identical copy gave `insiz=-1` and write size 18446744073709551615. LOW: a single-reader UNIX socket should not return EAGAIN after `select()`. Upstream Xen has the same code.
- Coverage: none; the repo has no tests.
- Fix and test: handle `ret < 0` first (retry on EAGAIN/EINTR, else exit); `if (ret > 0) insiz += ret`. Test with a stub libxenvchan and `-Wl,--wrap=read` under ASan: inject one EAGAIN, assert `0 <= insiz <= BUFSIZE`.

### F4 LOW: Qubes graphics attributes are formatted outside the element
- Class: serialization logic error
- Where: `qubes-core-libvirt/0009-libxl-add-support-for-qubes-graphic-device.patch:96-101`
```c
+    case VIR_DOMAIN_GRAPHICS_TYPE_QUBES:
+        if (def->data.qubes_gui.domain)
+            virBufferEscapeString(buf, " domain='%s'",
+                                  def->data.qubes_gui.domain);
+        virBufferAsprintf(buf, " log_level='%d'",
+                          def->data.qubes_gui.log_level);
```
- Root cause: in 12.8.0 every other case fills `attrBuf`, and `virXMLFormatElement(buf, "graphics", &attrBuf, &childBuf)` emits the element afterwards. Text written to `buf` lands before `<graphics type='qubes'/>`, so `domain` and `log_level` are lost on every format-then-parse round trip (persistent and status XML, `virDomainDefCopy`). Line 192 then gives libxl a NULL `domname`. Masked when the caller redefines the domain before each start.
- Coverage: no fixture uses `type='qubes'`.
- Fix and test: write to `&attrBuf`; reject a missing `domain` at parse. xml2xml round-trip fixture that must reproduce its input.

### F5 LOW: QEMU xen_pt save-back mask is undefined for 4-byte registers and misaligned
- Class: undefined shift, logic error on a guest-reachable path
- Where: `qubes-vmm-xen-stubdom-linux/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:51,61-64`
```c
+            emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);
+    write_val = val;
+    for (index = 0; index < len; index += emul_len) {
+        emul_len = 0;
+        while (emul_mask & 0xff) {
```
- Root cause: `1 << 32` is undefined; the mask is dword-aligned but consumed from `addr`; `emul_len` is not clamped to `len`; `val` already holds the device-bound value from the handlers. A model of these lines (gcc -O0, -O2) makes no `pci_default_write_config()` call for BAR/ROM writes or for 0x06/2, 0x0d/1, 0x3d/1, and stores 2 bytes for a 1-byte write to 0x04. No out-of-bounds access found; the effect is stale emulated state and mappings.
- Coverage: none.
- Fix and test: mask = `0xFFFFFFFFu >> ((4 - reg->size) * 8)`, shifted by `(addr & 3) * 8` before the loop; clamp `emul_len`; choose explicitly which value is stored. Table test of (addr, len) against expected calls.

### F6 LOW: IGD VBIOS fallback unrefs the device and copies zeros
- Class: reference-count misuse, logic error (IGD passthrough only)
- Where: `qubes-vmm-xen-stubdom-linux/qemu/patches/0016-IGD-fix-undefined-behaviour.patch:67` and `qubes-vmm-xen-stubdom-linux/qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch:87-88`
```c
+        memory_region_unref(&dev->rom);
+    host_vbios = mmap(NULL, bios_size,
+            PROT_READ, MAP_ANONYMOUS | MAP_PRIVATE, fd, vbios_addr);
```
- Root cause: `memory_region_unref()` drops a reference on the owning device; it does not undo `memory_region_init_ram()`, and 0017:96-97 initialises the same `dev->rom` again. `MAP_ANONYMOUS` ignores `fd`, so the copied "host VBIOS" is all zeros.
- Coverage: none.
- Fix and test: `object_unparent(OBJECT(&dev->rom))` on failure; drop `MAP_ANONYMOUS` only after deciding what `/dev/mem` may expose in a stubdom. qtest: failing ROM read, then unplug under ASan.

### F7 LOW: proxy option and descriptor parsing accepts invalid input
- Class: argument validation
- Where: `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:437,458,156-157`
```c
    while ((opt = getopt_long(argc, argv, "m:vs:", options, NULL)) != -1) {
                reconnect_marker_value = strtol(optarg, NULL, 0);
    fd = strtoll(path_or_fd, &endptr, 0);
    if (*endptr == '\0') {
```
- Root cause: usage (line 58) documents `-r` but the optstring lacks `r:` (ran it: "invalid option -- 'r'"). `abc` and `4294967297` pass as markers: no end check, long narrowed to int before the range test. An empty path becomes fd 0; fds are not range-checked before `FD_SET`. `ctrl->blocking` is never set (uninitialised in upstream libxenvchan).
- Coverage: none.
- Fix and test: add `r:`; check `endptr` and range before narrowing; reject empty, negative and `>= FD_SETSIZE` fds; set `ctrl->blocking = 0`. Table test on exit codes.

### F8 LOW: newline framing of the QEMU argv drops empty arguments
- Class: argument quoting / framing
- Where: `qubes-vmm-xen-stubdom-linux/rootfs/init:21` and `qubes-core-libvirt/0003-libxl-Stubdom-emulator-type.patch:221`
```sh
dm_args=$(xenstore-read $(xenstore-list -p "$vm_path/image/dm-argv"|sort))
+            b_info->extra_hvm = g_strsplit(def->emulator_cmdline, " ", 0);
```
- Root cause: `init` joins arguments with newlines and re-splits with `IFS=$'\n'` (lines 187-192): empty arguments vanish and embedded newlines split, shifting the QEMU argv. `g_strsplit` creates empty arguments from doubled spaces. Input is dom0-controlled.
- Coverage: none.
- Fix and test: append each key separately (`set -- "$@" "$(xenstore-read "$k")"`); drop empty tokens in libvirt. Shell test with a fake `xenstore-read`: `-append`, empty, `-x` must arrive as three arguments.

### F9 LOW: kernel-updater.py has no timeout and matches versions by prefix
- Class: resource handling, version filtering logic
- Where: `qubes-linux-kernel/kernel-updater.py:22,32-35`
```python
        r = requests.get(url_releases)
                releases = [rel for rel in releases if
                            rel.startswith(branch_version)]

            latest_upstream = releases[0]
```
- Root cause: the request can hang forever; branch `stable-6.1` also matches 6.12.x and 6.18.x; an empty list raises IndexError. Maintainer tooling; tarballs are still signature-checked.
- Coverage: none.
- Fix and test: `timeout=30`; match `rel == v or rel.startswith(v + '.')`; return None when empty. pytest with a canned `releases.json`.

## Static-analysis triage (`/srv/qubes-lab/reports/static/`)

**stubdom `cppcheck.txt`, 4 warnings:** `vchan-socket-proxy.c:163` (2) and `:198` (2), `%zd` given `size_t`. True, cosmetic; use `%zu`.

**stubdom `sinks.txt`, 33 hits:**
- 22 `/tmp` paths (`rootfs/init`, `rootfs/qubes.SetAudioVM:8`, `helpers/qusb.sh:5,7`): `/tmp` is a private tmpfs mounted at `init:8` and everything runs as root. No race.
- `busybox-1.31.1-stime-fix.patch:19`: no sink. False positive.
- `add-fd.c:45,46` (`sscanf %d`) and `:67` (memcpy of `sizeof(int)`): bounded.
- QEMU patch 0017:99 memcpy: both buffers are `bios_size`. Safe; see F6.
- `vchan-socket-proxy.c:117` memmove: safe only while `insiz >= 0`, broken by F3. `:131`, `:383`, `:391`: bounded by prior reads. `:175`, `:211` strcpy: guarded at 162 and 197. False positive.

**libvirt `sinks.txt`, 49 hits:**
- 11 `virBufferAsprintf` (0003:115; 0005:72,74,80,84; 0009:100; 0010:55,59; 0011:44; 0016:36,40): arguments are enum names or integers. No injection; 0003:115 and 0009:100 fall under F1 and F4.
- 7 `host_machine.system()` in 0018: Meson API. False positive.
- 31 `%dir %attr` and `rpmstatedir` lines in `libvirt.spec.in`: inherited directory modes, none world-writable. No defect.

**kernel:** bandit B113 `kernel-updater.py:22` is true, LOW (F9). `sinks.txt`: `apply-patches:26` `mktemp` is created safely and removed by a trap; `guards:137` `eval {` is a Perl block around `GetOptions`. Both false positives.

## Other observations (not written up as findings)
- libvirt 0006:42,63: `libxl_dominfo d_info` lacks init/dispose; a failed second pause/unpause leaves guest and stubdom in different states. libvirt 0004: restore with `dxml` skips ABI and name/UUID checks.
- `rootfs/init:151-161`: draining `/proc/kmsg` does not hide records from `/dev/kmsg` readers and is not awaited before QEMU starts (upstream kernel source only).
- QEMU patch 0003: kept DMA entries can sit in bucket chains that `xen_invalidate_map_cache_single()` does not walk (not executed).
- `mod-sign.sh:22-30` ignores `sign-file` failures and samples one module; `update-sources:41` and `get-fedora-latest-config:51` truncate `f40` to `4`.
- No defect found in the remaining libvirt and kernel patches, QEMU 0006/0007/0008/0011, `add-fd.c`, or Makefile source verification.
