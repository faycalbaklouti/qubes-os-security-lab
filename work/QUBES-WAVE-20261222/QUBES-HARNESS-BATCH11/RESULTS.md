# QUBES-HARNESS-BATCH11 Verification Results

Deterministic, defensive, source-bound verification harnesses run on `<lab-host>` against the exact unmodified pinned `r44` and `r43` source trees under `<lanes>/qubeswave/trees/`. Duplicate checks were performed first against `<lanes>/qubeswave/history.tsv` and `<lanes>/qubeswave/ref/tracker/` (`advisories/`, `audit/`, `docs/`, `patches/`, `proofs/`, `work/`).

## Summary Table

| # | lead_id | verdict | r44_affected | r43_affected | evidence_tier | decisive_lines | real_qubes_impact | remaining_live_gap |
|---|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0101-05` (`qubes.ConnectTCP:5`) | `duplicate` | yes | yes (identical) | Source + C ASan/UBSan (`sanitize_name`) + unmodified Bash harness (`work/lead01_connecttcp.log`) | Duplicate of `audit/phase1/core-admin.md:108-116` (`L4`), `advisories/02-.../11-LOW-...:68-71`, `history.tsv:153`, `patches/qubes-core-admin.patch:25-39`. New facet reproduced: `PORT=PATH` leaks dom0 `PATH` via stderr (`syntax error: operand expected`); `DOM0_NUM-999` vs `-1000` numeric oracle; `022`/`+22` -> port `22`, `0177777` -> port `46705`. Refuted sub-claims: `a[$(id)]` sanitized to `a___id__` (no RCE); `0131094` rejected by Bash (`value too great for base`). | Opt-in only (`90-default.policy:22` denies `qubes.ConnectTCP` by default; requires custom wildcard `qubes.ConnectTCP *` targeting `dom0`). Low confidentiality (dom0 env vars) + policy port-deny bypass; no RCE. | None needed for core bug (already patched in tracker); live dom0 env-var set under `qrexec-daemon` if upstreaming env-leak note. |
| 2 | `Q44-G-0110-04` + `Q44-G-0137-03` (`core_features.py:155`, `qubesvm.py:2832`) | `duplicate` | yes | yes | Source + Python AST + C ASan/UBSan (`getopt_long`) (`work/lead02_bootmode.log`) | Exact duplicate of `N1` in `docs/audits/entry-points-2026-12-17.md:225`, `work/ENTRY-VMDATA-20261217-ver/SUMMARY.md:14,42-47`, `work/ENTRY-VMDATA-20261217/FINDINGS.md:81-89`, `work/EXP-U7/covered-clean.md:90`. Confirmed both `r44`/`r43` omit `--` in `run_service()`/`run()` (`start_qrexec_daemon` has `--`); `-h`/`-z` -> `usage(0)` (false exit 0), `-l...` -> `optind(4) >= argc(4)` `usage(1)` (no dom0 RCE). | Default policy (`qubes.FeaturesRequest` from StandaloneVM/TemplateVM), but non-security (`bug:low`): affects only calls targeting the attacker's own VM or its template's AppVMs; no dom0 RCE. | None (already empirically tested on bare-metal shipped `qrexec-client` in `ENTRY-VMDATA-20261217-ver`). |
| 3 | `Q44-G-0148-01` (`dnf-plugin-downloadurl.py:140`) | `reproduced-harness` | yes | yes (identical) | Unmodified `DownloadCommand.run` + real `curl 8.5.0` (`work/lead03_downloadurl.log`) | XML `&#10;` decoded href emits 6 lines including `file:///.../tmp...` and `-V`; `--urlprotocols=https` crashes with `NameError: name 'urllib' is not defined`; real `curl --fail --silent --continue-at 0 -L "$url" -o -` reads `LOCAL_UPDATEVM_CANARY_DATA_12345` (`rc=0`) and executes `-V` (`rc=0`). | Conditional (`sys-whonix`/Debian DNF4 UpdateVM + third-party/HTTP repo or compromised mirrorlist/repo; default `qubes-templates-itl` uses HTTPS metalink hash pinning). SSRF / local file read / curl option injection inside UpdateVM; dom0 `rpmcanon` still rejects non-RPM data. | Verify in live Debian/Whonix DNF4 template whether `libdnf2`/`librepo` XML and mirrorlist parsers preserve `&#10;` in `pkg.location` and non-HTTP schemes in `getMirrors()`. |
| 4 | `Q44-G-0101-06` (`qubes.GetRandomizedTime:27`) | `reproduced-harness` | yes | yes (identical) | Unmodified `qubes.GetRandomizedTime` x400 live run (`work/lead04_getrandomizedtime.log`) | `N=400` calls in `3.64s`: adjusted span `359.803s`, midrange estimate `1798000278.337` vs true wall clock `1798000279.301` (`error = -0.964s`, integer second diff `-1s`). | Default Qubes OS policy (`90-default.policy:34,38`): compromised `@tag:anon-vm` (Whonix) bypasses `qubes.GetDate` deny to recover dom0 UTC second and tick phase (anonymity/policy confidentiality bypass, no code exec). | Confirm on live Qubes Whonix `@tag:anon-vm` whether Xen PV wallclock already exposes equivalent clock/skew and whether maintainers treat dom0 clock hiding as an enforced boundary. |
| 5 | `Q44-G-0146-03` (`network/setup-ip:42`) | `reproduced-harness` | yes | yes (identical) | Unmodified `setup-ip` + `qubes-iptables` + `qubes-ipv6.nft` in live Linux netns with real ICMPv6 RA (`work/lead05_setup_ip.log`) | `configure_network_nm` writes `[ipv6]\nmethod=ignore`; `qubes-iptables start` with IPv6 off loads `qubes-ipv6.nft`; netns `eth0` keeps `accept_ra=1, autoconf=1, accept_redirects=1`; real ICMPv6 RA through `qubes-ipv6.nft` installs `2001:db8:dead:0:cc3b:6dff:fe73:599b/64` and `default via fe80::... proto ra`; control `accept_ra=0` blocks both. | Compromised upstream NetVM (`sys-net`/ProxyVM) -> downstream VM using `disable-default-route` or IPv4-only VPN: injects global IPv6 address + `::/0` route (default on unpatched `r43`/`r44` due to `qubes-iptables:38`, and on any `ipv6=1` VM even after PR `#710`). | Verify stock Fedora/Debian Qubes template sysctls keep kernel default `net.ipv6.conf.eth0.accept_ra=1` and test plaintext IPv6 egress past an IPv4-only VPN in a live VM. |
| 6 | `Q44-G-0156-02` (`vm-log.c:70`) | `duplicate` | yes | no (`vm-log.c` absent in `r43`) | Unmodified `r44` `vm-log.c` + `unicode.c` + `qube-name.c` compiled `-Wall -Wextra -fsanitize=address,undefined` (`work/lead06_vmlog.log`) | Duplicate of `AUDIT:exp-u36-2026-12-14` (`history.tsv:261`, `docs/audits/exp-u36-2026-12-14.md:31,82`, `proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/README.md:14,44`). ASan/UBSan clean (`gcc rc=0`); `openlog` called with `option=0x3 (LOG_PID=1 LOG_CONS=1)`, `<0>` and `<8>` call `syslog(prio=0, IS_LOG_EMERG=1)`. | Opt-in only (`qubes.Log` has no default allow policy in `90-default.policy`; R4.4 only). Cross-qube `wall` terminal spam/spoofing in log VM via `systemd-journald` `ForwardToWall=yes`; `LOG_CONS` only matters if run as root. | None (`exp-u36` already observed `<0>` terminal delivery live on R4.4.1). |
| 7 | `Q44-G-0160-01` (`qubesagent/xdg.py:96`) | `reproduced-harness` | yes | yes (identical) | Unmodified `qubesagent/xdg.py:launch` on real `dbus-run-session` + `Gio.DesktopAppInfo` (`work/lead07_xdg_dbus.log`) | Both `dbus_branch` (`xdg.py:96-129`) and `gio_fallback` (`xdg.py:137`) activate via `dbus-daemon` and drop `XDG_DATA_DIRS=/usr/share/qubes/xdg-override` (keeping session `XDG_DATA_DIRS` and `XDG_DATA_HOME`); `control_keyfile` (`DBusActivatable=false`) preserves `XDG_DATA_DIRS="/usr/share/qubes/xdg-override"` and `XDG_DATA_HOME=null`. | Opt-in per-app feature (`service.app-dispvm.<app>`), affecting short app IDs (`<= 37` chars, e.g. `org.gnome.Nautilus`) on cold start whenever `.desktop` has `DBusActivatable=true`: silently fails open so files/URLs open inside the trusted AppVM instead of a DispVM. | Test live on Fedora/Debian GNOME template with `service.app-dispvm.org.gnome.Nautilus=1` (and check whether `xdg-desktop-portal` also escapes `XDG_DATA_DIRS`). |
| 8 | `Q44-G-0163-04` (`qubesappmenusext/__init__.py:275`) | `reproduced-harness` | yes | yes | Unmodified `CoreFeatures` + `AppmenusExtension` on `r44` and `r43` (`work/lead08_template_postinstall.log`) | Both `r44` and `r43`: `guivm=None` and `guivm=sys-gui` both fire `template-postinstall` and invoke `('runuser', '-u', 'dom0user', '--', 'env', 'DISPLAY=:0', 'qvm-sync-appmenus', 'untrusted-standalone')` in dom0 with no timeout. | First `qrexec=1` `FeaturesRequest` from a StandaloneVM/TemplateVM: bypasses `vm.guivm` (`sys-gui`/`None`) isolation and `qubes.SyncAppMenus` deny policy to parse untrusted appmenus/icons in dom0; also hangs `FeaturesRequest` indefinitely if `qubes.GetAppmenus` stalls (even under default dom0 GUI). | Confirm live on dom0 with a `guivm=None` / `guivm=sys-gui` StandaloneVM and `qubes.SyncAppMenus` denied that `qvm-sync-appmenus` still connects to `qubes.GetAppmenus` in dom0. |
| 9 | `Q44-G-0164-03` (`qubes.GpgImportKey.service:2`) | `reproduced-harness` | yes | unknown (`split-gpg` absent in pinned `r43` tree) | Unmodified `qubes.GpgImportKey.service` with real `gpg2 2.4.4` + Assuan `pinentry` logger (`work/lead09_gpg_import.log`) | `[9A]` Protected secret key triggers `pinentry` with attacker `SETDESC` (`SPOOFED VAULT PROMPT...`) + `GETPIN`. `[9B]` Control `--batch --pinentry-mode=cancel` stops `pinentry` (`0` bytes) but GnuPG 2.4.4 still imports the secret key (`secret keys imported: 1`)! `[9C]` Unprotected secret key bundled with benign pubkey silently imported (`sec:...A5B76DA50D438F0A`). | Opt-in classic Split GPG (`qubes.GpgImportKey` approved by user or `allow` policy). VaultVM `pinentry` UI spoofing + silent secret-key injection into VaultVM private keyring; missing `gpg-server.c` QSB-084 hardening (`--batch`, `--disable-dirmngr`, `--photo-viewer=/bin/true`). | Verify graphical `pinentry` popup visibility in a live VaultVM X11/Wayland session and verify an import filter (e.g. stripping secret packets or `--import-options`) blocks secret-key import cleanly. |
| 10 | `Q44-S-0033-01` (`qvm_copy_nautilus.py:73`) | `duplicate` | yes | yes (identical) | C ASan/UBSan (`unicode.c`) + unmodified Nautilus scripts + `Gio.File` (`work/lead10_nautilus_recent.log`) | Code bug duplicate of `EXP-U12-04` (`proofs/QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/README.md:6,24-25,42,71-73`, `0001-init-nautilus-no-deref-chown-and-decode-recent-uris.patch:51-96`, `work/EXP-U12-ver/SUMMARY.md:14,90`). New security angle reproduced: `qubes_pure_string_safe_for_display` accepts `Q4 Report` and `Q4%20Report`; all 3 scripts pass twin path delivering `ATTACKER_SUBSTITUTED_CONTENT` with `basename='contract.pdf'` (and `qvm_dvm_nautilus.py` omits `--`). | Narrow opt-in preconditions: GNOME/Nautilus template (default is Xfce/Thunar) + attacker plants benign & `%20` twin paths + user opens benign file and triggers Copy/Move/DispVM specifically from Nautilus Recent view. Confused-deputy cross-qube file substitution. | Live GNOME `gvfsd-recent` end-to-end check on a Fedora/Debian GNOME template if escalating beyond `EXP-U12-04`. |
| 11 | `Q44-G-0152-02` (`qubes.RestoreById:40`) | `reproduced-harness` | yes | yes (identical) | Unmodified `qubes.RestoreById` in `unshare -Urm` mount namespace (`work/lead11_restorebyid.log`) | `[11A]` File mode leaks `Backup location: /tmp/private/secret-vault-2026.backup` to stderr. `[11B]` Command mode leaks command string to stderr, exits `rc=141` (SIGPIPE at `wait $!` under `set -e`), leaking `/tmp/tmp.*/backup-data` (`before=0 after=1`). `[11C]` Early `tar2qfile` failure (`rc=2`) leaks FIFO dir (`before=1 after=2`) AND leaves background subshell wedged in `wait_for_partner` (`open(O_WRONLY)`). | Default policy (`85-admin-backup-restore.policy:29`) during `--paranoid-mode` backup restore of an untrusted backup: compromises opaque-ID confidentiality (`$backup_location` path/command/inline creds leaked to untrusted DispVM) + `/tmp` FIFO & stuck process leak in `@tag:backup-restore-storage` (command mode). | Confirm stderr reaches `@tag:backup-restore-mgmt` over live qrexec (no `qubes.RestoreById.config` redirects stderr in source). |
| 12 | `Q44-G-0105-03` (`admin.py:2083`) + `Q44-G-0111-02` (`ext/pci.py:394`) | `reproduced-harness` | yes | yes | Unmodified `r44` & `r43` `qubes.api.admin`, `qubes.devices`, `qubes.device_protocol`, `qubes.ext.pci`, `qubes.utils` (`work/lead12_admin_pci.log`) | Both `r44` & `r43`: `[12A-1]` `from_qarg` raises `KeyError` before `fire_event_for_permission` (partial overlap with withdrawn `H05A-04` patch `03-UNSAFE-...:22-23,85-122`); `[12A-2]` `frontend_domain` oracle before permission check + stores `frontend_domain='vault'` inside `work`'s assigned collection; `[12B-1]` `on_device_get_pci` returns `PCIDevice(backend=work)` (`on_device_list_pci` returns `[]`); `[12B-2]` `02_00.0`, `0000_02_00.0`, `work+02_00.0` all alias `00_1c.0-00_00.0` (`pci_0000_02_00_0`); `[12B-3]` `on_domain_pre_start` calls dom0 `nodeDeviceLookupByName('pci_0000_02_00_0')` + `dettach()`. | Opt-in limited GuiVM or delegated mgmtvm with device API access: VM-existence oracles + in-memory `frontend_domain` spoofing (`12A`), plus bypass of `+dom0+*` or canonical-PCI-path deny policies to bind/pass dom0 physical PCI hardware (`12B`). | Live dom0 `xen.xml` / `pci.xml` libvirt attach verification of a non-dom0-backend / raw-BDF PCI assignment on a started HVM. |

