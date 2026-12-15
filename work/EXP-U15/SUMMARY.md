# Lane EXP-U15 Summary: Deep Defensive Audit of Whonix / Kicksecure / Tor Qubes Components

- **Date:** 2026-12-12 / 2026-12-13 UTC
- **Scope:** 9 upstream repositories (`Whonix/whonix-firewall`, `Whonix/corridor`, `Whonix/kloak`, `Whonix/tirdad`, `Whonix/anon-connection-wizard`, `Whonix/sdwdate-gui`, `Whonix/uwt`, `QubesOS/qubes-app-linux-tor`, `Kicksecure/security-misc`), audited beyond `onion-grater`, `sdwdate`, and Advisories `01..65`.
- **Verification hosts:** Harness/patch builds and pre/post tests ran on `aws2` (`boot_id=03c1f25f-f96a-42fc-a8fb-568056a3ad7b`); live read-only Qubes OS 4.3.2 `sys-whonix` (`whonix-gateway-18`, Debian 13.5, kernel `6.18.66-2.qubes.fc41.x86_64`) verification ran on `aws4-lab-dom0` (`boot_id=67a87fa9-1d40-4abe-a6a0-7488be1aa60a`, recorded verbatim in `live-sys-whonix-readonly.txt`).
- **Public actions:** None (nothing posted to GitHub, mailing lists, Matrix, or tracker).

## Ranked Confirmed Findings

| Rank | ID | Severity | Component (Version) | Trust Boundary / Impact | Config | Evidence Tier | Pre-Fix -> Post-Fix Result | Upstream Status | Files |
|---|---|---|---|---|---|---|---|---|---|
| 1 | `EXP-U15-01` | **MEDIUM** | `Whonix/whonix-firewall` (`919cbd69`; shipped `3:18.9-1`) | Gateway/Workstation Tor egress -> clearnet (`enable-firewall` `firewall_lockdown()` deletes `inet filter` non-atomically and leaves stale `table ip6 nat`) | Default (on reload failure) | Isolated `ip netns` + live read-only `sys-whonix` | `OUTPUT` (`ip_forward=0`): `1301 -> 0` leaked; `FORWARD` (`ip_forward=1`): `1044 -> 0` leaked; `table ip6 nat`: stale -> removed (`finding-01/poc/{before,after}.txt`) | Eligible after verify (security) | `finding-01/{report.md,poc/,patch/}` |
| 2 | `EXP-U15-02` | **LOW** | `Kicksecure/security-misc` (`3e4f1dae`; shipped `3:53.0-1`) | Intra-VM non-`sudo` user -> PAM `pam_wheel.so group=sudo` bypassed via `su -` / `su -l` (`PAM_SERVICE=su-l`) | Conditional on Whonix 18 (`wheel-security-misc` active by default, but `permission-hardener` sets `/usr/bin/su` to `0744`; reachable whenever `su` is executable) | Real `libpam.so.0` + `pam_wheel.so` harness + live read-only `sys-whonix` | `nobody` on `su-l`: `rc=0 (Success) -> rc=6 (Permission denied)`; `sudo` user & non-`su` services unaffected (`finding-02/poc/{before,after}.txt`) | Eligible after verify (security) | `finding-02/{report.md,poc/,patch/}` |
| 3 | `EXP-U15-03` | **LOW** | `Whonix/uwt` (`5f430370`; shipped `3:10.2-1`) | Whonix `curl` -> third-party proxy (`-x*`, `-sx*`, `-K*`, `-sK*`, `-U*`, `--socks*`, `--preproxy` leak `<torS0X>0:curl-wrapper_*` creds and bypass `-K` abort) | Default Whonix `uwt` when custom proxy/config flags are used | Real `curl 8.5.0` in `unshare -n` + live read-only `sys-whonix` | `-x*`/`-sx*`/`-K*`/`-sK*`: leaked `<torS0X>0:...` (`rc=0`) -> `leaked=None` (`-K*` `rc=1`); 7 SOCKS/`-U*` flags fixed; `-H -K` false positive fixed (`finding-03/poc/{before,after}.txt`) | Eligible after verify (security/privacy) | `finding-03/{report.md,poc/,patch/}` |
| 4 | `EXP-U15-04` | **LOW** | `Kicksecure/security-misc` (`3e4f1dae`; shipped `3:53.0-1`) | Intra-VM FileManager1 caller -> `fm_shim_frontend.py` dialog newline invariant bypassed via symlink to newline-named directory (mitigated by red unsafe-char warning) | Default desktop (`fm-shim.service`) | Direct Python module harness + live read-only `sys-whonix` | Symlink `--show-folders`/`--show-items`: returned newline path (2 lines) -> `[]` rejected; normal dirs/symlinks preserved (`finding-04/poc/{before,after}.txt`) | `tracker-only (code analysis, no user report)` | `finding-04/{report.md,poc/,patch/}` |
| 5 | `EXP-U15-05` | **LOW** | `Kicksecure/security-misc` (`3e4f1dae`; regression on `main`, not in shipped `3:53.0-1`) | Functional/audit regression: `remount-secure 1` exits 1 (`syntax error`), bare `--check` audits level 1 instead of level 3, `/proc/cmdline` `remountsecure=N` crashes with `BASH_REMATCH[3]: unbound variable` | Opt-in (`remount-secure.service` disabled by default; `main` regression) | Real script in `unshare -m` with scratch `NEWROOT` & fake `/proc/cmdline` | `remount-secure 1` `rc=1 -> 0`; `--check` level 1 -> level 3; cmdline `remountsecure=2` `unbound variable -> rc=0` (`finding-05/poc/{before,after}.txt`) | `tracker-only (code analysis, no user report)` (related `#203`) | `finding-05/{report.md,poc/,patch/}` |

