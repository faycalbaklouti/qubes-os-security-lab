# Immediate Defensive Workarounds (Deployable Today on Qubes OS 4.3.2)

While waiting for upstream Qubes OS packages to merge our verified patches, administrators can deploy these **zero-risk defensive workarounds today**:

1. **`01-HIGH` `qubes-firewall` fail-open on stop/restart & VPN killswitches:**
   - Never run `systemctl restart qubes-firewall` on a live NetVM/ProxyVM with untrusted downstream qubes attached.
   - Always load custom VPN killswitches atomically via `nft -f` in a `Type=oneshot` / `RemainAfterExit=yes` unit ordered `Before=network-pre.target qubes-network.service`, disable IPv6 (`qvm-features sys-vpn ipv6 ''`) on IPv4-only tunnels, use CLI-only `qvm-firewall` rules in dom0 with zero `dns`/`icmp` allow rows, and flush conntrack (`conntrack -F`) after loading killswitch rules.
2. **`02-HIGH` Qubes-Whonix clearnet NetVM / DispVM / gateway leaks:**
   - Audit `qvm-ls --tags anon-vm -O NAME,NETVM,DEFAULT_DISPVM` in dom0; add `/etc/qubes/policy.d/30-whonix-dispvm-hardening.policy` restricting `@tag:anon-vm` `OpenURL`/`OpenInVM`/`StartApp` to `@dispvm:@tag:anon-vm`; add `qubes-network.service.d/30_whonix-firewall.conf` asserting `/run/whonix_firewall/first_run_current_boot.status`; explicitly set `qvm-features <gw2> whonix-gw 1` on custom secondary gateways.
3. **`03-MEDIUM` `qubes-gui-daemon` clipboard / icon-receiver:**
   - Avoid pasting images >9.5 MB across qubes until `double-buffer.c` is updated; after secure-copy from an untrusted qube, perform a clean secure-copy from a trusted qube (or clear clipboard) before pasting into sensitive domains.
4. **`04-MEDIUM` `split-gpg` / `split-gpg2`:**
   - Prefer `split-gpg2` over legacy `split-gpg` (avoids `multiplex.c` stack OOB and `--trusted-key` trustdb persistence); keep `allow_keygen = no` (default) in `split-gpg2`; use allow-list policies only for `qubes-gpg-signer`.
5. **`05-MEDIUM` `qubes-core-admin` dom0 stability:**
   - Restrict `qubes.ConnectTCP` policies to exact numeric allow-lists (never `deny +22` followed by `allow *`); avoid dotted qube names as `guivm`/`audiovm`; avoid ASCII control chars in backup passphrases.
6. **`08-MEDIUM` `qubes-app-u2f` `ctap2-disable`:**
   - To disable all U2F/CTAP2 until patched, disable the `qubes-u2f-proxy` service and deny `u2f.*` in dom0 qrexec policy rather than relying solely on creating both `/etc/qubes/ctap1-disable` and `/etc/qubes/ctap2-disable`.