---

## Verbatim Decisive Outputs (by Lead)

### Lead 1 — `Q44-G-0101-05` (`duplicate`, `work/lead01_connecttcp.log`)
Duplicate citations:
- `<lanes>/qubeswave/ref/tracker/audit/phase1/core-admin.md:108-116` (`L4. qubes.ConnectTCP checks the port with shell arithmetic`)
- `<lanes>/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md:68-71`
- `<lanes>/qubeswave/history.tsv:153` (`ADV:11-LOW-dom0-qubesd-startup-and-save-failures`)
- `<lanes>/qubeswave/ref/tracker/patches/qubes-core-admin.patch:25-39` and `patches/verified/post-saturation/pass2-unified/qubes-core-admin-{main,r43}.patch:26-40`

```text
input=PATH         -> sanitized=PATH         unchanged=YES
input=EUID-999     -> sanitized=EUID-999     unchanged=YES
input=a[$(id)]     -> sanitized=a___id__     unchanged=NO
--- PORT=PATH ---
<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes-rpc/qubes.ConnectTCP: line 5: [[: <lanes>/QUBES-HARNESS-BATCH11/tmp/tmp.xrXGJy6Igi:/usr/bin:/bin: syntax error: operand expected (error token is "<lanes>/QUBES-HARNESS-BATCH11/tmp/tmp.xrXGJy6Igi:/usr/bin:/bin")
--- PORT=DOM0_NUM-999 ---
SOCAT_CALLED argv=(STDIO TCP:localhost:DOM0_NUM-999)
--- PORT=DOM0_NUM-1000 ---
Invalid port provided
--- PORT=022 ---
SOCAT_CALLED argv=(STDIO TCP:localhost:022)
--- PORT=+22 ---
SOCAT_CALLED argv=(STDIO TCP:localhost:+22)
--- PORT=0177777 ---
SOCAT_CALLED argv=(STDIO TCP:localhost:0177777)
--- PORT=0131094 ---
<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes-rpc/qubes.ConnectTCP: line 5: [[: 0131094: value too great for base (error token is "0131094")
getaddrinfo('022') -> port=22
getaddrinfo('+22') -> port=22
getaddrinfo('0177777') -> port=46705
```