All 5 patches were generated with author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, verified clean with `git apply --check` on pristine upstream `HEAD`, and checked with `bash -n`, `shellcheck`, and `py_compile`.

## Audited-Clean Surfaces and Live Refutations

Full file/line/guard citations and commit SHAs are in `covered-clean.md`:

- **Audited clean beyond existing tracker advisories (`01..65`) and open issues:**
  - `Whonix/corridor` (`a2b49656`): atomic `ipset restore`, `Valid` + `Guard` consensus filtering, `ip_forward=0` before teardown (beyond Advisory 52).
  - `Whonix/kloak` (`bf7ab356`): `!NDEBUG`, mirrored ring buffer bounds, `li_device_info_unref` ordering, `draw_block` bounds clamping, userns+tmpfs+AppArmor sandbox (beyond Advisories 52, 62 and `#53`/`#57`/`#58`/`#59`/`#60`).
  - `Whonix/tirdad` (`abf518dc`): kernel livepatch lifecycle, CRNG readiness, IRQ-safe `get_random_bytes()` (beyond Advisory 44 and `#4`).
  - `Whonix/sdwdate-gui` (`3b694602`): 4 KiB frame limit, printable ASCII validation, `MAX_CLIENTS=64`, 30 s handshake timeout, `UserAccessOption`, `Qt.TextFormat.PlainText`, exact sudoers argv (beyond Advisory 44).
  - `Whonix/anon-connection-wizard` (`c0e4a555`): empty transitional package (`Depends: tor-control-panel`).
  - `QubesOS/qubes-app-linux-tor` (`c1a9dc8b`): retired/unmaintained since 2020 and confirmed unshipped in Qubes OS 4.3.2 (`live-sys-whonix-readonly.txt`).
  - `Whonix/whonix-firewall` (`919cbd69`) normal `nft --file` atomic reload path, gateway `forward` reject + `raw` antispoof, `reloadfirewall`, and `firewall-restarter` (beyond Advisories 44, 49, 62 and `EXP-U15-01`).
  - `Kicksecure/security-misc` (`3e4f1dae`): `fm-shim-backend.c`, `hide-hardware-info`, `permission-lockdown`, `block-unsafe-logins`, `permission-hardener` (beyond `#381`), sysctl/SSH/USBGuard/Polkit/GRUB configs.
- **Candidate leads refuted live (kept out of findings):**
  - `emerg-shutdown.c` unprivileged `NETLINK_KOBJECT_UEVENT` spoofing: refuted live on Linux kernel (`nobody` `sendto()` returns `EPERM`).
  - `emerg-shutdown.c` `DISK_MEDIA_CHANGE=1` vs `DEVNAME=` ordering: refuted live via synthetic kernel uevent (`envp_ext` precedes `DEVNAME`).
