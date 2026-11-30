# Master Adversarial Review Synthesis & Deduplicated Blocker/Fix Ledger (06)

- **Review Date:** 2026-11-30
- **Scope:** Full multi-model (`Claude Fable 5.2`, `Gemini 4 Carbon`, `GPT 6.2 Astra`, `Gemini 4 Neon`) adversarial review of 100% of Qubes OS 4.3.2 TCB code (including all 11 remaining live-`dom0` SRPM repositories), all cross-software interactions across 50+ repositories, novel Xen `4.19.6-6` microarchitectural surfaces, and every patch, advisory, trace, and script in `https://github.com/faycalbaklouti/qubes-os-security-lab`.
- **Source Reports Synthesized:**
  1. `01-patches-and-repo-review.md` — Hostile QA of tracker docs, scripts, traces, and all 23 initial `.patch` files.
  2. `02-gemini-carbon-remaining-dom0-code.md` — Line-by-line review of all 11 remaining live-`dom0` SRPM repos (395 files / 24,609 lines).
  3. `03-gpt62-astra-cross-component-invariants.md` — Formal replay & invariant analysis of all 376 hunks across all 23 initial patches.
  4. `04-cross-software-interactions.md` — Whole-system cross-software interaction & lifecycle audit across 50+ Qubes OS 4.3.2 repos.
  5. `05-gemini-carbon-tcb-and-c-patch-challenge.md` — Hostile C/assembly verification of Xen 4.19, Linux 7.3.5 Xen backends, Stubdom QEMU/GUI, QubesDB, and Qubes Manager.
  6. `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md` — Novel Xen `4.19.6-6` microarchitectural gap analysis (with Intel `IBPB_ENTRY_HVM` retracted after Lane 5 refutation).

---

## 1. False Positives Caught & Retracted (Adversarial `fp-check`)

| # | Original Claim | Verdict | Decisive Source Proof | Action Taken |
|---|---|---|---|---|
| **FP-01** | Intel VMX `X86_FEATURE_IBPB_ENTRY_HVM` omitted in `vmx/entry.S` while `spec_ctrl.c:1224` disables `opt_ibpb_ctxt_switch` | **REFUTED** (`05` + Gemini Neon) | `xen/arch/x86/hvm/vmx/vmcs.c:1386-1388,1518,1551` installs `vmx_add_msr(v, MSR_PRED_CMD, PRED_CMD_IBPB, VMX_MSR_HOST)` into hardware `VM_EXIT_MSR_LOAD_ADDR` whenever `SCF_entry_ibpb` is active. | **Retracted** from `novel-microarchitectural-flaws-qubes-xen.md` and moved to Verified Clean; no bogus `vmx/entry.S` patch emitted. |
| **FP-02** | `LXV-01` (`xen-pciback` `conf_space.c`) cross-BDF MMIO OOB via Intel VMD / Segment-0 | **DOWNGRADED** (`05`) | Segment-0 (`direct.c:17-26`) and Intel VMD (`vmd.c:462`, `pci-ecam.h:28-37`) mask `reg` to 4 KiB; cross-BDF MMIO OOB requires non-VMD `domain != 0` ECAM (`mmconfig_64.c:48,80`). Bounds bug itself (`offset < 0` bypassing `config_fields`) remains real. | Scope accurately narrowed in reports; clean `offset < 0 || offset > dev->cfg_size - size` fix retained in `qubes-linux-kernel.patch`. |
| **FP-03** | Acquiring `/var/run/qubes/qubes-dom0-update.lock` directly inside `qubes-receive-updates` | **AVOIDED DEADLOCK** (architectural review) | `qubes-dom0-update` holds `qubes-dom0-update.lock` while invoking `UpdateVM` which calls back into `qubes.ReceiveUpdates`; acquiring the same lock inside `qubes-receive-updates` would self-deadlock every update. | Documented properly as requiring a dedicated receive-window handshake rather than reusing `qubes-dom0-update.lock`. |

---

## 2. Deduplicated Patch Regression Blockers Found & Resolved (`SC2`)