### Lead 2 — `Q44-G-0110-04` + `Q44-G-0137-03` (`duplicate`, `work/lead02_bootmode.log`)
Duplicate citations:
- `<lanes>/qubeswave/ref/tracker/docs/audits/entry-points-2026-12-17.md:225`
- `<lanes>/qubeswave/ref/tracker/work/ENTRY-VMDATA-20261217-ver/SUMMARY.md:14,42-47`
- `<lanes>/qubeswave/ref/tracker/work/ENTRY-VMDATA-20261217/FINDINGS.md:81-89`
- `<lanes>/qubeswave/ref/tracker/work/EXP-U7/covered-clean.md:90`

```text
case1 (-h without --):
  -> getopt hit 'h' -> usage(0) [FALSE EXIT 0, no exec]
case2 (-z without --):
  -> getopt hit '?' -> usage(0) [FALSE EXIT 0, no exec]
case3 (-l without --):
  -> optind(4) >= argc(4), local_prog=/bin/id:QUBESRPC qubes.SuspendPre dom0 -> usage(1) [ABORT, no RCE]
case4 (-h WITH --):
  -> OK dom=vm1 remote_cmd=-h:QUBESRPC qubes.SuspendPre dom0 local_prog=NULL
[r44] core_features handles boot-mode.default-user without username validation: True, run_service_dd=False, run_dd=False
[r43] core_features handles boot-mode.default-user without username validation: True, run_service_dd=False, run_dd=False
```

