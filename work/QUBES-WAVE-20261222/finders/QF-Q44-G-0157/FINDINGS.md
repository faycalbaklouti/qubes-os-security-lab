# Findings — Chunk Q44-G-0157

No leads

## Summary of Bug-Class Sweep

All 7 functions across all 6 scripts in `qubes-core-agent-linux/qubes-rpc/post-install.d/` (`10-qubes-core-agent-appmenus.sh`, `10-qubes-core-agent-features.sh`, `10-qubes-core-agent-memory-hotplug.sh`, `10-qubes-core-agent-rpc.sh`, `90-qubes-core-agent.sh`, `95-fstrim.sh`) execute inside the guest VM as `root` under `/etc/qubes-rpc/qubes.PostInstall`, which is denied by default to peer qubes (`qubes-core-admin/qubes-rpc-policy/90-default.policy`) and otherwise invoked only by guest package-manager hooks or by dom0 / an authorized template-management VM.

Each bug-class sweep came back clean for cross-boundary security defects:

- **a. C memory & integer safety**: No C code in this chunk (all 6 files are shell scripts).
- **b. Shared memory & double-fetch**: No Xen grant rings or X11 SHM; QubesDB `/qubes-vm-persistence` is dom0-written and read once, and `/features-request/*` is strictly treated and validated as untrusted guest input by dom0 (`qubes/api/misc.py:56-75`).
- **c. Path, filename & filesystem safety**: Scripts read root-owned guest files and use hardcoded paths or root-owned `/etc/qubes-rpc` / `/usr/local/etc/qubes-rpc`. The `shopt -s nullglob` + `ls /boot/vmlinuz-*` quirk in `10-qubes-core-agent-memory-hotplug.sh:6,11` lists `cwd` when no kernel is in `/boot/`, but filenames cannot contain `/`, so `"/boot/config-$kver"` cannot escape `/boot/` and causes no cross-boundary impact. Group-writability of `/run/qubes` (`0775`, group `qubes`) affecting `/run/qubes/persistent-full` in `95-fstrim.sh:6` is purely intra-VM.
- **d. Protocol framing & escaping**: All values sent via `qvm-features-request` go through guest QubesDB into dom0's ASCII safe-set and per-feature validators (`qubes/api/misc.py:69-75`, `qubes/ext/core_features.py:55-107`, `qubes/ext/supported_features.py:35-106`); no XML/desktop/X11/Assuan framing occurs in this chunk.
- **e. Command & option injection**: All variable expansions passed to `qvm-features-request`, `grep`, and `systemctl` are double-quoted and prefixed with fixed non-dash literals (preventing option injection); `advertise_systemd_service` is invoked only with 15 hardcoded literal argument tuples; no script reads stdin or `QREXEC_*` environment variables.
- **f. Policy, authorization & state machine**: `qubes.PostInstall` is default-deny for peer qubes; `qubes-firewall.service` has `[Install] WantedBy=multi-user.target` so `is-enabled` reports accurately; dom0 ignores template-based AppVM core/supported-feature requests.
- **g. Network & firewall**: No firewall, routing, DNS, or proxy rules in this chunk.
- **h. Error paths & resource exhaustion**: Uninitialized `distro` under `set -eu` in `10-qubes-core-agent-features.sh:44-74` (when `/etc/os-release` lacks `ID=`) and missing marker/version files are purely intra-VM reliability edge cases on malformed template files, not cross-boundary security defects.
- **i. Historical QSB & duplicate check**: Checked `/srv/lanes/qubeswave/history.tsv` and the `r43` vs `r44` diff (5 files identical; `10-qubes-core-agent-features.sh` adds 4 clean lines for `supported-feature.ephemeral-storage`); no prior QSBs or open advisories match defects in `post-install.d/*.sh`.
