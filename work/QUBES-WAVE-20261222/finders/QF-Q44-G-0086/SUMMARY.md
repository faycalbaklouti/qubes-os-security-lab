# Audit Summary: Q44-G-0086

- **Chunk:** `Q44-G-0086` (`r44`, class `G`, 252 lines, 5 files in `qubes-vmm-xen-stubdom-linux/rootfs/`)
- **Comparison tree (`r43`):** All 5 files are byte-identical between `r43` and `r44`.
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)
- **Total functions:** 6
- **clean:** 4 (`init:get_net_arg`, `qemu-ifdown:<script-main>`, `qemu-ifup:<script-main>`, `qubes.SetAudioVM:<script-main>`)
- **lead:** 1 (`init:<script-main>`, containing 4 distinct leads in `FINDINGS.md`)
- **unreachable:** 0
- **not-built:** 1 (`qubes.VMShell:<script-main>`, commented out for development only in `rootfs/gen:115`)

## Leads Grouped by Confidence (`FINDINGS.md`, 4 total)

### High (1)
- **Q44-G-0086-01** (`qubes-vmm-xen-stubdom-linux/rootfs/init:74`): Missing vif hotplug handler breaks network isolation on HVM `netvm` change. *(Already reported as `QubesOS/qubes-issues#6829`, with open PRs `QubesOS/qubes-vmm-xen-stubdom-linux#78` and `QubesOS/qubes-vmm-xen#231`; still unfixed in `r44` and `r43`.)*

### Medium (2)
- **Q44-G-0086-02** (`qubes-vmm-xen-stubdom-linux/rootfs/init:139`): Unanchored `ifname=` parsing matches guest `boot-mode.kernelopts.*` (via `qubes.FeaturesRequest` -> `-append`) and passes `$VIFNAME` without `--` to `grep`. *(New; verified source path in `r44` and `r43`; low security impact — `grep` option injection and stubdom interface disruption/DoS, no command execution.)*
- **Q44-G-0086-03** (`qubes-vmm-xen-stubdom-linux/rootfs/init:151`): Asynchronous `/proc/kmsg` drain does not clear `/dev/kmsg` or `SYSLOG_ACTION_READ_ALL` (`dmesg`) boot logs before QEMU runs. *(Previously noted as an unfiled observation in `audit/phase2/stubdom-virt.md:157`; unfixed in `r44` and `r43`; defense-in-depth KASLR mitigation failure.)*

### Low (1)
- **Q44-G-0086-04** (`qubes-vmm-xen-stubdom-linux/rootfs/init:27`): `qrexec-agent` runs without `--no-fork-server` while `/var` is symlinked to QEMU-writable `/tmp`, allowing a compromised QEMU in `-full` stubdomains to bind `/var/run/qubes/qrexec-server.root.sock` and hijack dom0->stubdom RPCs (`qubes.SetAudioVM`, `qubes.USBAttach`). *(New; defense-in-depth post-QEMU-RCE containment gap.)*

## Notable Non-Security / Out-of-Chunk Notes
- `qubes-vmm-xen-stubdom-linux/rootfs/qubes.SetAudioVM:13`: `pactl unload-module module-vchan-sink` lacks `|| true` under `set -e`, so dynamically attaching an `audiovm` to an HVM that booted with `audiovm=None` aborts (fails closed; reliability bug only).
- `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18` + `qubes/ext/admin.py:30` (outside chunk): `@tag:backup-restore-mgmt` is permitted `admin.vm.feature.Set *` and `PROHIBITED_FEATURES` does not include `qemu-extra-args`, which flows directly into `xen.xml:191` -> `dm-argv` -> `rootfs/init`.