### Lead 3 — `Q44-G-0148-01` (`reproduced-harness`, `work/lead03_downloadurl.log`)
```text
=== [r44] Importing unmodified dnf-plugin-downloadurl.py ===
  [0] XML &#10; decoded href = 'pkg.rpm\nfile://<lanes>/QUBES-HARNESS-BATCH11/tmp/tmp9_1gjh1i\n-V'
  [1] Unsanitized DownloadCommand.run stdout lines (6):
      line[0] = 'https://mirror.example/repo/pkg.rpm'
      line[1] = 'file://<lanes>/QUBES-HARNESS-BATCH11/tmp/tmp9_1gjh1i'
      line[2] = '-V'
  [2] --urlprotocols=https crashed with NameError: name 'urllib' is not defined
  [3] Feeding DownloadCommand.run output into real curl matching qvm-template-repo-query:115:
      curl url='file://<lanes>/QUBES-HARNESS-BATCH11/tmp/tmp9_1gjh1i' -> rc=0 first_stdout='LOCAL_UPDATEVM_CANARY_DATA_12345'
      curl url='-V' -> rc=0 first_stdout='curl 8.5.0 (x86_64-pc-linux-gnu) libcurl/8.5.0 OpenSSL/3.0.13 zlib/1.3 brotli/1.1.0 zstd/1.5.5 libidn2/2.3.7 libpsl/0.21'
```

