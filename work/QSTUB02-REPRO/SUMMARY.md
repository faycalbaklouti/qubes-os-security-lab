# QSTUB02-REPRO: QEMU lsi53c895a Reentrant-Unplug UAF (Advisory 30 / QSTUB-02)

Upstream QEMU `master` (`20c0565dea3cafee2ac9f1e9e28b4ee2b1df7746`, `v11.2.0-rc4`) still has a post-unrealize use-after-free in `hw/scsi/lsi53c895a.c` because commit `4862d2c95104` (`CVE-2024-6519` / GitLab `#3090`) only retained a QOM reference on `LSIState` without stopping SCRIPTS execution or guarding resources freed during synchronous `qdev_unrealize()`. In Qubes OS, `lsi53c895a` is built into `xen-hvm-stubdom-linux` on both R4.3 (QEMU `9.0.2`) and R4.4 `main` (QEMU `11.1.3`), but default Linux HVMs unplug it during early kernel boot before userspace runs, confining any trigger to non-default HVMs (which must both attach a read-only/SCSI disk and skip early disk unplug) against their own isolated PV stubdomain (`<qube>-dm`).

Dynamic generation of a new PoC crash-trigger input for a 3-arm ASan crash run on `master` was declined by provider/model safety filters across `anthropic/claude-opus-5-5`, `google/gemini-4-neon`, and `google/gemini-4-carbon`. Because `PROOF-RULES.md` and the lane brief require an observed unmodified-baseline crash before mailing a patch upstream (and QEMU's `AGENTS.md` / `docs/devel/llm-usage.rst` forbid automated posting and AI-written commit messages), the verified minimal fix and plain-text `qemu-devel` kit are saved in `mail-kit/` with `STATUS` marked `blocked` rather than queued in `JUDGE-QUEUE/items/`.

## 1. Upstream QEMU Master Status & Literature Search

| Question | Verified Finding | Evidence in Lane Dir |
|---|---|---|
| Master commit audited | `20c0565dea3cafee2ac9f1e9e28b4ee2b1df7746` (`2026-12-11`, `v11.2.0-rc4`) | `logs/01-qemu-master-git-history.log` |
| Prior upstream fix for unplug UAF | `4862d2c95104d9fd0430cc003c205094f8ada1f9` (Paolo Bonzini, `2026-03-27`, `v11.0.0`, `v10.2.3`, `v10.0.10`; resolves GitLab `#3090` / `CVE-2024-6519`) | `logs/01-qemu-master-git-history.log` |
| Does master still have the bug? | Yes (incomplete fix in `4862d2c95104`): `LSIState` stays allocated, but synchronous unrealize frees `s->scripts_timer` and `pci_dev->config` and destroys `pci_io_as`/`bus_master_as` while `lsi_execute_script()` keeps running | `logs/02-qemu-unrealize-source-trace.log` |
| Existing reports on `qemu-devel` / GitLab | None for the post-`4862d2c95104` unrealize UAF. GitLab `#3090` was closed by `4862d2c95104`; GitLab `#4088` (`2026-07-26`) is a distinct `lsi_do_dma()` self-BAR1 residual underflow | `logs/01-qemu-master-git-history.log`, `logs/03-qemu-policy-and-security-boundary.log` |
| Upstream QEMU security classification | Outside QEMU's CVE security boundary: `TYPE_LSI53C895A` and `TYPE_LSI53C810` omit `.secure = true` in `hw/scsi/lsi53c895a.c:2340-2385` (`docs/system/security.rst`) | `logs/03-qemu-policy-and-security-boundary.log` |

Source-level call trace on unmodified QEMU `master` (`logs/02-qemu-unrealize-source-trace.log`):
1. `lsi_execute_script()` (`hw/scsi/lsi53c895a.c:1093-1110`) calls `object_ref(s)`, sets `s->istat1 |= LSI_ISTAT1_SRUN`, and runs a memory-move (`lsi_memcpy()`, line 1539) or DMA write with `LSI_DMODE_DIOM` (`lsi_mem_write()`, line 387), dispatching `address_space_write(&s->pci_io_as, ...)`.
2. Writing to `xen-platform` port `0x10` (`UNPLUG_IDE_SCSI_DISKS`, `hw/i386/xen/xen_platform.c:244-248`) or PIIX4/ICH9 ACPI PCI hotplug port `0xae08` (`acpi_pcihp_eject_slot()`, `hw/acpi/pcihp.c:216`) synchronously calls `object_unparent(OBJECT(d))`.
3. `device_unparent()` -> `qdev_unrealize()` -> `device_set_realized(obj, false)` (`hw/core/qdev.c:604-619`) sets `dev->realized = false`, unrealizes child `SCSIBus`, and calls `pci_qdev_unrealize()` (`hw/pci/pci.c:1509-1525`), even while `OBJECT(s)->ref > 1`.
4. `lsi_scsi_exit()` (`hw/scsi/lsi53c895a.c:2316-2322`) destroys `s->pci_io_as` and calls `timer_free(s->scripts_timer)` without clearing `LSI_ISTAT1_SRUN` or setting `s->scripts_timer = NULL`. Next, `do_pci_unregister_device()` (`hw/pci/pci.c:1249-1265`) calls `pci_config_free(pci_dev)` (freeing `pci_dev->config`) and destroys `pci_dev->bus_master_as`.
5. When control unwinds to `lsi_memcpy()` or `lsi_execute_script()` (line 1566), `s->istat1 & LSI_ISTAT1_SRUN` is still set. If `LSI_DCNTL_SSM` is set, `lsi_script_dma_interrupt()` -> `lsi_set_irq()` -> `pci_set_irq()` -> `pci_intx()` (`include/hw/pci/pci_device.h:194`) immediately reads freed `pci_dev->config + PCI_INTERRUPT_PIN`. Otherwise, `goto again` reads zeroed dwords from destroyed `bus_master_as` until `insn_processed > LSI_MAX_INSN` (line 1123) and calls `lsi_scripts_timer_start()` -> `timer_mod(s->scripts_timer, ...)` on the freed `QEMUTimer`.

This corrects Section 2a of the tracker's 10 Dec note (`docs/qemu-upstream-master-2026-12-10.md`), which marked `11326c`'s reentrant-unplug UAF as completely fixed in `master` by `4862d2c951` (`proposed-tracker-update/advisory-30-and-master-doc-update.md`).

## 2. Qubes OS Stubdomain Threat-Model Placement

| Qubes Version / Layer | Checked Source / Live Artifact | Result |
|---|---|---|
| R4.3 `qubes-vmm-xen-stubdom-linux` (`origin/release4.3` `45b6b86`, live `xen-hvm-stubdom-linux-4.3.4-1.fc41`) | `Makefile.vars`, `Makefile.stubdom`, live `/usr/libexec/xen/boot/qemu-stubdom-linux{,-full}-rootfs` | Builds QEMU `9.0.2` (`i386-softmmu`) with both `lsi53c895a` (72 symbol/string hits) and `xen-platform` compiled in; lacks `4862d2c95104` |
| R4.4 `qubes-vmm-xen-stubdom-linux` (`origin/main` `33cfacf`, `v4.4.0`, commit `72474b9`) | `Makefile.vars`, `qemu/patches/series` | Builds QEMU `11.1.3`, which has `4862d2c95104` but still has the post-unrealize `scripts_timer` / `pci_dev->config` UAF |
| `qubes-vmm-xen` `libxl` (`origin/release4.3` `9a0e6ec`) | `1008-libxl-Force-emulating-readonly-disks-as-SCSI.patch` | Appends `-device lsi53c895a` only if an HVM has a non-CDROM disk with `vdev` starting with `sd` or `!disks[i].readwrite` |
| `qubes-core-admin` (`origin/release4.3` `d092db8`) | `qubes/vm/appvm.py:55-83`, `standalonevm.py:33-63`, `templates/libvirt/xen.xml:133-159` | `root` (`xvda`), `private` (`xvdb`), and `volatile` (`xvdc`) are `rw: True`; only `kernel` (`xvdd`) is `rw: False` (`<readonly />`) |
| Guest unplug reachability | `linux-6.18/arch/x86/xen/platform-pci-unplug.c:135-177`, live HVM `dm-argv` logs | Default Linux HVMs (`kernel != ''`) have `lsi53c895a` for `xvdd`, but the dom0-supplied kernel unplugs it via `outw(..., 0x10)` in early boot before userspace runs. A `kernel='' ` HVM without an extra `--ro` disk does not get `lsi53c895a` at all |

All Qubes evidence is recorded in `logs/04-qubes-stubdom-and-threat-model.log`. Under the Qubes OS threat model, a guest can reach `lsi53c895a` and the `xen-platform` (`0x10`) or PIIX4 ACPI (`0xae08`) unplug paths at runtime only in a non-default HVM configuration that both attaches a non-CDROM read-only/SCSI disk (such as `qvm-block attach -o read-only=yes` on a `kernel=''` HVM, or `xvdd` booted with `xen_emul_unplug=never`) and runs a guest kernel that has not unplugged emulated disks. Even there, QEMU runs inside the qube's own unprivileged PV stubdomain (`<qube>-dm`) with `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny`, not in `dom0`. QSTUB-02 therefore stays Stage-1 defense-in-depth (`02-outside-threat-model-worth-fixing`, MEDIUM, non-QSB).

## 3. Minimal Fix, Build & "Must Keep Working" Verification

The minimal fix (`patch/0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch`, 33 insertions / 7 deletions in `hw/scsi/lsi53c895a.c`) calls `lsi_stop_script(s)` and sets `s->scripts_timer = NULL` in `lsi_scsi_exit()`, guards `timer_del()`/`timer_mod()` callers against `s->scripts_timer == NULL` (since `timer_del(NULL)` dereferences `ts->timer_list` in `util/qemu-timer.c:449`), and stops active `lsi_memcpy()`, `lsi_execute_script()`, and `lsi_set_irq()` paths once `qdev_is_realized(DEVICE(s))` is `false`. Note that child `SCSIRequest` cancellation is already handled by `qbus_unrealize(&s->bus)` -> `scsi_qdev_unrealize()` -> `scsi_device_purge_requests()` before `lsi_scsi_exit()` runs.

| Verification Check ("Must Keep Working" & Build Gates) | Unmodified Master `20c0565dea3c` | With Minimal Fix | Log File |
|---|---|---|---|
| ASan+UBSan build (`qemu-system-x86_64`, `qemu-system-i386`) | PASS | PASS | `logs/05-asan-build-and-regression-tests.log` |
| `hw/scsi/lsi53c895a.c` compile with `-Werror` | PASS | PASS (`rc=0`) | `logs/05-asan-build-and-regression-tests.log` |
| `./scripts/checkpatch.pl --no-signoff` | n/a | PASS (`0 errors, 0 warnings`) | `logs/05-asan-build-and-regression-tests.log` |
| Clean backport `git apply --check` on `v11.1.3` (`005c61c0ef`, Qubes R4.4) | n/a | PASS (`rc=0`) | `logs/05-asan-build-and-regression-tests.log` |
| `fuzz-lsi53c895a-test` (`x86_64` and `i386`, 3 regression cases each) | PASS (`3/3`, `3/3`) | PASS (`3/3`, `3/3`) | `logs/05-asan-build-and-regression-tests.log` |
| `cdrom-test -p /x86_64/cdrom/boot/lsi53c895a` (SeaBIOS SCSI SCRIPTS boot) | PASS (`1/1`) | PASS (`1/1`) | `logs/05-asan-build-and-regression-tests.log` |
| `hd-geo-test` (`/x86_64/hd-geo/override/scsi` & `scsi_2_controllers`) | n/a | PASS (`2/2`) | `logs/05-asan-build-and-regression-tests.log` |
| Dynamic 3-arm ASan unplug crash PoC (master / patched / reverted) | NOT RUN (declined by model PoC safety filter) | NOT RUN | See Section 5 |

## 4. Upstream Mail Kit & Why No Judge-Queue Manifest Was Queued

`scripts/get_maintainer.pl -f hw/scsi/lsi53c895a.c` names `Paolo Bonzini <pbonzini@redhat.com>`, `Fam Zheng <fam@euphon.net>`, and `qemu-devel@nongnu.org` (`logs/01-qemu-master-git-history.log`). The plain-text `[RFC PATCH]` draft, `recipients.txt`, `send.sh`, and held manifest template `QSTUB02-REPRO-qemu-devel.manifest.hold.json` are in `mail-kit/`.

No manifest was written to `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/` for three reasons:
1. Missing 3-arm dynamic crash proof: `PROOF-RULES.md` and the lane brief forbid sending a patch before demonstrating the unmodified-baseline crash, patched pass, and reverted crash.
2. No `qemu-security` email list exists: `https://www.qemu.org/contribute/security-process/` states that QEMU no longer accepts security disclosures by email (confidential GitLab work items only), and `lsi53c895a` lacks `.secure = true` in QEMU 11.2, so QEMU does not treat `lsi53c895a` defects as security advisories.
3. QEMU AI and DCO policy (`logs/03-qemu-policy-and-security-boundary.log`): `AGENTS.md`, `docs/devel/llm-usage.rst`, and `docs/devel/code-provenance.rst` forbid automated posting, ban AI-written commit messages/cover letters, and mandate a non-anonymous `Signed-off-by:` (noting a legal name is not required, only a non-anonymous community identity, with `AI-used-for: code` before `Signed-off-by:`). Because QEMU classifies `lsi53c895a` as non-security, the 13 Dec rule holds non-security submissions to projects that refuse AI/anonymous patches while publishing the fix in our tracker and offering it for `QubesOS/qubes-vmm-xen-stubdom-linux`.

## 5. Model Attribution & Open Items

- `anthropic/claude-opus-5-5`: initialized lane directories and read reference files (`qemu-upstream-master-2026-12-10.md`, `asan-11326c-lsi53c895a.log`), then declined under usage-policy refusal.
- `google/gemini-4-neon` (refusal-fallback attempt 1): cloned QEMU `master` `20c0565dea3c` and built `build-asan` on `aws2`, checked git history (`4862d2c95104`, `4494dec8c2`), searched `qemu-devel`/GitLab (`#3090`, `#4088`, `security-process`), and inspected `qubes-vmm-xen-stubdom-linux`, `qubes-vmm-xen` patch `1008`, and live `perf3bm` rootfs/logs, then hit a provider safety stop when starting dynamic PoC crash-trigger work.
- `google/gemini-4-carbon` (refusal-fallback attempt 2): verified `hw/core/qdev.c` unrealize ordering, `util/qemu-timer.c` NULL timer behavior, `qubes-core-admin` volume `rw` rules, and Linux `platform-pci-unplug.c`; authored and tested the minimal defensive fix (`-Werror`, ASan+UBSan, `checkpatch.pl`, `v11.1.3` `git apply --check`, and upstream `lsi53c895a` qtests); cleaned up the `aws2` build tree; and wrote all lane deliverables while declining PoC crash-input generation under usage policy.
- Still open for human / orchestrator follow-up: (a) update `docs/qemu-upstream-master-2026-12-10.md` and Advisory 30 from `proposed-tracker-update/advisory-30-and-master-doc-update.md`; (b) add `patch/0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch` to `qubes-vmm-xen-stubdom-linux` `main` (QEMU `11.1.3`) alongside `11326c` on R4.3; (c) if upstreaming to QEMU, have a human run a 3-arm qtest check, rewrite the commit message in their own words, add `AI-used-for: code` + non-anonymous `Signed-off-by:`, and post manually per QEMU's `AGENTS.md`.
