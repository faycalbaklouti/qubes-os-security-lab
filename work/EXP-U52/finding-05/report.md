# EXP-U52-05: Kali Linux Qubes OS Template Recipes (Forum #19071, `Qubes-Community/Contents`, and Unman's Prebuilt `kali-core` / Forum #43654)

- **Targets:**
  - `Qubes-Community/Contents` `docs/os/pentesting/kali.md` (commit `bb88fb95974e177e12396c8cfe6e70d3ee20d6ad`, redirects straight to Forum topic #19071).
  - Qubes Forum #19071 ("Creating a Kali Linux TemplateVM", 15,242 views — #1 most-viewed Kali guide in Guides category, last post 2026-02-08).
  - Unman's prebuilt `qubes-template-kali-core-4.3.0-202608282122.noarch.rpm` (`https://qubes.3isec.org/rpm/r4.3/templates/`) and Qubes Forum #43654 ("How to install Unman's Kali Linux", 274 views, Oct 2026).
- **Classification:** **Tracker-only (forum recipes)**. Official Qubes R4.3 `templates-community` (14 RPMs: Kicksecure 18, Whonix 18) and `templates-community-testing` (53 RPMs: Arch, Kicksecure 17/18, Whonix 17/18) ship no Kali template.

## Live Qubes OS 4.3.2 findings (`aws4` `lab1`, `boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, KSM on at L0)

1. **Forum #19071 Post 1 publishes an obsolete Kali archive signing key (live `apt-get update` fails with exit 100):**
   - Post 1 gives fingerprint `44C6513A8E4FB3D30875F758ED444FF07D8D0BF6`. Kali Linux rotated its archive signing key in April 2025 to `827C8569F2518CC677FECA1AED65462EC8D5E4C5` (`Kali Linux Archive Automatic Signing Key (2025) <devel@kali.org>`, expires `2028-04-17`).
   - Following Post 1 verbatim on cloned `debian-13-xfce` (`e2e-u52-kali-tpl`) failed live (`poc/kali-live.log`):
     `Sub-process /usr/bin/sqv returned an error code (1), error message is: Missing key 827C8569F2518CC677FECA1AED65462EC8D5E4C5, which is needed to verify signature. ... OLD_KEY_APT_UPDATE_EXIT=100`
2. **Forum #19071 Step 6 trusts Kali's key globally in `/etc/apt/trusted.gpg.d/` instead of scoping it with `[signed-by=...]`:**
   - Copying `kali-key.gpg` into `/etc/apt/trusted.gpg.d/` grants the Kali signing key trust across all APT sources without an explicit `signed-by` constraint. Scoping the key to `/usr/share/keyrings/kali-archive-keyring.gpg` and using `deb [signed-by=/usr/share/keyrings/kali-archive-keyring.gpg] https://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware` worked cleanly (`NEW_KEY_APT_UPDATE_EXIT=0`, 22.3 MB fetched in 3s via `qubes.UpdatesProxy`).
3. **`apt-get full-upgrade` against `kali-rolling` + Qubes `forky` removes Qubes management and dom0-update packages:**
   - Live dry-run (`apt-get -s full-upgrade`, `poc/kali-live.log`) showed `qubes-vm-dependencies` (`4.3.9-1+deb14u1`) survives, **but** APT schedules removal of `qubes-vm-recommended`, `qubes-core-agent-dom0-updates`, `qubes-mgmt-salt-vm-connector`, `salt-common`, and `salt-ssh` (1,486 upgraded, 215 newly installed, 17 removed). Users who rely on `qubesctl` to manage templates lose Salt management on this template if they run `full-upgrade`.
   - Note: `https://deb.qubes-os.org/r4.3/vm/dists/` now publishes `forky/`, `forky-testing/`, and `forky-securitytesting/` (resolving earlier 404s reported in Posts 2 and 7).
4. **Installing `kali-linux-core` automatically enables `ssh.service` (`0.0.0.0:22` and `[::]:22`) and `rpcbind.socket`, and Post 8's `nft flush ruleset` wipes Qubes' entire guest firewall:**
   - Installing `kali-linux-core` + `kali-defaults` (`KALI_CORE_INSTALL_EXIT=0`) added 5 enabled systemd units not present on stock `debian-13-xfce`: `ssh.service`, `sshd-keygen.service`, `regenerate-ssh-host-keys.service`, `rpcbind.socket`, and `nfs-client.target`.
   - Inside the freshly booted Kali AppVM (`e2e-u52-kali-app`), `ss -tulnp` showed `sshd` actively listening on **`0.0.0.0:22`** and **`[::]:22`** (`poc/inv-kali-appvm.json`).
   - Normally Qubes' guest firewall (`table ip qubes`, `chain input { policy drop; }`, 112 lines) drops unsolicited inbound connections. However, Forum #19071 Post 8 (Feb 2026) explicitly advises Kali users to run `nft flush ruleset` inside their Kali AppVM for reverse shells. Running `nft flush ruleset` live reduced the guest nftables ruleset from **112 lines to 0 lines** (`poc/kali-live.log`), stripping all Qubes input-drop, antispoof, and forwarding rules and exposing `sshd` directly on `eth0`.
   - Conversely, the PulseAudio drop-ins warned about in Post 1 (`/usr/lib/systemd/user/pulseaudio.service.d/kali_pulseaudio.conf`) were absent on modern Debian 13/Kali (`pipewire-qubes` is used instead).
5. **Unman's prebuilt `kali-core` template (`qubes.3isec.org/rpm/r4.3/templates/`) and Forum #43654 ("Fatima Rookie Guide"):**
   - `qubes-template-kali-core-4.3.0-202608282122.noarch.rpm` (295.5 MB) is signed only by unman's personal GPG key (`4B1F400DF25651B53C4141B38B3F30F9C8C0C2EF`) and hosted in a repo with unsigned metadata (`repomd.xml.asc` HTTP 404).
   - Forum #43654 Step 9 instructs running `sudo rpm --import` of unman's key into dom0's global RPM database even though Step 10 uses `qvm-template --keyring` (which does not require adding the key to dom0's global RPM keyring), and Step 15 runs `apt update && apt upgrade` inside the AppVM (changes vanish on reboot).
   - Per Forum #19071 Posts 10-11, unman's prebuilt `kali-core` template omitted Qubes' VM repository (leaving Qubes guest packages without updates unless configured manually) and hardcoded a `.sg` Kali mirror.

## EXP-U40 Template Inventory Comparison (`fedora-44-xfce` vs `debian-13-xfce` vs built `kali-rolling` template & AppVM)

Full machine-readable inventories: `poc/inv-fedora-44-xfce.json`, `poc/inv-debian-13-xfce.json`, `poc/inv-kali-template.json`, `poc/inv-kali-appvm.json`, and `poc/kali-inventory-diff.json`.

| Dimension | `fedora-44-xfce` (bare-metal `perf3bm`) | `debian-13-xfce` (nested `aws4` `lab1`) | `e2e-u52-kali-tpl` / `e2e-u52-kali-app` (nested `aws4` `lab1`) |
|---|---|---|---|
| Total packages | 1,907 (rpm) | 1,724 (dpkg) | 1,753 (dpkg; 4 `kali-*` meta/default pkgs + `kali-linux-core` deps) |
| Qubes packages | 42 | 41 | 41 (same after `install kali-linux-core`; `full-upgrade` would remove 5 incl. `qubes-mgmt-salt-vm-connector` & `qubes-core-agent-dom0-updates`) |
| `/etc/qubes-rpc` files | 49 | 46 (lacks `RemoveAppMenusFor`, `SyncAppMenus`, `UpdateAppMenusFor`) | 46 (0 hash/mode diffs vs `debian-13-xfce`) |
| `/etc/qubes/rpc-config` files | 16 | 16 | 16 (0 hash/mode diffs vs `debian-13-xfce`) |
| Passwordless root | `qubes-core-agent-passwordless-root-4.3.48-1.fc44` | `qubes-core-agent-passwordless-root 4.3.48-1+deb13u1` | `qubes-core-agent-passwordless-root 4.3.48-1+deb13u1` (same `sudoers.d` & `00-qubes-allow-all.rules`) |
| MAC framework | SELinux `Enforcing` | AppArmor `Y` (117 loaded, 16 enforce, 25 complain) | AppArmor `Y` (118 loaded, 17 enforce incl. `tcpdump`, 25 complain) |
| Firewall backend | `nft` + `iptables`, `qubes-iptables` active | `nft` only (`iptables` absent), `qubes-iptables` active | `nft` only (`iptables` absent), `qubes-iptables` active (112 lines; **0 lines** after Post 8 `nft flush ruleset`) |
| Enabled systemd units | 75 | 59 | **64** (+5 added: `ssh.service`, `sshd-keygen.service`, `regenerate-ssh-host-keys.service`, `rpcbind.socket`, `nfs-client.target`) |
| Listening TCP sockets (AppVM) | none | none (baseline) | **`0.0.0.0:22` and `[::]:22` (`sshd`)** |
| Default `xdg-open` handlers (`http`/`pdf`/`png`/`dir`/`sh`) | `firefox` / `Evince` / `eog` / `Nautilus` / (unset) | `firefox-esr` / `atril` / `firefox-esr` / `thunar` / `vim` | `firefox-esr` / `atril` / `firefox-esr` / `thunar` / `vim` (unchanged vs `debian-13-xfce`) |

## Safer recipe recommendations (tracker-only)

1. Use Kali's current 2025 signing key (`827C8569F2518CC677FECA1AED65462EC8D5E4C5`) scoped strictly in `/usr/share/keyrings/kali-archive-keyring.gpg` with `[signed-by=...]`, never `/etc/apt/trusted.gpg.d/`.
2. Disable `ssh.service` and `rpcbind.socket` in the Kali template (`systemctl disable --now ssh.service rpcbind.socket`) unless explicitly needed.
3. Never run `nft flush ruleset` inside a Kali AppVM; instead add a targeted port allow rule inside `table ip qubes`, chain `custom-input` (e.g., `nft add rule ip qubes custom-input tcp dport 4444 accept`).
4. Keep the Kali template separate from general-purpose templates, and if using unman's prebuilt RPM, verify with `qvm-template --keyring` without running `rpm --import` into dom0's global RPM database.