### Lead 4 — `Q44-G-0101-06` (`reproduced-harness`, `work/lead04_getrandomizedtime.log`)
```text
r44 vs r43 sha256 match: True
Samples N=400 in 3.64s
True start wall clock t0 = 1798000279.301 (int=1798000279)
Adjusted min=1798000098.435, max=1798000458.239, span=359.803 (expected <= 360.0)
Midrange estimate = 1798000278.337 (error vs true t0 = -0.964s)
Recovered integer UTC second = 1798000278 vs actual 1798000279 (diff=-1s)
```

### Lead 5 — `Q44-G-0146-03` (`reproduced-harness`, `work/lead05_setup_ip.log`)
```text
[ipv6]
method=ignore
nft: Applying firewall rules: NFT_LOADED: -f /tmp/lead05-R0KPbv/qubes-ipv6.nft
nft load qubes-ipv6.nft rc: 0
eth0 sysctls after setup-ip:
  net.ipv6.conf.eth0.accept_ra = 1
  net.ipv6.conf.eth0.autoconf = 1
  net.ipv6.conf.eth0.accept_redirects = 1
  net.ipv6.conf.eth0.forwarding = 0
AFTER RA ip -6 addr on eth0:
    inet6 2001:db8:dead:0:cc3b:6dff:fe73:599b/64 scope global tentative dynamic mngtmpaddr
AFTER RA ip -6 route on eth0:
default via fe80::78d4:ceff:fecc:a161 proto ra metric 1024 expires 599sec hoplimit 64 pref medium
AFTER CONTROL RA global addrs: ''
AFTER CONTROL RA default routes: ''
```