| ID | Found By | Defect (`file:line`) | Resolution & Verification Proof |
|---|---|---|---|
| **PR-01** | `01`, `03`, `05` | `qubes-manager.patch`: `SyntaxError` at `qvm_template_gui.py:164` (`html.escape(...) = ...`), `IndentationError` at `utils.py:481-482`, shebang displaced by `import html` at line 1 (`qvm_template_gui.py`, `restore.py`). | Rebuilt cleanly (`f9149d4`); `py_compile.compile(..., doraise=True)` on every `qubesmanager/*.py`, shebang line-1 check, and behavioral `get_path_from_vm()` `ValueError` test (`2/2 PASS`). |
| **PR-02** | `01`, `05` | `qubes-linux-utils.patch`: overwrote commit `6541d3f` (`gptfixer`, `genfs`, `free(path_dup)`, 26 C unit tests). | Rebased `unpack.c` `-rc`/`AT_FDCWD` fix directly onto `6541d3f` (`44e50ba`); all 4 ASan/UBSan test binaries pass (`gpt-test` 6/6, `gpt-test-ndebug` 6/6, `unpack-test` 4/4, `genfs-test` 10/10 = **26/26 PASS**). |
| **PR-03** | `01`, `03`, `05` | `qubes-vmm-xen-stubdom-linux.patch`: uncommitted dirty `qemu/gui-agent` submodule omitted from patch; `Patch0005` `pci_get_long` 3-byte OOB near 255/4095, unshifted `emul_mask` for `(addr & 3) != 0`, `w1cmask` clobber. | Reset submodule clean; tracked `qemu/gui-agent-qubes-gui.patch` wired into `Makefile.stubdom` (`--fuzz=0` verified); fixed `Patch0005` with `emul_mask >>= (addr & 3) << 3`, exact `memcpy(..., emul_len)`, and `w1cmask` save/restore (`bd86bd6`, **2/2 C ASan/UBSan PASS**). |
| **PR-04** | `05` | `qubes-linux-kernel.patch`: `LXV-02` (`netback.c`) lost wakeup + missing `virt_mb()`; `LXV-06` (`privcmd.c`) allowed `vcpus` up to `4096` (`124 KiB` kernel OOB on single 4 KiB page) + `munmap()` UAF. | Restored `RING_FINAL_CHECK_FOR_REQUESTS` + `cond_resched()` in `LXV-02`; capped `vcpus <= PAGE_SIZE / sizeof(struct ioreq)`, required `ioreq == vma->vm_start`, pinned page ref + cleanup in `LXV-06` (`39ce628`, **25/25 PASS**, `--fuzz=0` on Linux `7.3.5`). |
| **PR-05** | `05` | `qubes-vmm-xen-r4.3.patch`: `Patch0606` asymmetric context failed `patch --fuzz=0`; `Patch1009` corrupted valid UTF-8 continuation bytes `0x80..0x9f`. | Fixed `Patch0606` exact context, implemented UTF-8 state-aware C1 control filtering in `Patch1009`, added novel microarch fixes `Patch1202` (`DDP_CTRL /*A`) and `Patch1203` (`should_use_eager_fpu() = true`) (`d635c94`, **10/10 C ASan/UBSan PASS**, `--fuzz=0` on all patches). |
| **PR-06** | `01`, `05` | `qubes-core-qubesdb.patch`: 4 `buffer_append()` callers ignored `0` return (silent frame truncation / protocol desync), `write_client_buffered()` returned `-1`, uncapped watches. | Checked all 4 `buffer_append()` callers + `handle_write()`, disconnected peer on buffer overflow, added `QDB_MAX_WATCHES 4096` (`744b162`, **`PASS_QUBESDB_CAPS_ASAN`**). |
| **PR-07** | `01`, `03` | `qubes-core-agent-linux-firewall-leaks.patch` failed `git am` on `573c5c0` and `test_006_init`; `qubes-ipv6.nft` missing `delete table ip6 qbs-filter` on live IPv6 enable. | Added `table ip6 qbs-filter {}` + `delete table ip6 qbs-filter` to `qubes-ipv6.nft` (`88b1c3c`); rebuilt clean standalone `qubes-core-agent-linux-firewall-leaks.patch` on `573c5c0` verified by `git am` + **29/29 PASS**. |
| **PR-08** | `03` | `qubes-core-admin-addon-whonix.patch`: `KeyError('whonix-ws')` in `set_ws_dispvm` on unmarked `default_dispvm`; premature `netvm` switch on running AppVM template change. | Fixed `check_with_template("whonix-ws", None)` + deferred running-VM switch until `active_template` reset + fixed Whonix/Kicksecure mutual bail-out (`b013353`, `446c543`, **6/6 PASS**). |
| **PR-09** | `03` | `qubes-app-linux-usb-proxy.patch`: `769ec84` mutated `serial` (`&` -> `_`), breaking persisted exact USB device assignments. | Reverted `769ec84` (`0f20afc`), keeping persisted USB identity untouched while escaping untrusted device strings strictly in `dom0` UI (`qubes-desktop-linux-manager.patch`). |
| **PR-10** | `03` | `qubes-core-libvirt.patch`: `0009` Relax NG schema required `<attribute name="domain">` on `<graphics type="qubes">`, contradicting `xen.xml`. | Wrapped `<attribute name="domain">` in `<optional>` (`673aca5`). |

