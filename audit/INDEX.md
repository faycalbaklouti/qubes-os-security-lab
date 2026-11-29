# Qubes OS 4.3.2 Defensive Security Audit & Patch Index (Live Tracker)

> **Coordinated Disclosure & Defensive Notice:** All artifacts here are defensive source-code reviews, QSB-style real-life impact assessments, minimal patches, and deterministic unit/regression tests. No exploit scripts, attack payloads, or credential material are published.

## Live Progress Snapshot (18+ Repositories Audited on Remote AWS Qubes OS 4.3.2 Lab)

### Verified Defensive Patches & Regression Tests (Wave 1 — Independently Verified)

| Repository | Fix Commit (local branch) | Patch File | Verification Evidence | Key Real-Life Security / Boundary Fixes |
|---|---|---|---|---|
| `qubes-app-u2f` | `6199b24` | [qubes-app-u2f.patch](../patches/qubes-app-u2f.patch) | [u2f-usb-evidence.md](../patches/u2f-usb-evidence.md) (92/92 pytest PASS) | Out-of-bounds heap read in `hidemu.py` on `<64`-byte UHID writes; `ctap2-disable` ignored when `ctap1-disable` is set (`protocol.py`); CTAPHID channel wedge/unbounded table; malformed APDU/UTF-8 crashes |
| `qubes-app-linux-usb-proxy` | `01acd24` | [qubes-app-linux-usb-proxy.patch](../patches/qubes-app-linux-usb-proxy.patch) | [u2f-usb-evidence.md](../patches/u2f-usb-evidence.md) (18/18 unit + `sh -n` PASS) | Device serial overwriting `_name` in `core3ext.py` (misleading attach/UI identity); negated `$?` exit-status suppression & `/bin/sh` bashism in `qubes.USBDetach` / `usb-import` |
| `qubes-core-qubesdb` | `8364db1` | [qubes-core-qubesdb.patch](../patches/qubes-core-qubesdb.patch) | [qubesdb-linux-utils-evidence.md](../patches/qubesdb-linux-utils-evidence.md) (14/14 ASan+UBSan PASS) | Heap buffer underflow on empty RM key (`db-core.c:165`); NULL `memcpy` on OOM value replacement (`db-core.c:145`); WATCH/UNWATCH/OK frame desync; NULL-arg `memcpy` UB (`db-cmds.c:796`); unterminated key truncation |
| `qubes-linux-utils` | `6541d3f` | [qubes-linux-utils.patch](../patches/qubes-linux-utils.patch) | [qubesdb-linux-utils-evidence.md](../patches/qubesdb-linux-utils-evidence.md) (26/26 ASan+UBSan + `validator-test` PASS) | `gptfixer/gpt.c` exiting 0 (`EXIT_SUCCESS`) on partition table I/O error; reversed GPT LBA extents accepted; `check_gpt_header()` inside `assert()` dropped under `-DNDEBUG`; `unpack.c` memory leak, `close(AT_FDCWD)`, and negative wire errno; `genfs.c` root filename prefix bypass |

### Completed Defensive Audit Reports

| Phase | Component(s) | Report | Top Confirmed Findings | Remediation Status |
|---|---|---|---|---|
| Phase 1 | `qubes-core-qubesdb` | [phase1/qubesdb.md](phase1/qubesdb.md) | 12 findings (MEDIUM: empty RM OOB read, OOM NULL-deref, frame desync, blocking loop, client framing, Python GIL race) | **Patched & ASan/UBSan verified** |
| Phase 1 | `qubes-linux-utils` | [phase1/linux-utils.md](phase1/linux-utils.md) | 12 findings (MEDIUM: `gptfixer` exit-0 on I/O error, reversed extents, `NDEBUG` assert validation drop; `unpack.c`, `meminfo-writer`, `genfs`) | **Patched & ASan/UBSan verified** |
| Phase 1 | `qubes-core-agent-linux` | [phase1/core-agent.md](phase1/core-agent.md) | 10 findings (MEDIUM: `tar2qfile.c` silent exit-0 on `INVALID_HEADER`/`OOM`, `qopen-in-vm` mode/symlink loss; realloc leaks, `vm-file-editor` read-only log, filter prefix, shell hygiene) | Patch in progress (`qubes-core-agent-linux.patch` staged) |
| Phase 1 | `qubes-core-qrexec` | *In progress (Fable 5.2)* | Auditing C daemon/agent & Python policy engine | Active |
| Phase 1 | `qubes-gui-daemon` | *In progress (Fable 5.2)* | Auditing dom0 C X11/vchan protocol & SHM boundary | Active |
| Phase 1 | `qubes-gui-agent-linux` | *In progress (Fable 5.2)* | Auditing guest C X11/PipeWire/Pulse boundary | Active |
| Phase 1 | `qubes-core-admin` & `core-admin-linux` | *In progress (Fable 5.2 max)* | Auditing dom0 Admin API, storage, devices, backup | Active |
| Phase 2 | `qubes-app-linux-split-gpg`, `split-gpg2`, `gpg-sign` | [phase2/split-gpg.md](phase2/split-gpg.md) | 8 findings (**MEDIUM**: `multiplex.c:91-92` `(&untrusted_hdr)+total_read_len` 8x pointer-scaling stack OOB write & framing desync; `--trusted-key` persisting `TRUST_ULTIMATE` in backend `trustdb.gpg`; `split-gpg2` hex-unescape, `nocomp` curve allow-list bypass, post-`Filtered` command execution, unbounded client write buffer; `gpg-sign` post-policy case folding) | Fix & ASan/pytest DAG queued |
| Phase 2 | `qubes-app-linux-usb-proxy`, `qubes-app-u2f` | [phase2/usb-u2f.md](phase2/usb-u2f.md) | 7 findings (MEDIUM: CTAPHID OOB heap read, `ctap2-disable` bypass) | **Patched & pytest verified** |
| Phase 2 | `qubes-vmm-xen-stubdom-linux`, `qubes-core-libvirt`, `qubes-linux-kernel` | [phase2/stubdom-virt.md](phase2/stubdom-virt.md) | 9 findings (**MEDIUM**: libvirt `<emulator type>` double-free/UAF & silent stubdom drop in dom0; `xen-pciback` NULL drvdata deref on dom0 suspend panic; `vchan-socket-proxy` `EAGAIN` `insiz=-1` OOB/wrap) | Phase 2 triage running; fixes queued |
| Phase 2 | `qubes-core-admin-client`, `qubes-mgmt-salt-dom0-update` | [phase2/admin-salt.md](phase2/admin-salt.md) | 6 findings (MEDIUM: paranoid restore `finally` aborts cleanup leaving DispVM/lock/access active; Salt `dnf-cleancache` / `refresh_db` swallowing failures; `qvm-template` key path confinement) | Patch in progress (`qubes-core-admin-client.patch` staged) |
| Phase 2B | VPN NetVM Forum Setups & `sys-whonix` IP/DNS Leaks | *Active DAG* | Auditing R4.3 `qubes-core-agent-linux/network/`, 5 Qubes Forum VPN guides (`19141`, `38632`, `35168`, `19061`, `21125`), `whonix-firewall`, `qubes-core-admin-addon-whonix`, `qubes-app-linux-tor` | Queued |

> Full QSB-formatted security impact bulletins (modeled on `QubesOS/qubes-secpack/QSBs/qsb-template.txt`) will be published under [`qsb-drafts/`](qsb-drafts/) as each phase settles and is verified on live Qubes OS 4.3.2.