### Lead 6 — `Q44-G-0156-02` (`duplicate`, `work/lead06_vmlog.log`)
Duplicate citations:
- `<lanes>/qubeswave/history.tsv:261` (`AUDIT:exp-u36-2026-12-14`)
- `<lanes>/qubeswave/ref/tracker/docs/audits/exp-u36-2026-12-14.md:31,82`
- `<lanes>/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qubes-log-service/README.md:14,44`

```text
r44 vm-log.c exists=True, r43 vm-log.c exists=False
gcc rc=0
WRAP_OPENLOG ident="qubes.Log(untrusted)" option=0x3 (LOG_PID=1 LOG_CONS=1) facility=8
WRAP_SYSLOG prio=0 (IS_LOG_EMERG=1 IS_LOG_ALERT=0) msg="<0>FAKE_EMERGENCY_WALL_BROADCAST"
WRAP_SYSLOG prio=0 (IS_LOG_EMERG=1 IS_LOG_ALERT=0) msg="<8>FAC1_EMERG_MOD8"
WRAP_SYSLOG prio=1 (IS_LOG_EMERG=0 IS_LOG_ALERT=1) msg="<1>FAKE_ALERT"
WRAP_SYSLOG prio=6 (IS_LOG_EMERG=0 IS_LOG_ALERT=0) msg="<6>NORMAL_INFO"
```

### Lead 7 — `Q44-G-0160-01` (`reproduced-harness`, `work/lead07_xdg_dbus.log`)
```text
PARITY qubesagent/xdg.py: r44=37d4edd8b4f0 r43=37d4edd8b4f0 identical=True
MODE=dbus_branch rc=0
  dbus_service_received = {"via": "dbus-service", "XDG_DATA_DIRS": "<lanes>/QUBES-HARNESS-BATCH11/tmp/lead07-_r028w_9/share:/usr/local/share:/usr/share", "XDG_DATA_HOME": "<lanes>/QUBES-HARNESS-BATCH11/tmp/lead07-_r028w_9/session_data_home"}
  direct_exec_received  = NONE
MODE=gio_fallback rc=0
  dbus_service_received = {"via": "dbus-service", "XDG_DATA_DIRS": "<lanes>/QUBES-HARNESS-BATCH11/tmp/lead07-_r028w_9/share:/usr/local/share:/usr/share", "XDG_DATA_HOME": "<lanes>/QUBES-HARNESS-BATCH11/tmp/lead07-_r028w_9/session_data_home"}
  direct_exec_received  = NONE
MODE=control_keyfile rc=0
  dbus_service_received = NONE
  direct_exec_received  = {"via": "direct-exec", "XDG_DATA_DIRS": "/usr/share/qubes/xdg-override", "XDG_DATA_HOME": null}
```