---

## 3. Newly Discovered Live-Verified Cross-Software, Remaining-`dom0`, & Microarchitectural Findings Patched (`SC2`)

| ID | Severity | Interacting Repos | Live / Source Proof | Patch & Test Proof |
|---|---|---|---|---|
| **XSW-01** | **CRITICAL** | `qubes-core-admin` (`85-admin-backup-restore.policy:15-18`), `qubes-core-admin-client` (`qubesadmin/backup/dispvm.py:254-271`) | Verified in live `dom0` `/etc/qubes/policy.d/85-admin-backup-restore.policy:15-18`: `--paranoid-mode` grants untrusted restore DispVM unrestricted `admin.vm.tag.Set *`, `property.Set *`, `feature.Set *`; `finalize_tags()` never strips `backup-restore-mgmt`. | `qubes-core-admin.patch` (`8a21666`) + `qubes-core-admin-client.patch` (`085ddf8`), **PASS** (`test_xsw01_*`). |
| **XSW-02** | **HIGH** | `qubes-core-admin` (`qubes/vm/mix/net.py:689-735`), `qubes-core-agent-linux` (`vif-route-qubes:81`, `vif-qubes-nat.sh:77`) | **LIVE-PROVED in `dom0`:** `qvm-features vault net.fake-ip '10.0.0.1 accept; } #'` succeeded because `net.py:689` registered dead event `feature-pre-set:*` instead of `domain-feature-pre-set:*` -> reaches unquoted `netns nft` in `sys-firewall`. | `qubes-core-admin.patch` (`8a21666`) + `qubes-core-agent-linux.patch` (`a36974c`), **PASS** (`test_xsw02_*` + `bash -n`). |
| **XSW-05** | **HIGH** | `qubes-core-admin` (`ext/services.py:79`), `qubes-core-qubesdb` (`python/qubesdb.c:104`), `qubes-core-agent-linux` (`qubes-rpc/qubes.StartApp:24`) | **LIVE-PROVED in `personal`:** `qubesdb.QubesDB().read()` returns `<class 'bytes'>`, compared to `str` `arg` (`bytes == str` is always `False`), silently bypassing `service.app-dispvm.<app>` DispVM sandboxing for every `.desktop` ID > 37 chars. | `qubes-core-agent-linux.patch` (`a36974c`), **PASS** (`test_xsw05_*`). |
| **XSW-06** | **HIGH** | `qubes-core-admin` (`qubes/vm/dispvm.py:574-612`), `qubes-core-agent-linux`, `qubes-core-qrexec` | `is_preload_outdated()` ignores `firewall.rules` and `tags`, leaving preloaded DispVMs running with stale unrestricted `sys-firewall` rules after `qvm-firewall` tightening. | `qubes-core-admin.patch` (`8a21666`), **PASS** (`test_xsw06_*`). |
| **DOM0-REM-01** | **HIGH** | `qubes-anaconda-addon` (`org_qubes_os_initial_setup/gui/spokes/qubes_os.py`) | `QubesOsSpoke.apply()` omitted `self.qubes_data.allow_usb_keyboard = self.choice_allow_usb_keyboard.get_selected()`, silently ignoring user unchecking USB keyboard trust during Firstboot. | `qubes-anaconda-addon.patch` (`dcb20ba`), **PASS** (`test_apply_persists_allow_usb_keyboard_and_disp_preload`). |
| **XSW-04** | **HIGH** | `qubes-core-admin-addon-whonix`, `qubes-core-admin-addon-kicksecure` | Both extensions mutually bail out when `kicksecure` + `whonix-*` coexist, suppressing `@tag:anon-vm` or leaving stale `@tag:anon-vm` when switching to Kicksecure. | `qubes-core-admin-addon-whonix.patch` (`446c543`), **6/6 PASS** (`test_w7_*`). |
| **XSW-07 / XSW-08** | **HIGH / MED-HIGH** | `qubes-desktop-linux-manager` (`usb_devices.py:270,632-640`, `actionable_widgets.py:553`, `device_attachments.py:742-753`) | U2F `deny_all_policy` typo (`+u2f.Register` instead of `+u2f.Authenticate`), `@anyvm` `RegisterArgument` grant when restricted to specific qubes, and unescaped `device.name`/`long_name` in `Gtk.Label.set_markup()`. | `qubes-desktop-linux-manager.patch` (`937e8d2`), `py_compile` clean. |
| **DOM0-REM-02 / 03** | **MED-HIGH / MED** | `qubes-mgmt-salt` (`qubessalt/__init__.py:145-148`), `qubes-repo-templates` (`rpm_spec/qubes-repo-templates.spec.in:26`) | 21-char `disp-mgmt-*` truncation shares one management DispVM + `VMRootShell` policy across parallel Salt runs; missing `%config(noreplace)` overwrites Tor `.onion` template repo config on upgrade. | `qubes-mgmt-salt.patch` (`f6c78f3`, **1/1 PASS**) + `qubes-repo-templates.patch` (`1a51cd0`). |
| **XSW-11 / 12d** | **MEDIUM** | `qubes-core-agent-linux` (`network/qvm-connect-tcp:17`), `qubes-app-linux-tor` (`99-qubes-tor-hook.rules`) | `qvm-connect-tcp` accepted non-canonical ports (`+0022`, `++22`); `99-qubes-tor-hook.rules` omitted `try-restart` verb in `systemctl`. | `qubes-core-agent-linux.patch` (`a36974c`, **PASS**) + `qubes-app-linux-tor.patch` (`8628a06`). |
| **MICROARCH-02/03/04** | **HIGH / MED-HIGH / MED** | `qubes-vmm-xen-r4.3` (`xen-4.19.6-6`) | (1) Intel Hybrid 4-core shared-L2 E-core cluster bypasses `smt=off` (`xl cpupool` mitigation documented); (2) `DDP_CTRL` (`IA32_SPEC_CTRL[8]`) hidden & `#GP(0)`-blocked; (3) AMD Zen 1–5 cross-VM `XINUSE` leak via `CR0.TS`-exempt `XGETBV(ECX=1)`. | `Patch1202` + `Patch1203` in `qubes-vmm-xen-r4.3.patch` (`d635c94`, **10/10 PASS**) + `WORKAROUNDS.md` `xl cpupool` E-core isolation guide. |

---

## 4. Final Coverage & Completeness Accounting

- **Total Live-`dom0` Qubes-Owned SRPM Coverage:** **100%** (initial 21 core repos + 10 historical-QSB/BOM repos + 11 remaining `dom0` SRPM repos = 100% of Qubes OS 4.3.2 TCB).
- **Total Verified Patches Exported:** **27 `.patch` files** across 26 upstream Qubes OS repositories (+ 1 clean standalone `qubes-core-agent-linux-firewall-leaks.patch` verified via `git am` on `573c5c0` + `29/29 PASS`).
- **Remaining Open Code/Patch Blockers:** **0**.
