# EXP-U16 covered-clean: every audited downstream file, with its sha256 at the audited head

Each row is one file as it exists at the head named in the section title (checked against `git ls-remote` on 12 Dec 2026, 23:17 UTC). `clean` means read line by line against the Qubes threat model with no defect found; the reason names the guard or the fact that settles it. Rows marked `tracker ...` or `excluded` are defects that were already filed before this lane and are not repeated here. Submodules (`qrexec`, `usbproxy`, `gui-agent`) are separate repositories; only their pinned commits are listed.


## QubesOS/qubes-vmm-xen `release4.3` at `9a0e6ec386ae5e0960a63c665147bf8c67abe0b7` (84 files)

| File | sha256 | Verdict | Why |
|---|---|---|---|
| `0200-EFI-early-Add-noexit-to-inhibit-calling-ExitBootServ.patch` | `dcbb99b543b9c08d2772ed545a3fbcc434c8aa18e5644940e07c8a4c103aaf75` | clean | boot-time EFI option, only the admin's EFI command line reaches it |
| `0201-efi-Ensure-incorrectly-typed-runtime-services-get-ma.patch` | `d2571a282d5ab7666145ca71c6fd64ce0ea17500c76a6c5f8a4cacaca90506e9` | clean | boot-time EFI memory-map handling; input is firmware |
| `0202-Add-xen.cfg-options-for-mapbs-and-noexitboot.patch` | `c8e0b0fb875181da87e4076b53ea793495fde958fecb98de72ef3d56b024e473` | clean | two boolean options from the admin's xen.cfg |
| `0203-xen.efi.build.patch` | `ef5df57e20915a3f94bfd0a65a08bf5af3a1a4d4aa94939132d8c596a1b86f87` | clean | linker flags only |
| `0300-xen-list-add-LIST_HEAD_RO_AFTER_INIT.patch` | `d75bfc5ca21a6034b7325d59e6ea58f706e645e1cb98806eddc1bf42cfc7c130` | clean | one macro |
| `0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` | `63c2a2cb1ed08001b262f375f2179e17d5669fb2699f8defb14e087bf19e4f92` | finding-02 + tracker C-01 | sub-page r/o MMIO backport: HVM writes are never emulated on AMD (svm.c passes gla=~0, finding-02); missing `+ offset` on Intel (C-01). Opt-in `dbgp=xhci,share=yes` |
| `0302-drivers-char-Use-sub-page-ro-API-to-make-just-xhci-d.patch` | `e9a7e558ffe8ab2e618773ca1c75426c5497acaf43b63dc1fcb0009ed53fad27` | see 0301 | only caller of the 0301 API; falls back to whole-device r/o when registration fails |
| `0304-x86-time-do-not-kill-calibration-timer-on-suspend.patch` | `66df3013b58bb92e224b688b8573a8447974753dd9a6d32dfe0547387eb467a8` | clean | upstream backport, `kill_timer` -> `stop_timer` |
| `0305-x86-time-use-native-TSC-scaling-factors-when-TSC-is-.patch` | `5bba38bac0b48d7030efd9db41ed72e8f9fd0bea582062c4b143768cccdd096c` | clean | upstream backport; per-CPU scale only when the guest TSC is native |
| `0306-drivers-char-add-timeout-for-XHCI-console-cable.patch` | `8fd64465dfd1811d744b06fb797c59fdf7f5ad6c9dcbe73fa86553d1d2593174` | clean | bounds a boot-time busy wait to about 1 s |
| `0307-drivers-char-Add-several-newer-PCI-IDs-for-Intel-LPS.patch` | `5e99cb5e0e9efdf9f7c0b511a97c87904e69c7e1adbcd71d64e298394027b957` | clean | PCI ID table entries only |
| `0500-xsa515.patch` | `748cb5c7351517ac1813140ae6ceb22bee6f4852f9153323680c026a822511df` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) (only the trailing signature line differs) |
| `0501-xsa523-1.patch` | `87562e68c584dcc6b568348e7ba6cfde592798cb89f372364792afda65aa6895` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0502-xsa523-2.patch` | `9cd4e76fa3587f491f5bb0f895f375fcf24df8bd9bdf602c343081e7411b92f0` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0503-AMD-IOMMU-allocate-at-least-one-spare-device-table-e.patch` | `74d593768da3b9303b984d3f65439510138c8d1ccd2ed84b9abc2867881dfee5` | clean | XSA-524, same +/- lines as the current xsa524.patch |
| `0504-x86-spec-ctrl-Rename-tsa_calculations.patch` | `75244cdaaac4913fbbe82fe744376caa6a46de7919b0d9c47842c09d69da2562` | clean | XSA-525, same +/- lines as xsa525-4.19-1 |
| `0505-x86-spec-ctrl-Extend-TSA-SQ-L1-mitigations-to-Zen5-C.patch` | `a15f1e3969d6eed773391ff67b3f6f99c482f7ba35af10ba7cc064ec65b01492` | clean | XSA-525, same +/- lines as xsa525-4.19-2 |
| `0506-x86-spec-ctrl-Mitigate-the-new-TSA-Fill-variant.patch` | `e89387846ef47204159c0d9d023c38fcd6bf14ddf9c96c633add89c136f09559` | clean | XSA-525, same +/- lines as xsa525-4.19-3 |
| `0507-xsa535-1.patch` | `42083890ae0518a4aa8b786d291791bb449405044f47afdbd55a5fd2f1933dd4` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0508-xsa535-2.patch` | `cc0adac0222471f599c88f79109fd84d75849daf69b9f106102e28d2eb38ad14` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0509-xsa535-3.patch` | `9c1e52c6f4f3f97c081793bbf6d722ac94276195067265a3c415a7396a9b2714` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0510-xsa543.patch` | `a924832f34b19ebc90966fd091570d662b3c1e4532c5138146259a47535b0b4f` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0600-libxl-create-writable-error-xenstore-dir.patch` | `f2d5f6f35c36ac86aadb704cb23ab3d000146748d09c1274706fb8efc0e4c497` | clean | creates `error/` in the guest's own home with the same `rwperm` as `data/`; xenstored quota applies |
| `0601-libxl-do-not-wait-for-backend-on-PCI-remove-when-bac.patch` | `9a034d2a4c591e719d5064331f482fad7080e099da2b0fdea3accded66d9e79a` | clean | reads pciback `state`, written only by dom0's backend |
| `0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch` | `cda12326472c9210e60e089783193747c410c3ec088363c2e5c61eb65bda6db1` | clean | on Linux `xengntshr_unshare()` is the same `munmap()` of the same length and does not dereference the handle |
| `0603-x86-time-Don-t-use-EFI-s-GetTime-call-by-default.patch` | `0e1b4184824506b4ca62feabec7ea9ac372175742acdaf37105c59de3eeb1756` | clean | compiles out the EFI GetTime call |
| `0604-libxl-automatically-enable-gfx_passthru-if-IGD-is-as.patch` | `2913ab1ee651f7bcb28cd03186468d7853d851e1a77ad88e9ea21e857c9626bc` | clean | auto-enables gfx_passthru for an assigned IGD, so every IGD passthrough qube reaches the 1017 code (tracker 08-LOW item 6) |
| `0605-autoconf-fix-handling-absolute-PYTHON-path.patch` | `11ca79952d4b9132c81c2dd321edd32f0765f0e31a3165482411532a7aefde51` | clean | build only |
| `0606-libxl-do-not-require-filling-backend_domid-to-remove.patch` | `b6416a60b1e2105e379373d81462c1c8c05bef7630de688ca9ccb05ecba904ee` | clean | backend path read from the dom0-only `/libxl/` tree |
| `0607-libxl-add-pcidevs-to-stubdomain-earlier.patch` | `fd0856b37de3f028ffe5b52b8d30f796fcd4238216bc8d61280d8ddb98ae613e` | clean | seize/assignable checks and reset still run once, on the stubdom attach, for the same device list |
| `0609-vchan-socket-proxy-add-reconnect-marker-support.patch` | `265bcf36082e400713c79ddbe72e10cd132c443045ae3d237bf6de7bec842e78` | clean | marker scan of stubdom output only lets a stubdom drop its own QMP connection; memmove sizes stay within BUFSIZE; QMP JSON never contains a raw 0x01 |
| `0610-tools-libxl-enable-in-band-reconnect-marker-for-stub.patch` | `310dd9348db1e7101fbd9042b4a6bdf0b77efe52dc824d7503e880b91e8d6b5a` | clean | argv sized 7 for 6 arguments plus NULL |
| `0611-libxl-Add-a-utility-function-for-domain-resume.patch` | `c93e161c0506e2ff4c926b27232206befd8a268cde70dbc4e1585003bec32fe4` | clean | refactor |
| `0612-libxl-Properly-suspend-stubdomains.patch` | `74695a2b01f5a3ec4c692fbcd1c1b9f2204bf92ad6dfcf6e98e75baf56991797` | clean | stubdom id from guest-read-only `image/device-model-domid`; a stubdom that never suspends hits the 60 s timeout of its own qube |
| `0613-libxl-Fix-race-condition-in-domain-suspension.patch` | `7c6c169edfd8d5d91d75ad8e0c8cfa663880aa151602337fcaf0fdbde28f9e82` | clean | rechecks the guest before declaring a timeout; both paths stop `pvcontrol` |
| `0614-libxl-Add-additional-domain-suspend-resume-logs.patch` | `f7778a23abb7e250480ed5ca07206a2bf6baaee91d02b17e05b6b826c03b5b12` | clean | log lines only |
| `0615-libxl-workaround-for-Windows-PV-drivers-removing-con.patch` | `680c56f93535915e0e87f534d015c0813b92354d80c6e1e811185c3869a5ac06` | clean | recreates `control/shutdown` owned by the same guest; dom0 bypasses node permissions |
| `0616-libxl-check-control-feature-before-issuing-pvcontrol.patch` | `9bc687bd897387ea9a726561151070528dea909ca9905179352fcd135fdecf0b` | clean | guest-written `control/feature-*` can only make libxl refuse a request to that same guest |
| `0617-tools-kdd-mute-spurious-gcc-warning.patch` | `a27785fc857a7fed31c36e5fcc23edbc05d15d66ab7b97529ba4d2a876519660` | clean | pragma only |
| `0618-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` | `a0c90378bdf57ca25dc7d25368b49d3baf001e6d798ff80f820fdca4e3caa491` | clean | removes a forced dom0 QEMU (less dom0 attack surface) |
| `0619-libxl-Allow-stubdomain-to-control-interupts-of-PCI-d.patch` | `9c43c10ef752463e8e93c6517af042f20a20194686e76d121cc1703d5995bc52` | clean | pciback `allow_interrupt_control` for the stubdom that already proxies the device's config space |
| `0620-Validate-EFI-memory-descriptors.patch` | `6c0c2fc30fa30b00be208d653ce6643a1d0bc31f84d065ea30c4f2efc3724557` | clean | boot-time firmware input; rejects misaligned and overflowing descriptors |
| `0621-x86-mm-make-code-robust-to-future-PAT-changes.patch` | `d272671168de850389878a092a08af7e9e95c6832cd703904df945c25e450130` | clean | compile-time assertions only |
| `0622-Drop-ELF-notes-from-non-EFI-binary-too.patch` | `ebb61c4e5d950b28c20f40caf0e7edc36db0cf2594f1e000a0f4890924d0615f` | clean | linker script |
| `0623-xenpm-Factor-out-a-non-fatal-cpuid_parse-variant.patch` | `c1f2aa9c4dd8cd8054a2d44889f62b9d617e8e83be2179d6270732fd0c8914ab` | clean | dom0 tool argument parsing |
| `0624-x86-idle-Get-PC-8.10-counters-for-Tiger-and-Alder-La.patch` | `79c35fc3e1afa3dbeeafc63d81dcd5d9d530567fc41fc60bbe0482a0dbd886aa` | clean | CPU model list |
| `0625-x86-ACPI-Ignore-entries-marked-as-unusable-when-pars.patch` | `705fe40565640b9c45425b25a6bb8644fe6cfa2a702ff043b9a8ffa995b06171` | clean | boot-time MADT parsing |
| `0626-x86-msr-Allow-hardware-domain-to-read-package-C-stat.patch` | `c2908aced7075626a619754e8ce12443c2ab427e64746434b0e627e1349bec93` | clean | reads only for the hardware domain on single-socket Intel (`is_hardware_domain(currd)`, `nr_sockets > 1` check) |
| `0627-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` | `7b94e78dd08e73c6038ae9b57f8be2943923002074671c728062807b134065ca` | clean (opt-in, notes) | off unless `mwait-idle-acpi`; data from dom0 `set_cx_pminfo`. Notes: a failed probe leaks the new state table on each call; on a CPU without ARAT the runtime path would call `__init hpet_broadcast_init()` (CPUs that reach it have ARAT) |
| `0628-libxl_pci-Pass-power_mgmt-via-QMP.patch` | `48deb50b6dcc4ed4bd80c47fc689812cfd923525b7f54aa8cdce08964f3d08d4` | clean | adds a bool QMP property |
| `0629-python-avoid-conflicting-_FORTIFY_SOURCE-values.patch` | `f52f9eec30352b5a051e8ba458d88ef7b83885449df897ce22b79c64e98da351` | clean | build only |
| `0630-libxl-extend-IGD-check.patch` | `22a64d9e976942d74d460b0d83b97d665858cc0bd91b1188479b0f66f08a6343` | clean | class 0x0380 treated as display |
| `0631-libxl-Skip-missing-legacy-IRQ.patch` | `c7377dffc76737f6500e844db14c09636b24631a0306d92ab7200fb31ce5c570` | clean | range check on a sysfs value |
| `0632-libxl-do-not-consider-IGD-VF-a-VGA-passthru.patch` | `a309e1a07d982f0fea1265870da9e7b25bfd0c8dc71f8cf80c7639afa51cccdd` | clean | skips VFs |
| `1000-Do-not-access-network-during-the-build.patch` | `d3fe0ded488fee99c57b04263f7d2c7a079329033222dd2f72080dca3f399f18` | clean | build only |
| `1001-hotplug-store-block-params-for-cleanup.patch` | `6de18967b0f7476a0dfc73815851c3a67082ac673fe9fe132be2b6a13b8916d6` | clean (nit) | params come from dom0-written backend nodes; `/run/xen-hotplug/*` files are never removed but are keyed by backend path, and domids are not reused (1011) |
| `1002-libxl-do-not-start-dom0-qemu-when-not-needed.patch` | `1d9a026f0949ed868ece3fb29fc7fb0750da50009bb0cce504a498d8fa55751a` | clean | backend type mapping |
| `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` | `f0e310acd08667ef8d6b4bbba7cb501515c80670db074ff4e04972055839250d` | clean | console count for stubdoms |
| `1004-systemd-enable-xenconsoled-logging-by-default.patch` | `cb9e90de5915663a7a3e56e3969a42ed60061be701ee9bdc64ccf5d9c9769acf` | tracker 60-MEDIUM | guest console logging with timestamps; dom0 disk growth already filed. Re-measured live here: 3.44 MB/s from one qube (evidence/live-perf2bm) |
| `1005-hotplug-trigger-udev-event-on-block-attach-detach.patch` | `3e7ae1eca430fb6908f28bd7879c7e1f2bfcac05e3780b1d98c2729f2bf6950f` | clean | `udevadm trigger` on dom0-configured device paths |
| `1006-libxl-use-EHCI-for-providing-tablet-USB-device.patch` | `920ec53f7190b5dd99b4f9c83bf8803650da7a2972b6645acc72f356b905066a` | clean | device name from dom0 config |
| `1007-libxl-allow-kernel-cmdline-without-kernel-if-stubdom.patch` | `a8101f21e098747b5934e6d7541f76da171b517cdef4279d99b86f2f8a40ad10` | clean | validation relaxed only with a stubdom |
| `1008-libxl-Force-emulating-readonly-disks-as-SCSI.patch` | `3229575b4957e3bc16f67a2a060ebaaea78ec3fce3be015038f4bc880be1d9e1` | clean | device model choice |
| `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` | `4dcc9edf124d448512db9e1a636ebfb02e79362f8a9aa32ac5b5b70f1f531fc7` | tracker C-04 + 08-LOW | `-e` fall-through and UTF-8 C1 pass-through already filed; re-confirmed live on bare metal here (evidence/live-perf2bm). Related user report qubes-issues#9823 (different symptom) |
| `1010-libxl-disable-vkb-by-default.patch` | `f424bc944eab8caf692d285f16d46cf5a2be0770d1103d3bbfe56dfe20f9143f` | clean | hardening |
| `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` | `29cc6d8ae62243727628d3be382ecf9a96267a40a35a331537c90cbb4fcd8dd2` | release4.3: tracker (#226); main: clean | release4.3 returns inside `do_domctl()` with the domctl lock held (already filed); main rewrites 4.22 `domid_alloc()` and returns before `spin_lock(&domid_lock)` |
| `1012-libxl-add-qubes-gui-graphics.patch` | `dc15d666705aeac61d1af655fdb32ba9648980fb93e931ebbaf7b26b8b61f1ef` | clean | `-display qubes-gui,domid=%u,log-level=%i`, numbers only |
| `1013-Additional-support-in-ACPI-builder-to-support-SLIC-a.patch` | `ad54784387906472fa49d80a7ae17c063d3303d993888973cffc25e8f52c79d5` | clean | runs in the guest's own hvmloader on admin-supplied tables; fixed-size copies |
| `1014-libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch` | `7a178a4bcc6b8c63843377182c7f7b948af7b10b1a2f350a183169eec6a1c2d5` | clean (opt-in) | only with `qubes.enable_insecure_pv_passthrough` on dom0's cmdline; the `/proc/cmdline` parse fails closed |
| `1015-gnttab-disable-grant-tables-v2-by-default.patch` | `723b4f361ed026a8d47c878ae868e15e7bef24387f83c7a73243f78f7f785d4a` | clean | hardening |
| `1016-cpufreq-enable-HWP-by-default.patch` | `982e91f7d8b4f06413bbfbaa1d7c888acd0ffcda62184837e301daeaeb5b7f42` | clean | default change |
| `1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` | `09e0e90566842676bff7fd7554b90bd0bb36172cf8a564972d77933f431c8426` | tracker 08-LOW item 6 | unchecked `fread()` of the IGD ASLS register already filed; otherwise grants legacy VGA ranges, only for IGD passthrough |
| `1018-x86-Use-Linux-s-PAT.patch` | `af1093530c0518c509daeee0cf7a9f96f981f24aa9017bb3385286b8ee8f3562` | clean (design) | PAT layout change guarded by 0621's build assertions |
| `1020-xen-tools-qubes-vm.patch` | `fef328f43d24da19a3f1322ebc9cb1bd15ecd9c0758cfeaa202490b1f4bd6612` | clean | build subset for VM packages |
| `1100-Define-build-dates-time-based-on-SOURCE_DATE_EPOCH.patch` | `9e3ce6268babdfb35dbeea76bdf296cfc05f632c82394dc7e818ac0df06b667d` | clean | reproducible build |
| `1101-docs-rename-DATE-to-PANDOC_REL_DATE-and-allow-to-spe.patch` | `6915ad837f9d1b1bd06f772d3ee4b8ac1eace9a000d82f353856916e1e33a70c` | clean | reproducible build |
| `1102-docs-xen-headers-use-alphabetical-sorting-for-incont.patch` | `b4ad6f6c84c6608ad18323f83ad8b49818288558ae282b30f1b5954c38cac358` | clean | reproducible build |
| `1103-Strip-build-path-directories-in-tools-xen-and-xen-ar.patch` | `2c705871f4b20bdc622b9749261db9668e84c6be6bb21afb37ee8e77a895545a` | clean | reproducible build |
| `1200-hypercall-XENMEM_get_mfn_from_pfn.patch` | `7ce3d8541949bd876eb7f890e2c5d5e7719666a43fb8dcf0c2154e8bf423385c` | tracker C-02 / 08-LOW | hardware-domain-only lock leaks already filed; dead code on main now that the stubdom dropped xengt |
| `1201-patch-gvt-hvmloader.patch.patch` | `dd08b8ef5bb07e57019990e90e3ef17c269ea7307b6b7d36133dc1e4d633b425` | clean | the guest's own firmware |
| `1202-libxl-Add-partially-Intel-GVT-g-support-xengt-device.patch` | `2048d5d54322bd4ff7edd91c1fe3c0d687f00080a42724837fa9f7c9aae5a1fb` | clean | writes only to a root-owned sysfs path that exists only with a GVT-g kernel |
| `config` | `ed824d2386558c677cf37725e78b37c9186e00f64f4e6effe1c501d1390e2718` | clean | PV32, PV_LINEAR_PT, SHADOW_PAGING, MEM_SHARING, MEM_PAGING, ARGO, HVM_FEP, KEXEC, LIVEPATCH off; XENOPROF on (tracker P1-03) |
| `xen.logrotate` | `fc9aee688a370be55a7b95b33796e956c9ab6700c709ae63edba4b066d0d400c` | tracker 60-MEDIUM | no `size`/`maxsize`, weekly rotation |
| `xen.spec.in` | `bdbc44dd414d770eaaeae8c64694e3d820b95207c9d877ac577ac988c81fd9f5` | release4.3: clean; main: finding-01 | every Patch line is applied in order; main lacks XSA-524/525/535/543 |

## QubesOS/qubes-vmm-xen `main` at `9b0525df4bcc56954bce94730ff4021fa9b9393a` (68 files)

| File | sha256 | Verdict | Why |
|---|---|---|---|
| `0200-EFI-early-Add-noexit-to-inhibit-calling-ExitBootServ.patch` | `cb1274edb728e8ff2e0160025c69b92339eb7456df70aeec2cd1186ff679b7e0` | clean | boot-time EFI option, only the admin's EFI command line reaches it |
| `0201-efi-Ensure-incorrectly-typed-runtime-services-get-ma.patch` | `4c396873d32d4316dd5b470f2fb81866dc1b496a2ccb7c030661f8d96c3442b1` | clean | boot-time EFI memory-map handling; input is firmware |
| `0202-Add-xen.cfg-options-for-mapbs-and-noexitboot.patch` | `c87c6490720b5944428a069da14fd8e86ed556ecd1a751e406c6aa2c23d200f0` | clean | two boolean options from the admin's xen.cfg |
| `0203-xen.efi.build.patch` | `41aaa5f3671c5fead40a1f2c169729f8b99c5ad2e939e678597ee5bb0b7a0f77` | clean | linker flags only |
| `0306-drivers-char-add-timeout-for-XHCI-console-cable.patch` | `8fd64465dfd1811d744b06fb797c59fdf7f5ad6c9dcbe73fa86553d1d2593174` | clean | bounds a boot-time busy wait to about 1 s |
| `0307-drivers-char-Add-several-newer-PCI-IDs-for-Intel-LPS.patch` | `5e99cb5e0e9efdf9f7c0b511a97c87904e69c7e1adbcd71d64e298394027b957` | clean | PCI ID table entries only |
| `0500-xsa515.patch` | `748cb5c7351517ac1813140ae6ceb22bee6f4852f9153323680c026a822511df` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) (only the trailing signature line differs) |
| `0501-gnttab-complete-checking-in-gnttab_copy_buf_valid.patch` | `7fb5b87cd99011e0d6f04603ad0b200e328687d4b4717d72c020d8f13baa1d04` | clean | XSA-523 part 1, same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0502-gnttab-move-only-local-domain-may-copy-by-frame-chec.patch` | `0805f4dba72b969e7f60a77b3fe542b355684b9b1179a3535c740faa48aa614f` | clean | XSA-523 part 2, same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `0600-libxl-create-writable-error-xenstore-dir.patch` | `a0ac219e2af1da2e9386d26988e3b905cb03333b0ecd202386d66a639cd6b5b7` | clean | creates `error/` in the guest's own home with the same `rwperm` as `data/`; xenstored quota applies |
| `0601-libxl-do-not-wait-for-backend-on-PCI-remove-when-bac.patch` | `27a343bd94c67552e033a49d62dc2da7a2dd466550ab6252f34467475eb6e62b` | clean | reads pciback `state`, written only by dom0's backend |
| `0602-libvchan-use-xengntshr_unshare-instead-of-munmap-dir.patch` | `c5f807f6efb64deaf84884e2ac412f016220abd4bad9b09289826771066101de` | clean | on Linux `xengntshr_unshare()` is the same `munmap()` of the same length and does not dereference the handle |
| `0603-libxl-automatically-enable-gfx_passthru-if-IGD-is-as.patch` | `c33698a766e80029a425f98f0302371fc3e5470b0e3931333681a97caa97ac52` | clean | auto-enables gfx_passthru for an assigned IGD, so every IGD passthrough qube reaches the 1017 code (tracker 08-LOW item 6) |
| `0604-autoconf-fix-handling-absolute-PYTHON-path.patch` | `3f8650121ab557f5dc7892b54d67c8a1dca19014f9f5cfb840f1298660822bb8` | clean | build only |
| `0605-libxl-do-not-require-filling-backend_domid-to-remove.patch` | `dbfbe6786af2b1fea47fabeb2954ad58c530267a05799a82b46d011cdeea7549` | clean | backend path read from the dom0-only `/libxl/` tree |
| `0606-libxl-add-pcidevs-to-stubdomain-earlier.patch` | `c62790e9fc6449e6ca038292348c12fcc1c654917dc4df47ef785f2f4663a07d` | clean | seize/assignable checks and reset still run once, on the stubdom attach, for the same device list |
| `0607-vchan-socket-proxy-add-reconnect-marker-support.patch` | `3b2fdda5826bcfaa958707e38f2ce9e6d5c9ccdaca0846360d84ee41ad5320cf` | clean | marker scan of stubdom output only lets a stubdom drop its own QMP connection; memmove sizes stay within BUFSIZE; QMP JSON never contains a raw 0x01 |
| `0608-tools-libxl-enable-in-band-reconnect-marker-for-stub.patch` | `f0cf55bd4f0bd028c1cc1d769820841d162f590b0d6aa2482904ec4a7fa648c5` | clean | argv sized 7 for 6 arguments plus NULL |
| `0609-libxl-Add-a-utility-function-for-domain-resume.patch` | `2a2c4c0b4590152fb187483689f43091d9673b779c624f6a09ee54472311c035` | clean | refactor |
| `0610-libxl-Properly-suspend-stubdomains.patch` | `09cfafa3ed70ba6fdf09df561a1b559bc4b365c5bbfb305dcc2c597fb95ee8f8` | clean | stubdom id from guest-read-only `image/device-model-domid`; a stubdom that never suspends hits the 60 s timeout of its own qube |
| `0611-libxl-Fix-race-condition-in-domain-suspension.patch` | `c8e45e9b136656afff4d393b92318a2740a59e7f492316fe03f4c80799df497a` | clean | rechecks the guest before declaring a timeout; both paths stop `pvcontrol` |
| `0612-libxl-Add-additional-domain-suspend-resume-logs.patch` | `dc7bab635a3a279f5dd69e9afe3e7f0159f8160d96b42b774825e951e6b9e054` | clean | log lines only |
| `0613-libxl-workaround-for-Windows-PV-drivers-removing-con.patch` | `fcdc5752de3f2f006852e6b760c0adf3fb88d3a5656a8e3492c2d0bb1abccd69` | clean | recreates `control/shutdown` owned by the same guest; dom0 bypasses node permissions |
| `0614-libxl-check-control-feature-before-issuing-pvcontrol.patch` | `b59b84bf7ded10cb9921efdfe1e78d80b4542f4714cf081ff09444d91237e745` | clean | guest-written `control/feature-*` can only make libxl refuse a request to that same guest |
| `0615-tools-kdd-mute-spurious-gcc-warning.patch` | `8a93bff9d0ae3825d787cc3d3b5a827fdf89601652ed330d9b79094f5b4291b2` | clean | pragma only |
| `0616-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` | `b16f1bbff6b7b5ff1335fad149f817670b45fbf396633c655675693bbad8a7c0` | clean | removes a forced dom0 QEMU (less dom0 attack surface) |
| `0617-libxl-Allow-stubdomain-to-control-interupts-of-PCI-d.patch` | `d3a0a93a310c9446bf221035faf4317749568e4755c2e847d9d5c2a64e3ad94c` | clean | pciback `allow_interrupt_control` for the stubdom that already proxies the device's config space |
| `0618-Validate-EFI-memory-descriptors.patch` | `0305e01096f722a582afa187cec4eed2f88c69f39f30e49901ec84e73d7261e4` | clean | boot-time firmware input; rejects misaligned and overflowing descriptors |
| `0619-x86-mm-make-code-robust-to-future-PAT-changes.patch` | `c83a9f542d50dac0e8030d6f0555046c1f91528ee9fa955b322eb2689e18595d` | clean | compile-time assertions only |
| `0620-Drop-ELF-notes-from-non-EFI-binary-too.patch` | `416694f20206eb91559ab52e9e56f8c177217b7243de84dd999323e27f36a7ce` | clean | linker script |
| `0621-xenpm-Factor-out-a-non-fatal-cpuid_parse-variant.patch` | `92a268bef884a95a7d5e5a53fabfc184886ae222cb8d3072237ddc3dc06a30be` | clean | dom0 tool argument parsing |
| `0622-x86-idle-Get-PC-8.10-counters-for-Tiger-and-Alder-La.patch` | `0a71938165d42695a72bbb9e34bd097a42d999449e8cc8af728b04bf11eea29b` | clean | CPU model list |
| `0623-x86-ACPI-Ignore-entries-marked-as-unusable-when-pars.patch` | `a4f486a31e7f6a35bc91e7f1f0bced4b861cb40f168e7b61678a7617911a45d1` | clean | boot-time MADT parsing |
| `0624-x86-msr-Allow-hardware-domain-to-read-package-C-stat.patch` | `0f5099db7700f2ce5cb7d58259357e427394cc1c666d39fb8b9b3b818153727c` | clean | reads only for the hardware domain on single-socket Intel (`is_hardware_domain(currd)`, `nr_sockets > 1` check) |
| `0625-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` | `a0aa333e162c30409afa35342b44298fa4c7983b2ad7b45566cbc221cf154c13` | clean (opt-in, notes) | off unless `mwait-idle-acpi`; data from dom0 `set_cx_pminfo`. Notes: a failed probe leaks the new state table on each call; on a CPU without ARAT the runtime path would call `__init hpet_broadcast_init()` (CPUs that reach it have ARAT) |
| `0626-libxl_pci-Pass-power_mgmt-via-QMP.patch` | `2441ec11a886dfedca737781fc595a72c783c0850fe453eee99cb60f6f911f3c` | clean | adds a bool QMP property |
| `0627-python-avoid-conflicting-_FORTIFY_SOURCE-values.patch` | `c4945eaea85db268895b75cefc89c952bfc2bb22e3e7725f4e17fe0efee71be1` | clean | build only |
| `0628-libxl-extend-IGD-check.patch` | `a9f07f61e9353bb7c0410c5ff4601c523020ad959fdf4b68e7651c2a28f75e7d` | clean | class 0x0380 treated as display |
| `0629-libxl-do-not-consider-IGD-VF-a-VGA-passthru.patch` | `d4758e9014d59ba69d70467b90e054040e0d698a6d0e7827e382437879d9c3e5` | clean | skips VFs |
| `1000-Do-not-access-network-during-the-build.patch` | `13d44237949e09d77a8b3dddc1e6409df15a37b5ddf8358f5f5971323ffe5ab7` | clean | build only |
| `1001-hotplug-store-block-params-for-cleanup.patch` | `5053de04e97355b3cd641539a5d986ecd50a08447d4519840744313779e852c9` | clean (nit) | params come from dom0-written backend nodes; `/run/xen-hotplug/*` files are never removed but are keyed by backend path, and domids are not reused (1011) |
| `1002-libxl-do-not-start-dom0-qemu-when-not-needed.patch` | `b652a4c39c5b02097c407a25caa2453960ce59eb03076b3f24c150d8c5df6e87` | clean | backend type mapping |
| `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` | `90bc8b480c15597117f4c5f1759b43c893eee4ad6406c4e536d213fa1c42ee83` | clean | console count for stubdoms |
| `1004-systemd-enable-xenconsoled-logging-by-default.patch` | `f6c7158c98728f026947bd0dedb7b1f428d69a705616ff586cda87ab2079f53c` | tracker 60-MEDIUM | guest console logging with timestamps; dom0 disk growth already filed. Re-measured live here: 3.44 MB/s from one qube (evidence/live-perf2bm) |
| `1005-hotplug-trigger-udev-event-on-block-attach-detach.patch` | `05040b9e18ffb7a6ae05e60027e50462435484b1b947d7a112550e68ac161744` | clean | `udevadm trigger` on dom0-configured device paths |
| `1006-libxl-use-EHCI-for-providing-tablet-USB-device.patch` | `d3d50ef7439fe23545a5e18101164a91d90390068606f6eedda49a96ad75ee84` | clean | device name from dom0 config |
| `1007-libxl-allow-kernel-cmdline-without-kernel-if-stubdom.patch` | `f09c04bfbc7a4aeb071040f3d118fb90c38f23e994b572372e3be6b1433fca18` | clean | validation relaxed only with a stubdom |
| `1008-libxl-Force-emulating-readonly-disks-as-SCSI.patch` | `d34ffae20f97873486bd8e9140d802663e1d5afdfc275428c6d290c0ecf198d0` | clean | device model choice |
| `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` | `b768e48cc1ed46aba7fc489df0210fe8969be29fe7deab9ecf88bd07b91d6c6a` | tracker C-04 + 08-LOW | `-e` fall-through and UTF-8 C1 pass-through already filed; re-confirmed live on bare metal here (evidence/live-perf2bm). Related user report qubes-issues#9823 (different symptom) |
| `1010-libxl-disable-vkb-by-default.patch` | `f61ae259c7e592f2ec492740e2567609f65cdb34c7d7fec544e9ddc6d038774c` | clean | hardening |
| `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` | `6ad09f20355bc1b73f8d3b62097c802fd76c2f4fe71453db5b6ce0ca2b373e06` | release4.3: tracker (#226); main: clean | release4.3 returns inside `do_domctl()` with the domctl lock held (already filed); main rewrites 4.22 `domid_alloc()` and returns before `spin_lock(&domid_lock)` |
| `1012-libxl-add-qubes-gui-graphics.patch` | `e12b54733eb4443447742ed50494599f8b4fb61dd0c73e6d4089d807e5d70d2c` | clean | `-display qubes-gui,domid=%u,log-level=%i`, numbers only |
| `1013-Additional-support-in-ACPI-builder-to-support-SLIC-a.patch` | `22ae8a1e52716e2a773981c7ff289d2f943af52397f613b1d8343e938201558f` | clean | runs in the guest's own hvmloader on admin-supplied tables; fixed-size copies |
| `1014-libxl-conditionally-allow-PCI-passthrough-on-PV-with.patch` | `2a5de79ff947b7f015fd3782faf9f2b189ca7e5c3d65818117e0b9565df3705d` | clean (opt-in) | only with `qubes.enable_insecure_pv_passthrough` on dom0's cmdline; the `/proc/cmdline` parse fails closed |
| `1015-gnttab-disable-grant-tables-v2-by-default.patch` | `57dbb300a366da02350c369b37a82787de60ceb36b1ac99b3016daefe9c1a260` | clean | hardening |
| `1016-cpufreq-enable-HWP-by-default.patch` | `8896f4072c7bd47018a3f8452ac85303d90b4c5c551a0c3cc911a8d4960db13e` | clean | default change |
| `1017-Fix-IGD-passthrough-with-linux-stubdomain.patch` | `26aa68dc5a6e9dcc4829b30d7e54576b16c8cbf5e71845ae7c6359fdab096548` | tracker 08-LOW item 6 | unchecked `fread()` of the IGD ASLS register already filed; otherwise grants legacy VGA ranges, only for IGD passthrough |
| `1018-x86-Use-Linux-s-PAT.patch` | `c08b97a5bfeb86f1c42f38d706f9f8aae3b455bd34b973140d8292514b51832c` | clean (design) | PAT layout change guarded by 0621's build assertions |
| `1020-Do-not-build-stuff-irrelevant-for-VM.patch` | `2a9563785d8dfe70cf27352521eceba6cb3bdd74cb0e8c898dbf1b3fdeb87b40` | clean | build subset for VM packages |
| `1100-Define-build-dates-time-based-on-SOURCE_DATE_EPOCH.patch` | `f0a2b744b427f2eb57b1e9c33d81f4798b9966dda0653b1a15400a6dab656b85` | clean | reproducible build |
| `1101-docs-xen-headers-use-alphabetical-sorting-for-incont.patch` | `5609168b49e6cbe3f3e56d52604715c2b7bcbd5bbd816b2a04a7f91a1c2d0534` | clean | reproducible build |
| `1102-Strip-build-path-directories-in-tools-xen-and-xen-ar.patch` | `adce3ff006ecc157f7acf8dc1b5ee510613f0d9b3ca2517b3ce8898cedf424aa` | clean | reproducible build |
| `1200-hypercall-XENMEM_get_mfn_from_pfn.patch` | `5a10fa769ad7114800ebf361550abfcfe4b6a0afb816718efe50e6b58783fb87` | tracker C-02 / 08-LOW | hardware-domain-only lock leaks already filed; dead code on main now that the stubdom dropped xengt |
| `1201-patch-gvt-hvmloader.patch.patch` | `3f584af298ff820725975b7e0fc649202f6a72bdb3aa8dea55a358ff2030f7a7` | clean | the guest's own firmware |
| `1202-libxl-Add-partially-Intel-GVT-g-support-xengt-device.patch` | `7c9e2aff303bf17636c110c29f6c92e73ca5cb94a8bc48d3a24d4bc514a1bcd7` | clean | writes only to a root-owned sysfs path that exists only with a GVT-g kernel |
| `config` | `ed824d2386558c677cf37725e78b37c9186e00f64f4e6effe1c501d1390e2718` | clean | PV32, PV_LINEAR_PT, SHADOW_PAGING, MEM_SHARING, MEM_PAGING, ARGO, HVM_FEP, KEXEC, LIVEPATCH off; XENOPROF on (tracker P1-03) |
| `xen.logrotate` | `fc9aee688a370be55a7b95b33796e956c9ab6700c709ae63edba4b066d0d400c` | tracker 60-MEDIUM | no `size`/`maxsize`, weekly rotation |
| `xen.spec.in` | `46f1784dd3b9222e0905362b0282de7da674ff8d05b185bfc5658fbedc325c30` | release4.3: clean; main: finding-01 | every Patch line is applied in order; main lacks XSA-524/525/535/543 |

## QubesOS/qubes-vmm-xen-stubdom-linux `release4.3` at `45b6b8687b080947b2643910c5897ad3d95ddc50` (46 files)

| File | sha256 | Verdict | Why |
|---|---|---|---|
| `Makefile` | `2560be1bd57439baf378f2e1cdd0b51c42d3e781881341c253bf9dc1e1e7fc86` | clean | build |
| `Makefile.builder` | `e6458fbbb9d926769e5f5d8bd70b25a8bd7b217a71dca0bc0e766968b491053e` | clean | build |
| `Makefile.stubdom` | `58806ab65f1297473922e852cb81c8b9d3b2d8652fd5287e3b9cf6bc4808f1af` | clean | build; QEMU runs with `-sandbox on,...,spawn=deny` (rootfs/init), so 0011's rules are live |
| `Makefile.vars` | `d176f32ef039b5b41148ed37c19561cdc9ad2079c2173e2573f5900b46985a21` | clean (note) | release4.3: QEMU 9.0.2, Linux 6.6.44; main: QEMU 11.1.3, Linux 6.18.62. XSA-544 does not reach the stubdom kernel (frontends only, evidence/stubdom-xsa544.txt) |
| `busybox/patches/busybox-1.31.1-stime-fix.patch` | `b1a872efd9448f0d60c3a47c398ca75a287e09c7dbd132ab57b6e2201f24064f` | clean | build |
| `helpers/Makefile` | `499ee9e09d690ef0b27f8ebf6224175333de0015cf6fa74ffaf932ee36bf7b18` | clean | build |
| `helpers/add-fd.c` | `30a2c8ba08b9d794c2c7403b48d508070027848a53c1e6d5df3fa86dce8b4f79` | clean | arguments come from /init; SCM_RIGHTS send; read buffer bounded and NUL-terminated |
| `helpers/qusb.sh` | `9d80db005c51d248c30ec52218e05587da07db48b84f03dd7e5003025a4b2894` | clean | numeric MAJOR/MINOR from the kernel's mdev environment |
| `helpers/vchan-socket-proxy.c` | `8c32aaa0e7963c3cd78925374badec450b79cfbff629631918f80af9d0e2fcec` | clean | Xen 4.19.6 + 0609 with a stricter `strtol`/`errno` marker parse |
| `linux/config/05-base` | `39d54d703d18945bd795b794f11e11e638f81990c54fd8b6f1218bc052f3f33a` | clean | stubdom kernel config |
| `linux/config/10-xen` | `9d1b9c8014dbf3514effaf326e5e1dd1e18b219cf914f81ca8e496c3c5d81abf` | clean | PV frontends only (netfront, blkfront, pcifront, hvc); no backends |
| `linux/config/20-qemu` | `0be1730b36cf042eede1face91ba81a8fc11c9c5984646500612efe6c223773f` | clean | stubdom kernel config |
| `linux/config/30-boot-img` | `febfea3ecb5acaf0938e5805de59c76dbb530bb481347ca3ca29704ab3af139b` | clean | stubdom kernel config |
| `linux/config/40-mem` | `3e40adf3d25d5c45ea6245bb868fb897a049c8629054d1f02fd38363a9c8b9b7` | clean | stubdom kernel config |
| `linux/config/50-full` | `b22760877286cec9c73773fd655f6db58131aca1d8fd08e4e272f64279bc2e36` | clean | stubdom kernel config |
| `linux/patches/0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch` | `80aa47c7a1f205f55c3ad95ea3d56a76360442ed9e6e1363409568405f985a8f` | clean | termios defaults |
| `linux/patches/pci_op-cleanup.patch` | `e867f6c080afed1b81d6f46841628ea952f1a09e4d08d90a35a0f7e9ac5f74c7` | clean | pcifront/pciback error-code mapping |
| `pulseaudio/patches/pulseaudio-minimal-vchan-sink.patch` | `e45d5d3949461d4499a34466c02a66fbcf1111cf116941ecd1e358323326e6c2` | clean | build |
| `qemu/patches/0001-hw-xen-detect-when-running-inside-stubdomain.patch` | `49e1deb275d52b87a1ca2273c07f13379d1e1ed384452db3900591e445dd4404` | clean | reads `image/device-model-domid` |
| `qemu/patches/0002-xen-fix-stubdom-PCI-addr.patch` | `0244015204e46925b68b7d73ba25c46a8193e0448802b315a4a8ed0ee4bb7420` | clean | reads the stubdom's own frontend node and pciback's dev-N/vdev-N; a bad value only hurts that stubdom |
| `qemu/patches/0004-QubesGUI-display-options.patch` | `bbf6b21d5b1615d9aab593f5e5b46c16d862c0c8bcee735ed533e966331d340f` | tracker LXV-05 / 38-MEDIUM | surface grant leak (release4.3 gui-agent 397b35c) and `xen_refs` leak (main 766724f) already filed; guest can only exhaust its own stubdom |
| `qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch` | `57be07540dc7b88a8c0f5280ae7178d00714281737bf4ab74735c3f94cc35ad2` | excluded (#11403) | already filed |
| `qemu/patches/0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch` | `8fc36559ef22895c9f159695aa52c049f1b3ced948ab21e407a35f9fd9d833c3` | clean | affects only what the guest sees of its own device |
| `qemu/patches/0007-Conditionally-disable-MSI-X-cap.patch` | `0b6b8e3c0935f76256433bbe0e7cebb66084c75f8f5159de57983a020b413ffb` | clean | hides MSI-X without XENFEAT_dm_msix_all_writes |
| `qemu/patches/0008-xen-round-pci-region-sizes.patch` | `deb1f8cf71bc04c06b4f489a469192ace7391192e39496c37da5d53041a542bf` | clean | BAR sizes rounded up to whole pages |
| `qemu/patches/0009-Disable-NIC-option-ROM.patch` | `6e655df1025dc76f856f20ee1e9cd5d66c9f92616b070997e787f4d152914205` | clean | drops option ROMs |
| `qemu/patches/0011-Additional-seccomp-filters.patch` | `766463a7c697db591f53dd6b9715377649b94a8f7de0da769998e824dfecdbca` | clean | more denylist entries; active because /init passes `-sandbox on` |
| `qemu/patches/0012-Register-ich6-ich9-soundhw.patch` | `903c6deb0fbe85bc070a8b242d4c90126cf33ad0fe753e38fb46d239f9390c21` | clean | audio model table sized for the extra entries |
| `qemu/patches/0013-pc_piix-suppress-vmdesc.patch` | `12e57930f2246a1d8e006e430bdb30e9b4729a25e0e82922a54821efad429ed7` | clean | migration stream detail |
| `qemu/patches/0014-pc_piix-init-fw_cfg.patch` | `4aba3b57b9c0dc20aaaddf8fbe929bcbf15dbb73bc4ebd20a22e61b29570fdb8` | clean | fw_cfg for the guest, inside its own stubdom |
| `qemu/patches/0016-IGD-fix-undefined-behaviour.patch` | `fa76b5abc561f4b7345dcfc0e6169e4c86a715b135a706397a38bb644cf63a53` | tracker (audit/phase2/stubdom-virt.md) | `memory_region_unref()` on a failed ROM read already filed |
| `qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch` | `62556dacf0777b4a06472492e177cbed0363ca93c2a6b84fa02405562595b81d` | tracker QSTUB-08 (30-MEDIUM) | `MAP_ANONYMOUS` fallback copies zeros, already filed; qubes-issues#9613's log shows the fallback firing |
| `qemu/patches/0018-IGD-move-enabling-opregion-access-to-libxl.patch` | `f772d75bcb583c262eea63092a4f6e53f97be55cbb8d60f5a2bced0cd8b95e65` | clean | permission grant moved to libxl (1017) |
| `qemu/patches/0019-pc-bios-ignore-prebuilt-binaries.patch` | `a2a2305ce653aafb5467144af39f522827ea5d007c1f0a320a195ae804919b51` | clean | drops prebuilt ROMs; rootfs/gen installs built ones |
| `qemu/patches/0020-Add-stubdom-xengt-support.patch` | `0752790d2336d7081fa02e5dda3dbb7171cf07cfe445d2c6e2dfd478e76ce32a` | clean | reserves devfn 0x10 for vGT |
| `qemu/patches/0021-hw-xen-consider-PCI_CLASS_DISPLAY_OTHER-for-IGD-too.patch` | `3d8c94d2b662e3a7ea9f27e826d315734e2e809bf5bebe1a8eb18f921de32dd8` | clean | class check |
| `qemu/patches/power_mgmt.patch` | `88d9fa17c8b78c05b93ac08514ec31475fc0e46c61b9477352b96dae3ff1d34c` | clean | opt-in per device; PM control bits passed through only with power_mgmt |
| `qemu/patches/seabios-python3.patch` | `144d9bc3289edda1ffc700729f7c320afb594a754f28569384e1c7e218731a59` | clean | build |
| `qemu/patches/seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch` | `184bba3174381b972f1fdcc34355885e74b49f650dc24cd73df1676c16287a33` | clean | static mode table |
| `rootfs/gen` | `58b739e100ab6a3ebea00946f4a0f704e469ab8387fb25f498b42295dea6b4bf` | clean | build; qubes.VMShell stays commented out |
| `rootfs/init` | `8c9fd231df06763d0f2c27f66c6c7e140b1cd3f5a6c9b9efb6952698b2cfa2b7` | clean | dm-argv from dom0-written `/vm/<uuid>/image`; QEMU under `-sandbox`; debug shell only on the dom0-owned console |
| `rootfs/qemu-ifdown` | `5d9a48ae58d9bc05bcc12686d7dc0650edfcf8ef667367bfd6bf1b176d6b4054` | clean | only unbinds the stubdom's own vif |
| `rootfs/qemu-ifup` | `e6ab94a2cd575a34973187129af88eb3d1f723ccdf0a36f28d40ba431d504c5d` | clean | bridge setup |
| `rootfs/qubes.SetAudioVM` | `e29697b0886ff5e72c8273507fd5ec4b57a534d0c20b2eaeaad83b16d308fd05` | clean | numeric test under `set -e`; argument quoted |
| `rootfs/qubes.VMShell` | `9953c594d56d4d8c9b708e882d8a31641837d3c0b605f3a6dd0ca668a9a6198b` | clean | not installed (rootfs/gen) |
| `rpm_spec/xen-hvm-stubdom-linux.spec.in` | `5ce2ab8e2f2a107aea8a70583ea409a8910fab2b409f8647abdf45b0157666ac` | clean | packaging |
| `pulseaudio/gui-agent` (submodule) | commit `02c85aba6f2353fb12dad70b7304ed73807c7267` | pinned | vchan sink source; separate repo, not audited here |
| `qemu/gui-agent` (submodule) | commit `397b35c35d0c63d4dc3329db148d16385e91d756` | pinned | tracker LXV-05 / 38-MEDIUM (surface data and `xen_refs` leaks) |
| `qrexec` (submodule) | commit `fdd306fe4fe811c31819d7c64663cd64edcce4d0` | pinned | separate repo (qubes-core-qrexec), not audited here |
| `usbproxy` (submodule) | commit `59eed8958e4a891cb1003b94957707ebbee62592` | pinned | separate repo (qubes-app-linux-usb-proxy), not audited here |

## QubesOS/qubes-vmm-xen-stubdom-linux `main` at `33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8` (45 files)

| File | sha256 | Verdict | Why |
|---|---|---|---|
| `Makefile` | `2560be1bd57439baf378f2e1cdd0b51c42d3e781881341c253bf9dc1e1e7fc86` | clean | build |
| `Makefile.builder` | `e6458fbbb9d926769e5f5d8bd70b25a8bd7b217a71dca0bc0e766968b491053e` | clean | build |
| `Makefile.stubdom` | `7b825e57a2d5042a44e60c3ce46c0d3ff7ee7682133cd8fa53409d97ff0aed3c` | clean | build; QEMU runs with `-sandbox on,...,spawn=deny` (rootfs/init), so 0011's rules are live |
| `Makefile.vars` | `226527a960b74d7635111d4eab07dcd07f479b5d4ac0cdf00144ecdc27fe90b5` | clean (note) | release4.3: QEMU 9.0.2, Linux 6.6.44; main: QEMU 11.1.3, Linux 6.18.62. XSA-544 does not reach the stubdom kernel (frontends only, evidence/stubdom-xsa544.txt) |
| `busybox/patches/busybox-1.31.1-stime-fix.patch` | `b1a872efd9448f0d60c3a47c398ca75a287e09c7dbd132ab57b6e2201f24064f` | clean | build |
| `helpers/Makefile` | `499ee9e09d690ef0b27f8ebf6224175333de0015cf6fa74ffaf932ee36bf7b18` | clean | build |
| `helpers/add-fd.c` | `30a2c8ba08b9d794c2c7403b48d508070027848a53c1e6d5df3fa86dce8b4f79` | clean | arguments come from /init; SCM_RIGHTS send; read buffer bounded and NUL-terminated |
| `helpers/qusb.sh` | `9d80db005c51d248c30ec52218e05587da07db48b84f03dd7e5003025a4b2894` | clean | numeric MAJOR/MINOR from the kernel's mdev environment |
| `helpers/vchan-socket-proxy.c` | `8c32aaa0e7963c3cd78925374badec450b79cfbff629631918f80af9d0e2fcec` | clean | Xen 4.19.6 + 0609 with a stricter `strtol`/`errno` marker parse |
| `linux/config/05-base` | `56193082f55e625520464c227fd67bda5467c45a92c0aaf77ace09877f94b89f` | clean | stubdom kernel config |
| `linux/config/10-xen` | `271e928eae31dc3c087a0289d4ac2a2d9ac8447bce3026d43e127adf494c2ca2` | clean | PV frontends only (netfront, blkfront, pcifront, hvc); no backends |
| `linux/config/20-qemu` | `b9bdcf6300124a3d82b99bdf36f6e10b95d8330a5415be848875648b5700d29c` | clean | stubdom kernel config |
| `linux/config/30-boot-img` | `febfea3ecb5acaf0938e5805de59c76dbb530bb481347ca3ca29704ab3af139b` | clean | stubdom kernel config |
| `linux/config/40-mem` | `3e40adf3d25d5c45ea6245bb868fb897a049c8629054d1f02fd38363a9c8b9b7` | clean | stubdom kernel config |
| `linux/config/50-full` | `feb3272e057327c7cb31232dc9cc494d93a90e145091c2aab85ac822875f27ac` | clean | stubdom kernel config |
| `linux/patches/0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch` | `80aa47c7a1f205f55c3ad95ea3d56a76360442ed9e6e1363409568405f985a8f` | clean | termios defaults |
| `linux/patches/0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch` | `0718726231b408423b6bcc280694a3f3d26543d79b36968ad8daacbf39a1f3ca` | clean | skips an MMIO read in a PV domU |
| `linux/patches/pci_op-cleanup.patch` | `e867f6c080afed1b81d6f46841628ea952f1a09e4d08d90a35a0f7e9ac5f74c7` | clean | pcifront/pciback error-code mapping |
| `pulseaudio/patches/pulseaudio-minimal-vchan-sink.patch` | `e45d5d3949461d4499a34466c02a66fbcf1111cf116941ecd1e358323326e6c2` | clean | build |
| `qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch` | `1fd66f02c303171dae2920b2f95ac9e941d017e838eefff2dd404e8350252263` | clean | upstream QEMU patch; kept entries are unlocked, so IOREQ_TYPE_INVALIDATE still unmaps them on balloon |
| `qemu/patches/0004-QubesGUI-display-options.patch` | `49c42725a0ee3008d0223c0be331bafb1a31927f9272df4383a810257d5ff682` | tracker LXV-05 / 38-MEDIUM | surface grant leak (release4.3 gui-agent 397b35c) and `xen_refs` leak (main 766724f) already filed; guest can only exhaust its own stubdom |
| `qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch` | `57be07540dc7b88a8c0f5280ae7178d00714281737bf4ab74735c3f94cc35ad2` | excluded (#11403) | already filed |
| `qemu/patches/0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch` | `8fc36559ef22895c9f159695aa52c049f1b3ced948ab21e407a35f9fd9d833c3` | clean | affects only what the guest sees of its own device |
| `qemu/patches/0007-Conditionally-disable-MSI-X-cap.patch` | `0b6b8e3c0935f76256433bbe0e7cebb66084c75f8f5159de57983a020b413ffb` | clean | hides MSI-X without XENFEAT_dm_msix_all_writes |
| `qemu/patches/0008-xen-round-pci-region-sizes.patch` | `deb1f8cf71bc04c06b4f489a469192ace7391192e39496c37da5d53041a542bf` | clean | BAR sizes rounded up to whole pages |
| `qemu/patches/0009-Disable-NIC-option-ROM.patch` | `6e655df1025dc76f856f20ee1e9cd5d66c9f92616b070997e787f4d152914205` | clean | drops option ROMs |
| `qemu/patches/0011-Additional-seccomp-filters.patch` | `766463a7c697db591f53dd6b9715377649b94a8f7de0da769998e824dfecdbca` | clean | more denylist entries; active because /init passes `-sandbox on` |
| `qemu/patches/0012-Register-ich6-ich9-soundhw.patch` | `f0c49d27d26e8c462584b3a89b3ed146ef2e1556016573b422201e5ade103dc5` | clean | audio model table sized for the extra entries |
| `qemu/patches/0013-pc_piix-suppress-vmdesc.patch` | `12e57930f2246a1d8e006e430bdb30e9b4729a25e0e82922a54821efad429ed7` | clean | migration stream detail |
| `qemu/patches/0014-pc_piix-init-fw_cfg.patch` | `e9bdfd8f1959edef7e5783faf9209c572c6a752e331a3af6cd79b63612a0be48` | clean | fw_cfg for the guest, inside its own stubdom |
| `qemu/patches/0016-IGD-fix-undefined-behaviour.patch` | `fa76b5abc561f4b7345dcfc0e6169e4c86a715b135a706397a38bb644cf63a53` | tracker (audit/phase2/stubdom-virt.md) | `memory_region_unref()` on a failed ROM read already filed |
| `qemu/patches/0017-IGD-improve-legacy-vbios-handling.patch` | `bc1312319317200acb8f957ec385f133a354b05f973c27f92318b0e3abcfdce1` | tracker QSTUB-08 (30-MEDIUM) | `MAP_ANONYMOUS` fallback copies zeros, already filed; qubes-issues#9613's log shows the fallback firing |
| `qemu/patches/0018-IGD-move-enabling-opregion-access-to-libxl.patch` | `f772d75bcb583c262eea63092a4f6e53f97be55cbb8d60f5a2bced0cd8b95e65` | clean | permission grant moved to libxl (1017) |
| `qemu/patches/0019-pc-bios-ignore-prebuilt-binaries.patch` | `552a2220f3137e14853ddd9519b99eac1c71ac6e5a432ea4bdff00120c1e1cd9` | clean | drops prebuilt ROMs; rootfs/gen installs built ones |
| `qemu/patches/0021-hw-xen-consider-PCI_CLASS_DISPLAY_OTHER-for-IGD-too.patch` | `3d8c94d2b662e3a7ea9f27e826d315734e2e809bf5bebe1a8eb18f921de32dd8` | clean | class check |
| `qemu/patches/power_mgmt.patch` | `3b2eac356dc3140bd187670f51c692db081130983afb0919851ad5ac6f634e6a` | clean | opt-in per device; PM control bits passed through only with power_mgmt |
| `qemu/patches/seabios-python3.patch` | `144d9bc3289edda1ffc700729f7c320afb594a754f28569384e1c7e218731a59` | clean | build |
| `qemu/patches/seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch` | `184bba3174381b972f1fdcc34355885e74b49f650dc24cd73df1676c16287a33` | clean | static mode table |
| `rootfs/gen` | `58b739e100ab6a3ebea00946f4a0f704e469ab8387fb25f498b42295dea6b4bf` | clean | build; qubes.VMShell stays commented out |
| `rootfs/init` | `8c9fd231df06763d0f2c27f66c6c7e140b1cd3f5a6c9b9efb6952698b2cfa2b7` | clean | dm-argv from dom0-written `/vm/<uuid>/image`; QEMU under `-sandbox`; debug shell only on the dom0-owned console |
| `rootfs/qemu-ifdown` | `5d9a48ae58d9bc05bcc12686d7dc0650edfcf8ef667367bfd6bf1b176d6b4054` | clean | only unbinds the stubdom's own vif |
| `rootfs/qemu-ifup` | `e6ab94a2cd575a34973187129af88eb3d1f723ccdf0a36f28d40ba431d504c5d` | clean | bridge setup |
| `rootfs/qubes.SetAudioVM` | `e29697b0886ff5e72c8273507fd5ec4b57a534d0c20b2eaeaad83b16d308fd05` | clean | numeric test under `set -e`; argument quoted |
| `rootfs/qubes.VMShell` | `9953c594d56d4d8c9b708e882d8a31641837d3c0b605f3a6dd0ca668a9a6198b` | clean | not installed (rootfs/gen) |
| `rpm_spec/xen-hvm-stubdom-linux.spec.in` | `6efb3138553f51c996b2caced63a90eb3402f148102918dd0e95ca3d1e845773` | clean | packaging |
| `pulseaudio/gui-agent` (submodule) | commit `02c85aba6f2353fb12dad70b7304ed73807c7267` | pinned | vchan sink source; separate repo, not audited here |
| `qemu/gui-agent` (submodule) | commit `766724f8a84d8b8d534d5388a52395c978c245a3` | pinned | tracker LXV-05 / 38-MEDIUM (surface data and `xen_refs` leaks) |
| `qrexec` (submodule) | commit `fdd306fe4fe811c31819d7c64663cd64edcce4d0` | pinned | separate repo (qubes-core-qrexec), not audited here |
| `usbproxy` (submodule) | commit `59eed8958e4a891cb1003b94957707ebbee62592` | pinned | separate repo (qubes-app-linux-usb-proxy), not audited here |

## QubesOS/qubes-linux-kernel `stable-6.18` at `733174787f5f9df892d8bffb3000fb5ddbcb2d50` (29 files)

| File | sha256 | Verdict | Why |
|---|---|---|---|
| `0001-PCI-add-a-reset-quirk-for-Intel-I219LM-ethernet-adap.patch` | `55cca6f574e93225bd7440629e844344ff432db7c27cb3728c3ecb666fe76de6` | clean | FLR quirk; dom0 device setup |
| `0001-Revert-e1000e-change-k1-configuration-on-MTP-and-lat.patch` | `52ca8af51155ba9e07a4e4ea08e4400f5843935b8c67936c56325f9235e5dee2` | clean | driver behaviour revert |
| `0001-amdgpu-timeout.patch` | `9f35e222fb0a7c51171cd7b378f866a8b6f7d7954386a96efd402a806fff6eee` | clean | timeout value |
| `0001-asus-wmi-without-pci-hotplug.patch` | `ff18a01444e0e9cb04acd6d291b6a5c46f99e732a5c8b999ef33ee4a69dac9a7` | clean | build without HOTPLUG_PCI |
| `0001-rust-fixup.patch` | `beff68c5356af39ce2cee2257f677330b708924279b67855d643e17a6da84151` | clean | build |
| `0001-sound-Disable-SG-buffer.patch` | `debc1b9a21e03f9f4d42dd4809a11d07281da955cdf5a3e95783f531b9c4a7e7` | clean | Kconfig default |
| `0001-xen-xenbus-check-otherend_id-only-after-it-has-been-.patch` | `787e53a3af2fe8f1abf99ee1df7d29f8674bc7a507104aaeb20f7a98e30f45b4` | clean | compares backend-id only once otherend is set |
| `0001-xen-xenbus-log-more-information-when-device-state-go.patch` | `486b6e81f35270a9b93ad4fe5af7c78b6e98da7bcc67abf3c23ba0b4545f1143` | clean | log line |
| `0001-xenbus-add-xenbus_device-parameter-to-xenbus_read_dr.patch` | `c7b452b8575d30b0975f02cbc5e845253b65a7f4c18c0f255100a918c54fed01` | clean | upstream API change backport |
| `0002-mce-hide-EBUSY-initialization-error-on-Xen.patch` | `aac342080ccfaf94dfac3c983626629e733cd14f535c62039abf3ebc24a14707` | clean | log suppression |
| `0002-xen-xenbus-better-handle-backend-crash.patch` | `bcf0adc8b148fd0ce0c7e6457ae5d15a08d2d1306af3bcec0122a80925fb137c` | clean | reads the frontend's own `state` and `backend-id`, which the backend cannot write |
| `0003-Log-error-code-of-EVTCHNOP_bind_pirq-failure.patch` | `ed845219d8a1088a9bd1700a207b4ea94b750469dad0c23912fa3cac69c42d84` | clean | log line |
| `0004-pvops-respect-removable-xenstore-flag-for-block-devi.patch` | `e5da3c5a83d935beb42288c86484158b831aeb30ba12cd6794c00ce5cec68e3b` | clean | UI hint from the backend of a disk the user chose to attach |
| `0006-block-add-no_part_scan-module-parameter.patch` | `a609f206430c3ecb3315e75159d8e0c2d4397211e463e7d67c58a39b7010ce6e` | clean | root-only hardening knob |
| `0013-xen-pcifront-pciback-Update-pciif.h-with-err-and-res.patch` | `3e5b44d6fbf1e10c9a26f98f313ddb2aee358c1ada295f66427041376669379e` | clean | error-code mapping |
| `Makefile` | `c5746ccf5b28fb70475198efd317c3587f40b0e5f9e349cfa4f09beebc25b6cf` | clean | build |
| `Makefile.builder` | `fe6cffc1a11ef8a3219a50594124ba616a07455ca4d0a81c1241a141ca89844f` | clean | build |
| `config-base` | `405bbfbc533aac3f2b811d300e8cb8b8de5bfa443c0c17546d3972cc8f2f3446` | clean (note) | Xen backends as modules; hardening options reviewed. KEXEC_FILE=y stays although config-qubes unsets KEXEC (root inside a VM only) |
| `config-qubes` | `180fc4ba716afb81fdcf1d590c5f9dd63183ce619f1f8b11171c1b21d6aa859d` | clean | INIT_ON_ALLOC/FREE, no KEXEC/HIBERNATION/PROC_KCORE, LEGACY_VSYSCALL_NONE, IO_STRICT_DEVMEM, no HOTPLUG_PCI |
| `config-qubes-minimal` | `74e6a3ca793ee58e17e283d90b5caf01c055844a0756dcb4d20d3895a4b9cce8` | clean | kernel config |
| `config-rust` | `d9ee6687d71c4f64d4b9e243fd7e8a216f61668cf78a1eaf9d018a057b130719` | clean | kernel config |
| `kernel.spec.in` | `f0e89902055989da78602816dba587b2c0712cfd1524c6e67e66c5ffb045f03d` | clean (note) | all patches applied by %autopatch; XSA-545/547 not applied, matching Qubes' 'No' verdicts (tracker WORKAROUNDS.md) |
| `mod-sign.sh` | `d4d41b7bb3c8455ba7c98dc2f0cbd71dd0831f5ed857b791fce56014e9f8f7e5` | clean | build |
| `xen-events-Add-wakeup-support-to-xen-pirq.patch` | `24265eb621844637def2b7911f83b77d5d7f83a8606fef99b39b324fffa907f7` | clean | irq_chip flags |
| `xen-pciback-pm-suspend.patch` | `421678d7dd92374419f93a39da60bd99dc0f0c05ff4ba5a36363eab7c4250662` | clean | root-only sysfs knobs, opt-in per device; list walk under `pcistub_devices_lock`, output bounded by PAGE_SIZE |
| `xen-pm-use-suspend.patch` | `1c61639883f1ece10350c8300a28503c077acace48646e05f4fb3832d7f0ffaa` | clean | opt-in boot parameter |
| `xsa544-linux-1.patch` | `f9033bd6d93695b5e6c9413950898a06a18c8ab754502e740303f64d2ac7338c` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `xsa544-linux-2.patch` | `7b0ce616eab546775ac098ffe943766386582c61e34c4037efd180f74c719c5e` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `xsa546-linux.patch` | `003e6480f3c82992ee29b8cb075db6b7de899b4b922a9dec2727381459cdd8ea` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |

## QubesOS/qubes-linux-kernel `main` at `e5a69ec5ac2d816a274c482051e33acccd8f9a0f` (24 files)

| File | sha256 | Verdict | Why |
|---|---|---|---|
| `0001-PCI-add-a-reset-quirk-for-Intel-I219LM-ethernet-adap.patch` | `c11870591ac1e730b82c07f50a65d915be380803ff9c0095513c79ed151be8da` | clean | FLR quirk; dom0 device setup |
| `0001-amdgpu-timeout.patch` | `9f35e222fb0a7c51171cd7b378f866a8b6f7d7954386a96efd402a806fff6eee` | clean | timeout value |
| `0001-asus-wmi-without-pci-hotplug.patch` | `0bd0d94529408d0f338455fc9a0bc9b0fad24e12c87e9da8ef267510a339f2ef` | clean | build without HOTPLUG_PCI |
| `0001-rust-fixup.patch` | `beff68c5356af39ce2cee2257f677330b708924279b67855d643e17a6da84151` | clean | build |
| `0001-sound-Disable-SG-buffer.patch` | `debc1b9a21e03f9f4d42dd4809a11d07281da955cdf5a3e95783f531b9c4a7e7` | clean | Kconfig default |
| `0002-mce-hide-EBUSY-initialization-error-on-Xen.patch` | `aac342080ccfaf94dfac3c983626629e733cd14f535c62039abf3ebc24a14707` | clean | log suppression |
| `0003-Log-error-code-of-EVTCHNOP_bind_pirq-failure.patch` | `ed845219d8a1088a9bd1700a207b4ea94b750469dad0c23912fa3cac69c42d84` | clean | log line |
| `0004-pvops-respect-removable-xenstore-flag-for-block-devi.patch` | `e5da3c5a83d935beb42288c86484158b831aeb30ba12cd6794c00ce5cec68e3b` | clean | UI hint from the backend of a disk the user chose to attach |
| `0006-block-add-no_part_scan-module-parameter.patch` | `a609f206430c3ecb3315e75159d8e0c2d4397211e463e7d67c58a39b7010ce6e` | clean | root-only hardening knob |
| `0013-xen-pcifront-pciback-Update-pciif.h-with-err-and-res.patch` | `3e5b44d6fbf1e10c9a26f98f313ddb2aee358c1ada295f66427041376669379e` | clean | error-code mapping |
| `Makefile` | `1f094b9e3d043e1c8e88e8d88033aad1eb9eb8c4ac64a737c173d2e2b2e8bcd3` | clean | build |
| `Makefile.builder` | `e6e1e6be3769e2cf288a71e92f08a99e30850197a718d2282f2cb0f89c29fdf8` | clean | build |
| `config-base` | `afeb03ee8777bce69eb634029ab522906e6b0734134c4b517eece23d227948d0` | clean (note) | Xen backends as modules; hardening options reviewed. KEXEC_FILE=y stays although config-qubes unsets KEXEC (root inside a VM only) |
| `config-qubes` | `431194bc4dec6d277eaacfc74b20ee1ab0b1e494ac8be70f1e9df60d9d34056a` | clean | INIT_ON_ALLOC/FREE, no KEXEC/HIBERNATION/PROC_KCORE, LEGACY_VSYSCALL_NONE, IO_STRICT_DEVMEM, no HOTPLUG_PCI |
| `config-qubes-minimal` | `74e6a3ca793ee58e17e283d90b5caf01c055844a0756dcb4d20d3895a4b9cce8` | clean | kernel config |
| `config-rust` | `d9ee6687d71c4f64d4b9e243fd7e8a216f61668cf78a1eaf9d018a057b130719` | clean | kernel config |
| `kernel.spec.in` | `ac74707f91df6d7c96625f92a37519422429c1f57b69616565b4efd7ed8bdcbf` | clean (note) | all patches applied by %autopatch; XSA-545/547 not applied, matching Qubes' 'No' verdicts (tracker WORKAROUNDS.md) |
| `mod-sign.sh` | `d4d41b7bb3c8455ba7c98dc2f0cbd71dd0831f5ed857b791fce56014e9f8f7e5` | clean | build |
| `xen-events-Add-wakeup-support-to-xen-pirq.patch` | `24265eb621844637def2b7911f83b77d5d7f83a8606fef99b39b324fffa907f7` | clean | irq_chip flags |
| `xen-pciback-pm-suspend.patch` | `421678d7dd92374419f93a39da60bd99dc0f0c05ff4ba5a36363eab7c4250662` | clean | root-only sysfs knobs, opt-in per device; list walk under `pcistub_devices_lock`, output bounded by PAGE_SIZE |
| `xen-pm-use-suspend.patch` | `9ec5e606ca8a5c66c516d69bc6646041bb73102a3295564fb177a6c33a5f41fb` | clean | opt-in boot parameter |
| `xsa544-linux-1.patch` | `f9033bd6d93695b5e6c9413950898a06a18c8ab754502e740303f64d2ac7338c` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `xsa544-linux-2.patch` | `7b0ce616eab546775ac098ffe943766386582c61e34c4037efd180f74c719c5e` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
| `xsa546-linux.patch` | `003e6480f3c82992ee29b8cb075db6b7de899b4b922a9dec2727381459cdd8ea` | clean | same +/- lines as the upstream advisory patch (evidence/xsa-backport-fidelity.txt) |