### Lead 8 — `Q44-G-0163-04` (`reproduced-harness`, `work/lead08_template_postinstall.log`)
```text
=== [r44] Testing unmodified CoreFeatures + AppmenusExtension.on_template_postinstall ===
  guivm=None (headless): events_fired=['template-postinstall'] dom0_subproc_calls=[(('runuser', '-u', 'dom0user', '--', 'env', 'DISPLAY=:0', 'qvm-sync-appmenus', 'untrusted-standalone'), {})]
  guivm=sys-gui (isolated GuiVM): events_fired=['template-postinstall'] dom0_subproc_calls=[(('runuser', '-u', 'dom0user', '--', 'env', 'DISPLAY=:0', 'qvm-sync-appmenus', 'untrusted-standalone'), {})]
=== [r43] Testing unmodified CoreFeatures + AppmenusExtension.on_template_postinstall ===
  guivm=None (headless): events_fired=['template-postinstall'] dom0_subproc_calls=[(('runuser', '-u', 'dom0user', '--', 'env', 'DISPLAY=:0', 'qvm-sync-appmenus', 'untrusted-standalone'), {})]
  guivm=sys-gui (isolated GuiVM): events_fired=['template-postinstall'] dom0_subproc_calls=[(('runuser', '-u', 'dom0user', '--', 'env', 'DISPLAY=:0', 'qvm-sync-appmenus', 'untrusted-standalone'), {})]
```

### Lead 9 — `Q44-G-0164-03` (`reproduced-harness`, `work/lead09_gpg_import.log`)
```text
=== [9A] Unmodified qubes.GpgImportKey.service with passphrase-protected secret key ===
PINENTRY_INVOKED
ASSUAN_CMD: SETDESC Please enter the passphrase to import the OpenPGP secret key:%0A%22SPOOFED VAULT PROMPT: Enter Vault Master Password <<redacted-email>>%22%0A255-bit EDDSA key, ID 853446A79242404A,%0Acreated 2026-12-23.%0A
ASSUAN_CMD: SETPROMPT Passphrase:
ASSUAN_CMD: GETPIN
=== [9B] Control: hardened gpg2 --no-tty --batch --pinentry-mode=cancel --disable-dirmngr --photo-viewer=/bin/true --import ===
gpg: key 853446A79242404A: secret key imported
--- pinentry.log (expected empty) ---
(bytes=0)
=== [9C] Unmodified qubes.GpgImportKey.service with bundled benign pubkey + unprotected secret key ===
gpg: key A5B76DA50D438F0A: secret key imported
sec:-:255:22:A5B76DA50D438F0A:1798000518:::-:::scESC:::+::ed25519:::0:
```

### Lead 10 — `Q44-S-0033-01` (`duplicate`, `work/lead10_nautilus_recent.log`)
Duplicate citations:
- `<lanes>/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/README.md:6,24-25,42,71-73`
- `<lanes>/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/0001-init-nautilus-no-deref-chown-and-decode-recent-uris.patch:51-96`
- `<lanes>/qubeswave/ref/tracker/work/EXP-U12-ver/SUMMARY.md:14,90`
- `<lanes>/qubeswave/ref/tracker/docs/uncovered-territories-coverage-2026-12-12.md:107`

```text
qubes_pure_string_safe_for_display("Q4 Report") = TRUE
qubes_pure_string_safe_for_display("Q4%20Report") = TRUE
GIO RFC3986 URI:   file://<lanes>/QUBES-HARNESS-BATCH11/tmp/lead10-4wm2mg0s/Q4%20Report/contract.pdf
GIO decoded path:  <lanes>/QUBES-HARNESS-BATCH11/tmp/lead10-4wm2mg0s/Q4 Report/contract.pdf
  qvm_copy_nautilus: spawned=['/usr/lib/qubes/qvm-copy-to-vm.gnome', '.../Q4%20Report/contract.pdf'] has_dashdash=False -> content_delivered='ATTACKER_SUBSTITUTED_CONTENT' basename='contract.pdf'
  qvm_move_nautilus: spawned=['/usr/lib/qubes/qvm-move-to-vm.gnome', '.../Q4%20Report/contract.pdf'] has_dashdash=False -> content_delivered='ATTACKER_SUBSTITUTED_CONTENT' basename='contract.pdf'
  qvm_dvm_nautilus: spawned=['/usr/bin/qvm-open-in-dvm', '.../Q4%20Report/contract.pdf'] has_dashdash=False -> content_delivered='ATTACKER_SUBSTITUTED_CONTENT' basename='contract.pdf'
```

### Lead 11 — `Q44-G-0152-02` (`reproduced-harness`, `work/lead11_restorebyid.log`)
```text
=== [11A] File-mode RestoreById: stderr leaks registered backup path ===
Backup location: /tmp/private/secret-vault-2026.backup
Performing restore from backup file /tmp/private/secret-vault-2026.backup
=== [11B] Command-mode RestoreById: stderr leaks cmd + early SIGPIPE abort leaks FIFO dir ===
Backup location: dd if=/dev/zero bs=65536 count=200 status=none
Redirecting dd if=/dev/zero bs=65536 count=200 status=none to STDOUT
rc=141
Leaked /tmp/tmp.* dirs after SIGPIPE early exit: before=0 after=1
=== [11C] Command-mode RestoreById: tar2qfile exits non-zero (without opening FIFO) under set -e leaks FIFO + wedged bg process ===
Backup location: echo SECRET_TOKEN_XYZ_CMD_LEAK
rc=2
Leaked /tmp/tmp.* dirs after early failure: before=1 after=2
Wedged background process still blocked on FIFO open(O_WRONLY):
1223700       1 S    wait_for_partner     bash <lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/qubes.RestoreById idcmd02
```

### Lead 12 — `Q44-G-0105-03` + `Q44-G-0111-02` (`reproduced-harness`, `work/lead12_admin_pci.log`)
Partial duplicate note: `Q44-G-0105-03`'s `from_qarg` `KeyError` oracle was previously noted in withdrawn `H05A-04` patch `<lanes>/qubeswave/ref/tracker/patches/third-pass/withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch:22-23,85-122`; `Q44-G-0105-03`'s `frontend_domain` oracle/spoofing and all of `Q44-G-0111-02` (`ext/pci.py:394`) are new.

```text
================ [r44] Lead 12 Verification ================
  --- [12A-1] Q44-G-0105-03: from_qarg KeyError oracle BEFORE fire_event_for_permission ---
    vm_device_unassign(arg='vault+xvda+_'): perm_called=True exc=DeviceNotAssigned: 'block device vault:xvda:* not assigned to work'
    vm_device_unassign(arg='no-such-vm+xvda+_'): perm_called=False exc=KeyError: 'no-such-vm'
  --- [12A-2] Q44-G-0105-03: frontend_domain oracle + spoofed frontend_domain stored in AssignedCollection ---
    vm_device_assign(fe='no-such-vm'): perm_called=False result=ProtocolError: 'no-such-vm'
    vm_device_assign(fe='vault'): perm_called=True result=ASSIGNED_OK
    work.devices[block] stored assignments (1): [('vault', 'work', 'xvda', b"device_id='*' port_id='xvda' devclass='block' backend_domain='work' mode='auto-attach' frontend_domain='vault'")]
  --- [12B-1] Q44-G-0111-02: on_device_get_pci missing vm.qid != 0 check vs on_device_list_pci ---
    on_device_list_pci(work qid=5): []
    work.devices[pci][00_1f.0]: type=PCIDevice backend=work libvirt_name=pci_0000_00_1f_0
  --- [12B-2] Q44-G-0111-02: non-canonical BDF aliasing + bridged raw BDF bypasses is_pci_path ---
    is_pci_path(00_1c.0-00_00.0)=True -> libvirt_name=pci_0000_02_00_0
    is_pci_path(02_00.0)=False -> libvirt_name=pci_0000_02_00_0 (SAME=True)
    is_pci_path(0000_02_00.0)=False -> libvirt_name=pci_0000_02_00_0 (SAME=True)
    non-dom0 backend work + 02_00.0 -> backend=work libvirt_name=pci_0000_02_00_0 (SAME=True)
  --- [12B-3] Q44-G-0111-02: on_domain_pre_start binds dom0 physical PCI from non-dom0 backend assignment ---
    bind_pci_to_pciback calls on dom0 libvirt_conn: [('lookup', 'pci_0000_02_00_0'), ('lookup', 'pci_0000_02_00_0'), ('lookup', 'pci_0000_02_00_0'), ('dettach', 'pci_0000_02_00_0')]
```
(Exact same five results reproduced on `r43` in `work/lead12_admin_pci.log`.)
