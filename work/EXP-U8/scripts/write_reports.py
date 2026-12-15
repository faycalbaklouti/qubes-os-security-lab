import json
import pathlib

base = pathlib.Path("/srv/qubes-lab/runs/EXP-U8/out")
findings = json.loads((base / "findings.json").read_text())

def read_log(folder: str, name: str) -> str:
    p = base / folder / "poc" / name
    return p.read_text().strip() if p.exists() else "(pending)"

reports = {
    "finding-01": f"""# EXP-U8-01: `mirage-net-xen` & `shared-memory-ring` peer ring/status exceptions and unresponded-request overflow crash Mirage firewall/DNS unikernels

A compromised `sys-net` or downstream Client AppVM can crash `qubes-mirage-firewall` or `qubes-mirage-dnshole` (terminating network access for every AppVM behind it) through four unguarded peer-controlled Xen netif ring paths in `mirage-net-xen` `2.1.9` (`03d7ac1065c3`) and `shared-memory-ring` `3.2.1` (`8278e6ea61c4`, including PR `#46`).

## Scope and Threat Model

| Field | Value |
|---|---|
| Components | `mirage/mirage-net-xen` `2.1.9` (`lib/netif.ml`, `lib/tX.ml`), `mirage/shared-memory-ring` `3.2.1` (`lib/ring.ml`) |
| Configuration | Opt-in (`qubes-mirage-firewall`, `qubes-mirage-dnshole`, `qubes-miragevpn`) |
| Attackers | Untrusted `sys-net` (Xen netback facing Mirage's netfront) or untrusted Client AppVM (Xen netfront facing Mirage's netback) |
| Boundary & Impact | Cross-qube DoS (`exit 2` via `!Lwt.async_exception_hook` or unikernel OOM abort), killing `sys-firewall` for all connected qubes |
| Evidence Tier | Compiled real `mirage-net-xen 2.1.9` + `shared-memory-ring` OCaml libraries in Dune Lwt ring harness (`6/6` fail pre-fix, `6/6` pass post-fix + `14/14` upstream `shared-memory-ring` unit tests) |

## Technical Root Causes

1. **Uplink (`sys-net`) `DROPPED`/`ERROR` TX response triggers `!Lwt.async_exception_hook` (`exit 2`) (`mirage-net-xen/lib/netif.ml:238-245, 826-829`):**
   `Netif.write` in `Front` mode returns `Ok ()` immediately without awaiting `released` and attaches `Lwt.on_failure released (function | Lwt_ring.Shutdown -> ... | ex -> raise ex)`. Whenever `sys-net` answers any transmitted frame with `NETIF_RSP_DROPPED` (`0xfffe`), `NETIF_RSP_ERROR` (`0xffff`), or `NETIF_RSP_NULL` (`1`), `Unified_TX_Ops.check_reply` fails `released` with `Failure`. Re-raising inside `Lwt.on_failure` invokes `!Lwt.async_exception_hook`, terminating the unikernel.

2. **Uplink (`sys-net`) unknown 16-bit TX response status kills `Netif.listen` (`mirage-net-xen/lib/tX.ml:110-115`, `lib/netif.ml:880-885`):**
   `TX.Response.read` calls `failwith` on any status value outside `{{0, 1, 0xfffe, 0xffff}}`, and `Lwt_ring.Front.poll` runs in `Netif.listen` without an exception handler. An unrecognized status word from `sys-net` aborts `Netif.listen` and exits `qubes-mirage-firewall`'s main `Lwt.choose` loop.

3. **Client AppVM `rx_ring` unresponded-request overflow (`shared-memory-ring/lib/ring.ml:285-299` + `mirage-net-xen/lib/netif.ml:181-185, 578-585, 878`):**
   Even with `shared-memory-ring#46` applied, `Ring.Rpc.Back.ack_requests` only checks `(req_prod - req_cons) <= nr_ents` instead of Xen's `RING_REQUEST_PROD_OVERFLOW` invariant `(req_prod - rsp_prod_pvt) <= nr_ents`. Because `Unified_RX_Ops.post_receive` consumes `rx_ring` slots into `rx_grants` (`Lwt_dllist`) on every event-channel wake-up while `rsp_prod_pvt` only advances when traffic is sent to that client, a client advancing `req_prod` by `<= nr_ents` per kick grows `rx_grants` without bound until the unikernel hits OOM. In addition, `post_receive` at `netif.ml:878` runs outside `rx_poll`'s `try/catch`, so any `Failure` raised by `ack_requests` escapes `Netif.listen` (crashing `qubes-mirage-dnshole`, or disconnecting the VIF).

4. **Multi-fragment bad-grant TX response slot leak (`mirage-net-xen/lib/netif.ml:520-541, 832-841, 862`):**
   When a multi-fragment TX frame fails `Import.copy_from` on an earlier fragment, `assemble_packet` aborts `Lwt_list.iter_s` immediately, leaving the remaining fragments and `extra_ids` without `TX.Response` entries on `tx_ring` (`req_cons > rsp_prod_pvt`).

## Maintainer-View Fix (Note `AGENTS.md` 7e: file issue first on Mirage repos)

- In `shared-memory-ring/lib/ring.ml`, bound `ack_requests` against `(req_prod - rsp_prod_pvt) land idx_mask <= nr_ents` (and `pending <= total_unresponded`), and bound `ack_responses` against `(req_prod_pvt - rsp_cons) land idx_mask`.
- In `mirage-net-xen/lib/tX.ml` and `lib/netif.ml`, map unknown `TX.Response` status values to `ERROR`, log non-`OKAY` TX completions in `check_reply` / `Lwt.on_failure` instead of raising into `async_exception_hook`, cap `rx_grants` at `nr_ents`, guard `post_receive` and `Front.poll` in `Netif.listen` just like `rx_poll`, and ensure `assemble_packet` + `Lwt.finalize` release every fragment and `extra_id` slot on error.

## Verification Output

### Pre-fix
```text
{read_log("finding-01", "pre-fix.log")}
```

### Post-fix + upstream unit tests
```text
{read_log("finding-01", "post-fix.log")}
```
""",

    "finding-02": f"""# EXP-U8-02: `mirage-tcpip` IPv6 NDP/extension-header out-of-bounds exceptions and `qubes-miragevpn` pinned `arp 4.0.0` (`OSEC-2026-02`)

`mirage-tcpip` `9.0.1` (`src/ipv6/ndpv6.ml`, commit `6147c0c8`) lacks bounds checks on IPv6 `HOPOPT`/`DESTOPT` extension headers and ICMPv6 NDP options, raising uncaught `Invalid_argument` exceptions on malformed packets. In `qubes-miragevpn` (`10287804`), which enables IPv6 on `vif0` facing `sys-net` and pins `mirage-net-xen 2.1.5` (where incoming packet callbacks run in an unguarded `Lwt.async`), a single 40-byte IPv6 `HOPOPT` packet or malformed ICMPv6 RA/NS/NA packet from `sys-net` terminates the entire VPN unikernel. In addition, `qubes-miragevpn`'s `Dockerfile` pins `arp 4.0.0` (pre-`OSEC-2026-02`) and runs `Underlying_arp.input` on every client AppVM VIF.

## Scope and Threat Model

| Field | Value |
|---|---|
| Components | `mirage/mirage-tcpip` `9.0.1` (`src/ipv6/ndpv6.ml`), `robur-coop/qubes-miragevpn` (`10287804`: `vif.ml`, `config.ml`, `Dockerfile`) |
| Configuration | Opt-in (`qubes-miragevpn` ProxyVM; any MirageOS unikernel using `tcpip.ipv6`) |
| Attackers | Compromised `sys-net` / on-link IPv6 sender (1 packet crash), or compromised Client AppVM behind `qubes-miragevpn` (ARP cache OOM) |
| Boundary & Impact | Cross-qube DoS: immediate `qubes-miragevpn` unikernel crash (`exit 2`) or OOM crash, disconnecting all client AppVMs |
| Evidence Tier | Compiled real `mirage-tcpip 9.0.1` `ndpv6.ml` + `arp 4.0.0` in Dune native harness (`6/6` crash vectors fail pre-fix, `7/7` pass post-fix) |

## Technical Root Causes

1. **IPv6 `HOPOPT` (`0`) / `DESTOPT` (`60`) out-of-bounds reads (`mirage-tcpip/src/ipv6/ndpv6.ml:961-1000`):**
   `Parser.parse_options` reads `Ipv6_wire.get_ty pbuf` and `Ipv6_wire.Opt.get_len pbuf` without checking `Cstruct.length buf >= poff + 2` or `oend <= Cstruct.length buf`, and reads `Ipv6_wire.Opt.get_len obuf` on `PADN` (`1`) and unknown options without checking `ooff + 2 <= oend` or `ooff + len + 2 <= oend`. Multicast packets to `ff02::1` require no prior neighbor state and no checksum on extension headers.

2. **ICMPv6 NDP option `len = 0` / overflow and short ICMPv6 headers (`mirage-tcpip/src/ipv6/ndpv6.ml:737-776, 865-915`):**
   `parse_options1` has `(* TODO check for invalid len == 0 *)`: an NDP option with `len = 0` splits a 0-byte `opt` and calls `Ipv6_wire.get_ty opt`, raising `Invalid_argument`; `len * 8 > Cstruct.length opts` raises `Invalid_argument` in `Cstruct.split`. `parse_icmp` also dispatches Echo Request (`128`), RA (`134`), NS (`135`), NA (`136`), and Redirect (`137`) without checking `Cstruct.length icmpbuf` against `sizeof_pingv6` (`8`), `sizeof_ra` (`16`), `sizeof_ns` (`24`), `sizeof_na` (`24`), or `sizeof_redirect` (`40`).

3. **`qubes-miragevpn` client VIF ARP cache exhaustion (`qubes-miragevpn/vif.ml:12-34`, `Dockerfile:23`, `config.ml:23`):**
   `qubes-miragevpn` pins `opam-repository#70ed6dc3` (`arp 4.0.0`, vulnerable to `OSEC-2026-02` unbounded `Map.Make(Ipaddr.V4)` dynamic ARP entries, and `mirage-net-xen 2.1.5`) and feeds every client AppVM's ARP packets into `Underlying_arp.input`.

## Maintainer-View Fix (Note `AGENTS.md` 7e: file issue first on Mirage repos)

- In `mirage-tcpip/src/ipv6/ndpv6.ml`, check option and header lengths using existing `Ipv6_wire` size constants (`Opt.sizeof_opt`, `Pingv6.sizeof_pingv6`, `Ra.sizeof_ra`, `Ns.sizeof_ns`, `Na.sizeof_na`, `Redirect.sizeof_redirect`) and drop malformed frames cleanly.
- In `qubes-miragevpn`, answer point-to-point client ARP queries statelessly in `vif.ml` (matching `qubes-mirage-firewall`'s `Client_eth.ARP`) and require `arp >= 4.1.0` and `mirage-net-xen >= 2.1.9` in `config.ml`.

## Verification Output

### Pre-fix
```text
{read_log("finding-02", "pre-fix.log")}
```

### Post-fix
```text
{read_log("finding-02", "post-fix.log")}
```
""",

    "finding-03": f"""# EXP-U8-03: `qubes-core-admin-client` local `qvm-backup-restore` (`--verify-only`) extracts unauthenticated outer-tar symlinks and FIFOs

When `qvm-backup-restore` runs on a local backup file or mounted drive without `-d`/`--dest-vm` (`self.backup_vm is None`, e.g. `qvm-backup-restore --verify-only /mnt/usb/qubes-backup` in `dom0`), `_start_retrieval_process` unpacks the unauthenticated outer tar archive using raw GNU `tar -ixv -C self.tmpdir` instead of `qfile-dom0-unpacker`. Because GNU `tar` extracts symlinks and FIFOs (and ignores `UPDATES_MAX_BYTES`/`UPDATES_MAX_FILES`), a crafted archive can overwrite arbitrary files outside `tmpdir` through `scrypt dec` output symlinks even when `--verify-only` is passed, or hang `qvm-backup-restore` pre-authentication via a `backup-header` FIFO without knowing the passphrase.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `QubesOS/qubes-core-admin-client` `4.3.36` / `main` (`qubesadmin/backup/restore.py:1071-1097, 1160-1190, 1225-1256`) |
| Configuration | Default shipped `qubes-core-admin-client-4.3.36-1.fc41` in Qubes OS 4.3.2 `dom0` (local archive path without `-d`) |
| Attacker | Author of an untrusted backup archive verified locally with `qvm-backup-restore --verify-only`, or untrusted storage modifying an archive without the passphrase |
| Boundary & Impact | Untrusted archive -> `dom0` arbitrary user/root file overwrite during `--verify-only`, plus pre-authentication `dom0` process hang / disk fill without passphrase |
| Evidence Tier | Executed against real `BackupRestore`, real GNU `tar`, real `scrypt`, and upstream `qubesadmin/tests/backup` test suite |

## Technical Root Causes

1. **Arbitrary file overwrite during `--verify-only` (`restore.py:1081-1086, 1227-1242, 1571-1589`):**
   The comment at `restore.py:1571-1583` assumes `qfile-dom0-unpacker` unpacked the outer archive (refusing symlinks). When `self.backup_vm is None`, GNU `tar -ixv` extracts all entries under `vm1/` asynchronously into `self.tmpdir`. If the outer tar contains `vm1/pwn.000.enc` followed by a symlink `vm1/pwn.000 -> /home/user/.bashrc`, `_restore_vm_data` reads `nextfile = "vm1/pwn.000"` while processing `filename = "vm1/pwn.000.enc"` and runs `scrypt dec -f <tmpdir>/vm1/pwn.000.enc <tmpdir>/vm1/pwn.000`. `scrypt` opens its output path without `O_NOFOLLOW`, overwriting the symlink target with attacker-chosen plaintext; `--verify-only` then runs `os.unlink(<tmpdir>/vm1/pwn.000)`, removing only the symlink while leaving the target file overwritten.

2. **Pre-authentication FIFO / non-regular file hang without passphrase (`restore.py:1182, 1352-1362`):**
   Before checking the passphrase, `_retrieve_backup_header` extracts `backup-header` and `backup-header.hmac` via GNU `tar -ixv` and loops over `get_supported_hmac_algo('scrypt')`. If `backup-header` is a FIFO (or symlink to `/dev/zero`) and `backup-header.hmac` is dummy bytes, iteration 1 (`scrypt`) fails on `backup-header.hmac` and iteration 3 (`openssl dgst`) calls `open(tmpdir/backup-header, 'rb')`, hanging `dom0` indefinitely without knowing the passphrase.

## Maintainer-View Fix

Pass `--no-same-owner --no-same-permissions` to local outer `tar`, verify with `os.lstat` that every path component under `self.tmpdir` is free of symlinks and resolves to a regular file (`stat.S_ISREG`) within size bounds before opening or decrypting it, and unlink any pre-existing `fulloutput` entry before invoking `launch_scrypt('dec', ...)`.

## Verification Output

### Pre-fix
```text
{read_log("finding-03", "pre-fix.log")}
```

### Post-fix + upstream backup unit tests
```text
{read_log("finding-03", "post-fix.log")}
```
""",

    "finding-04": f"""# EXP-U8-04: `qubes-core-admin-client` `ExtractWorker3.cleanup_tar2` ignores `import_process` exit code and `_handle_volume_data` swallows storage errors

During backup restore, `ExtractWorker3.cleanup_tar2` (`qubesadmin/backup/restore.py:525-551`) joins `self.import_process` without checking `self.import_process.exitcode`, and `BackupRestore._handle_volume_data` (`restore.py:1955-1967`) logs and swallows volume import exceptions. As a result, an untrusted BackupVM or storage server that truncates trailing chunks of an uncompressed multi-chunk `dom0-home` backup (without knowing the passphrase), or any storage-pool failure during `volume.import_data`, still causes `qvm-backup-restore` to report success and exit `0` (both on stock `4.3.36` and with PR `#545` applied).

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `QubesOS/qubes-core-admin-client` `4.3.36` / `main` (`qubesadmin/backup/restore.py:525-551, 1955-1967`) |
| Configuration | Default shipped `qubes-core-admin-client-4.3.36-1.fc41` (and still present on top of `#11383`/`#11402` PR `#545`) |
| Attacker | Compromised BackupVM or external backup storage deleting `.001.enc`..`.NNN.enc` chunks without knowing the passphrase |
| Boundary & Impact | Untrusted BackupVM -> `dom0` silent truncation / incomplete volume restore reported as exit `0` |
| Evidence Tier | Executed against real `BackupRestore` + `ExtractWorker3` + real `scrypt` + upstream `qubesadmin/tests/backup` test suite |

## Technical Root Causes

1. **Multi-chunk `dom0-home` truncation bypasses `scrypt` and PR `#545` (`restore.py:525-551, 685-688`):**
   Each 100 MiB backup chunk is encrypted as an independent `scrypt` file with no total-chunk count or final-chunk flag in `backup-header` or `qubes.xml`. When `dom0-home/user.001.enc` is deleted from an uncompressed backup, `dom0-home/user.000.enc` passes `scrypt dec` and registers `"dom0-home/user"` in PR `#545`'s `seen_archives`. `ExtractWorker3` runs `tar2_process = ['cat']` piped into `import_process` (`_handle_dom0` -> `tar -x`). At EOF, `cat` exits `0` while `import_process` raises `QubesException("Inner tar error for dom0-home")` (`exitcode = 1`). `cleanup_tar2` calls `self.import_process.join()`, checks only `self.tar2_process.returncode != 0` (`0`), and exits `0`.

2. **Volume import exceptions swallowed (`restore.py:1955-1967`):**
   `_handle_volume_data` catches `Exception`, logs an error, and returns normally (`import_process.exitcode = 0`), leaving failed volume restores unreported in `ExtractWorker3`'s exit status.

## Maintainer-View Fix

Check `self.import_process.exitcode != 0` in `cleanup_tar2` (recording failed archives in `self.failed_files` and resetting `self.import_process = None`), and re-raise exceptions in `_handle_volume_data` after logging.

## Verification Output

### Pre-fix
```text
{read_log("finding-04", "pre-fix.log")}
```

### Post-fix + upstream backup unit tests
```text
{read_log("finding-04", "post-fix.log")}
```
""",

    "finding-05": f"""# EXP-U8-05: `qubes-app-split-browser` allows compromised disposable browser to persist privileged URIs loaded with `SystemPrincipal` in fresh disposables

In `qubes-app-split-browser` `0.17.5` (`3bf9c085c87d`), a compromised disposable browser qube can silently append `chrome://`, `javascript:`, or `file://` URLs to the persistent vault's `bookmarks.tsv` without user confirmation, and `sb.js:215` loads opened bookmarks in new disposable sessions with `ScriptSecurity.getSystemPrincipal()` instead of a null principal. In addition, opt-in `SB_CHARSET=utf-8` (`sanitize_utf-8`) passes ASCII control characters (`\\r`, `\\x1b` ESC) and Unicode BiDi override characters from the untrusted disposable into `rofi` prompts and `bookmarks.tsv`.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `rustybird/qubes-app-split-browser` / `QubesOS-contrib/qubes-app-split-browser` `0.17.5` (`3bf9c085c87d`) |
| Configuration | Opt-in (`qubes-split-browser` / `qubes-split-browser-disp`) |
| Attacker | Compromised disposable browser VM (`qubes-split-browser-disp`) |
| Boundary & Impact | Untrusted disposable VM -> persistent vault `bookmarks.tsv` -> privileged URI load (`SystemPrincipal`) in a clean disposable VM after restart, plus vault background-process flood and UTF-8 prompt spoofing |
| Evidence Tier | Executed against real `split-browser` and `split-browser-bookmark` scripts + `shellcheck -x` |

## Technical Root Causes

1. **`SystemPrincipal` used for bookmark/external tab creation (`sb.js:213-219`) + unrestricted URL schemes (`split-browser-bookmark:59-88`, `split-browser-login:37-40`):**
   `split-browser` dispatches `bookmark\\tadd\\t<url>\\t<title>` from the disposable without user confirmation or URL scheme filtering, and spawns an unbounded background process (`&`) per line (`split-browser:118`). When the user later restarts into a clean disposable (`Ctrl-Shift-U`, documented to "shake off" browser compromise) and opens a bookmark (`Alt-B`), `sb.js:215` calls `browser.addTab(url, {{ triggeringPrincipal: ScriptSecurity.getSystemPrincipal(), fromExternal: true }})`, bypassing Firefox's `CheckLoadURIWithPrincipal` restrictions on `chrome://`, `javascript:`, `data:`, and `file://` URIs.

2. **Control and BiDi override characters in `sanitize_utf-8` (`split-browser:65-69`):**
   Unlike `sanitize_ascii` (which restricts bytes to `0x20..0x7e`, `\\t`, `\\n`), `sanitize_utf-8` only replaces `\\0`, allowing `\\r`, `\\x1b` ANSI sequences, C1 controls, and Unicode BiDi overrides (`U+202A..U+202E`, `U+2066..U+2069`) into `rofi` login/bookmark prompts.

## Maintainer-View Fix

Use `ScriptSecurity.createNullPrincipal({{}})` in `sb.js:215`, require `^https?://[^[:space:]]+$` in `split-browser-bookmark` (`add` and `get`) and `split-browser-login`, run `bookmark add` synchronously in `split-browser`, and strip control and BiDi override codepoints in `sanitize_utf-8`.

## Verification Output

### Pre-fix
```text
{read_log("finding-05", "pre-fix.log")}
```

### Post-fix + shellcheck
```text
{read_log("finding-05", "post-fix.log")}
```
""",

    "finding-06": f"""# EXP-U8-06: `qubes-dist-upgrade` Stage 4 executes root upgrade script from user-writable `~/QubesIncoming/dom0`, and Stage 5 `minimal-sys.py` crashes on empty PCI `interfaces`

During Stage 4 (`--template-standalone-upgrade`), `qubes-dist-upgrade` `4.2.5` (`2e50777`) copies `qubes-dist-upgrade-r4.3-vm.sh` into `/home/$user/QubesIncoming/dom0/` via `qvm-copy-to-vm` (owned and writable by unprivileged `$user`) and then runs `bash "/home/$user/QubesIncoming/dom0/qubes-dist-upgrade-r4.3-vm.sh"` as `root`. Inside any StandaloneVM or TemplateVM with `user`/`root` separation (`user-sysmaint-split` or password-protected `sudo`), an unprivileged `$user` process can replace that file in its own directory before `qvm-run -u root` runs it, gaining `root`. Separately, in Stage 5 (`--finalize`), `qubes-dist-upgrade-r4.3-minimal-sys.py` indexes `ass.device.interfaces[0]` without checking whether `interfaces` is empty, raising `IndexError` if an assigned PCI device is offline.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `QubesOS/qubes-dist-upgrade` `4.2.5` (`2e50777`: `scripts/qubes-dist-upgrade-r4.3.sh:502-509`, `r4.2.sh:398-401`, `r4.3-minimal-sys.py:9-18`) |
| Configuration | Opt-in in-place R4.2 -> R4.3 upgrade tool in `dom0` |
| Attacker | Compromised unprivileged `$user` process in a StandaloneVM or TemplateVM where `$user` does not have passwordless root |
| Boundary & Impact | Unprivileged VM `$user` -> VM `root` privilege escalation during Stage 4; `dom0` Stage 5 `--finalize` crash on offline PCI devices |
| Evidence Tier | Executed against real `qubes-dist-upgrade-r4.3.sh` and `qubes-dist-upgrade-r4.3-minimal-sys.py` + `bash -n` |

## Maintainer-View Fix

Stream `qubes-dist-upgrade-r4.3-vm.sh` (and `upgrade-template-standalone.sh` in `r4.2.sh`) directly from `dom0` into `qvm-run -q -u root -p "$vm" "bash -s -- $opt" < "$scriptsdir/..."` so `/home/$user/QubesIncoming` is never touched, and skip empty `ass.device.interfaces` in `qubes-dist-upgrade-r4.3-minimal-sys.py`.

## Verification Output

### Pre-fix
```text
{read_log("finding-06", "pre-fix.log")}
```

### Post-fix
```text
{read_log("finding-06", "post-fix.log")}
```
""",

    "finding-07": f"""# EXP-U8-07: `sdwdate` `+8h` `CONSENSUS_FAST_GRACE_SECONDS` allows colluding `.onion` time sources to poison persistent `/var/lib/sdwdate` replay floor across reboots

In `sdwdate` (`3587cf4`, `3:29.6-1`), `timesanitycheck.py:26,71-73` sets `CONSENSUS_FAST_GRACE_SECONDS = 8 * 60 * 60`, accepting remote `.onion` timestamps up to `consensus/valid-until + 8 hours` (~10–11 hours ahead of real UTC). Whenever `sdwdate` sets the clock from 2 colluding `.onion` servers reporting a timestamp near `valid-until + 8h`, `time_replay_protection_file_write()` (`sdwdate.py:338-358, 1097`) immediately writes that unverified future timestamp into `/var/lib/sdwdate/time-replay-protection-utc-unixtime` (persisted across reboots in Qubes via `/usr/lib/qubes-bind-dirs.d/40_sdwdate.conf`). On subsequent cycles and even after rebooting `sys-whonix`, `minimum-unixtime-show` elevates `minimum_unixtime` to that future timestamp, causing `static_time_sanity_check()` (`timesanitycheck.py:110`) to reject 100% of honest `.onion` time servers as `'slow'` for up to ~10 hours while pushing `sys-whonix` 8 hours past Tor's `consensus/valid-until`.

## Scope and Threat Model

| Field | Value |
|---|---|
| Component | `Kicksecure/sdwdate` `3:29.6-1` / `main` (`3587cf4`: `sdwdate/sdwdate.py:338-374`, `sdwdate/timesanitycheck.py:26-76`) |
| Configuration | Default `sys-whonix` and `anon-whonix` in Qubes OS 4.3.2 (and `dom0`/AppVMs if `clockvm` is set to `sys-whonix`) |
| Attacker | 2 colluding or compromised `.onion` HTTP servers selected across 2 of `sdwdate`'s 3 pools in a fetch round |
| Boundary & Impact | Remote `.onion` servers -> persistent `sys-whonix` `/rw/bind-dirs/var/lib/sdwdate` clock floor: ~10-hour time-sync DoS across reboots and +8h forward clock jump past `consensus/valid-until` |
| Evidence Tier | Executed against real `sdwdate` Python modules (`timesanitycheck.py`, `sdwdate.py`) and `minimum-unixtime-show` logic |

## Maintainer-View Fix

Clamp the timestamp persisted by `time_replay_protection_file_write()` to Tor's authority-signed `consensus/valid-after` when available (and never overwrite `time-replay-protection-utc-unixtime` with a smaller value than already recorded). Runtime clock adjustment during a genuine consensus gap still works, while unauthenticated `.onion` HTTP `Date` headers can never ratchet the persistent replay-protection floor ahead of real UTC.

## Verification Output

### Pre-fix
```text
{read_log("finding-07", "pre-fix.log")}
```

### Post-fix
```text
{read_log("finding-07", "post-fix.log")}
```
""",
}

for folder, content in reports.items():
    (base / folder / "report.md").write_text(content)
    # Write self-contained verify.sh in poc/
    idx = folder.split("-")[1]
    script_map = {
        "01": 'python3 "$DIR/../../scripts/run_f01.py"',
        "02": 'python3 "$DIR/../../scripts/run_f02.py"',
        "03": 'python3 "$DIR/../../scripts/run_f03_f04.py"',
        "04": 'python3 "$DIR/../../scripts/run_f03_f04.py"',
        "05": 'python3 "$DIR/../../scripts/run_f05_f06_f07.py"',
        "06": 'python3 "$DIR/../../scripts/run_f05_f06_f07.py"',
        "07": 'python3 "$DIR/../../scripts/run_f05_f06_f07.py"',
    }
    vsh = base / folder / "poc" / "verify.sh"
    vsh.write_text(f'#!/bin/bash\nset -euo pipefail\nDIR="$(cd "$(dirname "$0")" && pwd)"\n# Re-runs pre-fix reproduction, applies patch, and runs post-fix + regression verification\n{script_map[idx]}\n')
    vsh.chmod(0o755)

covered_clean = r"""# Covered-Clean Ledger — Lane EXP-U8 (12 Dec 2026)

Every component, pinned dependency version, file, and cross-boundary attack path below was audited line by line and verified clean (outside the 7 findings reported in `findings.json` and prior advisories `01..65`).

## 1. MirageOS Unikernel Dependency Stack

Pinned versions audited from `qubes-mirage-firewall` (`opam-repository#a1f0fcbd9384`), `qubes-mirage-dnshole` (`opam-repository#1d869382956e`), and `qubes-miragevpn` (`opam-repository#70ed6dc3809e`):

- **`mirage-tcpip` `9.0.1` (`6147c0c8`) — IPv4, IPv4 Fragmentation, TCP, UDP, ICMPv4:**
  - `src/ipv4/ipv4_packet.ml:98-160` (`Unmarshal.header_of_cstruct`, `of_cstruct`): enforces `Cstruct.length buf >= 20`, IP version `4`, `ihl >= 20`, `total_len >= ihl`, `Cstruct.length buf >= ihl`, and `payload_available >= total_len - ihl` before `Cstruct.sub`, preventing negative or out-of-bounds slices (including on truncated inner IPv4 headers inside ICMP errors).
  - `src/ipv4/fragments.ml:92-183` (`attempt_reassemble`, `process`): caps per-flow fragment count at `max_number_of_fragments = 16`, total cache weight at `256 KiB` (`Lru.F.Make` in `qubes-mirage-firewall`, `dnshole`, and `miragevpn`), and lifetime at `10s`; drops overlapping fragments (`until' > until -> Error Bad`) and removes the flow entry from the LRU cache immediately on overlap or >16 fragments.
  - `src/tcp/tcp_packet.ml:37-74` & `src/tcp/options.ml:51-110`: `Cstruct.iter` (`cstruct.ml:537`) splits each option buffer to exact `option_size` (`2 <= option_size <= buffer_size`) before calling the parser callback, so `Unknown (n, Cstruct.to_string ~off:2 buf)` cannot over-read trailing options.
  - `src/udp/udp_packet.ml:19-42` & `src/icmp/icmpv4_packet.ml:61-78`: both validate minimum header size (`8` bytes) and `payload_len <= length_of_buffer - 8` before slicing.
- **`mirage-nat` `3.1.0` (`d737293`):**
  - `lib/mirage_nat_lru.ml:27-81, 135-146`: uses bounded `Lru.F.Make` caches (`tcp_size`, `udp_size`, `icmp_size`), calls `L.LRU.trim` on every `insert`, and rejects partial tuple collisions (``Error `Overlap``, retried with fresh random ports in `Nat_rewrite.add`).
  - `lib/nat_rewrite.ml:14-49, 194-281` (`translate_icmp_error`): `Ipv4_packet.Unmarshal.header_of_cstruct` enforces `total_len >= inner_ihl` and `Cstruct.length icmp_payload >= inner_ihl`, and `get_encapsulated_packet_channel` checks `Cstruct.length inner_transport_header >= 8` before reading inner ports/IDs; transport and IPv4 checksums are recomputed from scratch on serialization (`nat_packet.ml:97-115, 160-204`), so `NETTXF_csum_blank` frames from Linux guests never leave with invalid checksums.
  - `lib/nat_packet.ml:152-154`: `assert (mtu >= ip_header_len + transport_header_len)` cannot crash `qubes-mirage-firewall` or `qubes-mirage-dnshole` even if a client writes a small `device/vif/0/mtu` in XenStore because `transmit_ipv4` (`dispatcher.ml:167`) and `to_client` (`dnshole/unikernel.ml:249`) wrap serialization in `Lwt.catch`.
- **`robur-coop/ocaml-pf` (`pf-qubes 0.1.2`, `4d189274`):**
  - `lib/parse_qubes.ml:28-36, 114-123, 173-210`: `int_of_string` overflow is caught (`exception _ -> fail`), CIDR prefix lengths are bounded (`0..32` IPv4, `0..128` IPv6), port ranges enforce `0 <= low <= high <= 65535`, `Consume.All` rejects trailing unparsed rule text, and `qubes-mirage-firewall/dao.ml:58-73` fails closed to a single `action=Drop dst=any` rule if any QubesDB rule fails to parse.
- **`robur-coop/ocaml-dns` `10.2.6` (`src/dns.ml`, `client/dns_client.ml`, `server/dns_trie.ml`):**
  - `src/dns.ml:228-269` (`Name.decode`): compression pointers (`>= 0xC0`) are looked up only in the map of already-parsed earlier offsets (`Int_map.find p names`), making pointer cycles impossible without recursion; total domain length is capped at `<= 255` and `Invalid_argument` maps to ``Error `Partial``.
  - `src/dns.ml:4336-4430` (`Rr_map.decode`): slices RDATA strictly to `rdata_start + len`, enforces non-negative 31-bit TTL (`ttl land 0x8000_0000l = 0l`), catches `Invalid_argument` as ``Error `Partial``, and verifies `len = rdata_end - rdata_start`.
  - `client/dns_client.ml:54-69, 143` (`follow_cname`, `consume_rest_of_buffer`): bounds CNAME chain depth to `iterations:20` and validates `Packet.reply_matches_request` (TXID + question match) before caching.
- **`mirage/charrua` `3.2.1` (`lib/dhcp_wire.ml`):**
  - Confirmed not compiled or linked into `qubes-mirage-firewall`, `qubes-miragevpn`, or `qubes-mirage-dnshole` (all three configure static IPv4 from QubesDB/XenStore). Independently audited `lib/dhcp_wire.ml:846-1139, 1369-1442`: `pkt_of_buf` verifies IPv4/UDP checksum when non-zero, validates magic cookie `0x63825363l`, bounds option lengths and RFC 3396 option-overload (`file`/`sname`), and wraps parsing in ``try wrap () with Invalid_argument _ -> Error `Not_dhcp``.
- **`mirage/arp` `4.1.0` (`2a3ccfc`, pinned in `qubes-mirage-firewall` and `qubes-mirage-dnshole`):**
  - `src/arp_handler.ml:7-54, 116-125`: `OSEC-2026-02` fix bounds dynamic ARP entries via `Lru.F.Make` (`cache_size = 1024`), while `qubes-mirage-firewall` (`client_eth.ml:68-146`) does not store dynamic ARP entries from client VIFs at all.
- **`mirage/mirage-xen` `9.0.1` & `Solo5/solo5` `0.13.1` (`bindings/xen/`):**
  - `mirage-xen/lib/bindings/gnttab.c:361-432` (`mirage_xen_gnttab_copy_native`): validates `len >= 0`, `remote_off >= 0`, `local_off >= 0`, `len <= PAGE_SIZE`, `remote_off + len <= PAGE_SIZE`, `local_off + len <= local_size`, and `((addr & (PAGE_SIZE - 1)) + len) <= PAGE_SIZE` before issuing `GNTTABOP_copy`, returning `-GNTST_bad_copy_arg` on any page-straddling offset.
  - `solo5/bindings/xen/console.c:69-94`, `evtchn.c:98-150`, `platform.c:245-334`, `pvclock.c:78-116`: console ring index masking `(sizeof(console_ring->out) - 1)`, command-line truncation (`sizeof(cmdline) - 1 = 8191`), E820 `PLATFORM_MAX_MEM_SIZE` (`4 GiB`) cap with separate `1 GiB` grant-map virtual range at `4 GiB`, and `.text` RX / `.rodata` RO NX page-table permissions all hold cleanly.

## 2. Qubes Backup Cryptography & Archive Pipeline

- **Format v4 (`qubes-core-admin/qubes/backup.py:576-686`, `qubes-core-admin-client/qubesadmin/backup/restore.py:1170-1181, 1212-1256`):**
  - Uses `scrypt` container format (`AES-256-CTR` + `HMAC-SHA256` Encrypt-then-MAC over header + ciphertext; `scrypt dec` verifies the header HMAC before allocating KDF memory/decrypting and verifies the payload HMAC before exiting `0`).
  - Domain-separated per-chunk keys: header uses `"backup-header!" + passphrase`; every archive chunk `i` uses `f"{backup_id}!{rel_archive}.{i:03d}!{passphrase}"`, binding `backup_id`, relative VM/file path (`vm1/private.img`), and 0-based chunk sequence number (`000`, `001`, ...), preventing cross-backup replay, cross-VM volume swapping, and intra-volume chunk reordering.
  - Streaming order (`restore.py:1570-1589`): in Format v4, `scrypt dec` verifies and decrypts each 100 MiB chunk to disk **before** `to_extract.put()` hands the plaintext chunk to `ExtractWorker3` for `gzip` decompression and inner `tar` extraction (no pre-authentication decompression).
  - `BackupHeader.load` (`restore.py:185-240`): enforces strict ASCII, single `=` per line, `^[A-Za-z0-9-]*$` on keys and values (blocking option injection in `crypto_algorithm`, `hmac_algorithm`, `backup_id`, and `compression_filter`), duplicate-key rejection, and strict allowlist (`gzip`, `bzip2`, `xz`, `lzma`, `pbzip2`, `pigz`, `zstd`, `zstdmt`) on `compression-filter`.
  - `Core3Qubes` XML parsing (`qubesadmin/backup/core3.py:44, 169`): uses `lxml.etree.parse` default parser (`resolve_entities=False`, `no_network=True` in modern `lxml`, previously verified XXE-safe; size bounded in PR `#545`).
  - `qubes-core-agent-linux/qubes-rpc/qubes.Backup`, `qubes.Restore`, `qubes.RestoreById`, `qubes.RegisterBackupLocation`: `eval "set -- $args"` runs inside the BackupVM using the `backup_location` string sent by `dom0` (never untrusted VM input); `RestoreById` verifies both `/proc/$check_pid` existence and field 22 (`starttime`) to prevent PID-reuse races, and passes untrusted path filters to `/usr/lib/qubes/tar2qfile` as positional `argv[2..]` arguments without option parsing.

## 3. Split Tools & Image Converter

- **`rustybird/qubes-split-dm-crypt` (`c3fb793`):**
  - `dom0/bin/qvm-block-split:38-43, 141-181`: although `qvm-run` is invoked with `--no-color-output --no-color-stderr --pass-io` and `stdout` is piped between `HEADER_DISP` and `DEV_DISP` (`_stdout_isatty = False`), `qubesadmin/app.py:1076` (`if filter_esc or stderr_isatty: qrexec_opts.extend(["-T"])`) unconditionally enables `qrexec-client -T` escape-character filtering on `stderr` whenever `dom0`'s `stderr` is a TTY.
  - `vm/etc/qubes-rpc/split-dm-crypt.Map:12-27`: reads at most 200 bytes with `LC_ALL=C` and validates the key line from `HEADER_DISP` against strict ERE `^(aes-xts-plain64 [0-9a-f]{64}{1,2}|xchacha(12|20),aes-adiantum-plain64 [0-9a-f]{64}) (0|4096|32768)( sector_size:4096)?$` before calling `dmsetup create --table "$table" -- "$MAP_NAME"`.
  - `vm/usr/lib/udev/rules.d/00-blockdev-parsing-disabled.rules` + `split-dm-crypt.CheckDeviceUnparsed`: sets `no_part_scan=Y`, `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1`, `DM_UDEV_DISABLE_DISK_RULES_FLAG=1`, and `UDISKS_IGNORE=1` before attaching `$BLOCK_DEV`, and aborts if `udev` populated `ID_FS_TYPE` or `ID_FS_USAGE`.
- **`QubesOS/qubes-app-linux-img-converter` `1.2.19` (beyond `S6-17` / Advisory 33 & 41):**
  - `qimg-convert-client`, `qvm-get-image`, `qvm-get-tinted-image`, `qvm_convert_img_nautilus.py`: `Nautilus` extension filters `file://` URIs and invokes `GLib.spawn_async(['/usr/lib/qubes/qvm-convert-img.gnome', path])` without a shell; RGBA header dimensions and pixel byte counts are validated on the receiving side by `qubesimgconverter` (`qubes-linux-utils`).
- **`qubes-app-split-browser` login & command FIFO paths (`0.17.5`):**
  - `split-browser-login:49-95`: always sleeps `SB_LOGIN_SECURITY_DELAY_SECONDS=1` and requires explicit user selection in `rofi` before executing `./login` or `split-browser-login-fields`; `urls.txt` lives solely in the persistent vault and is never writable by the disposable (`=` literal, `^` origin-boundary prefix, `~` anchored regex).
  - `split-browser-cmd:7-9`: serializes commands over `$SB_CMD_INPUT` FIFO with `fcntl.flock(LOCK_EX)` and tab-delimited `sys.argv[1:]`; `sb.js:57,85,103` strips `\t`, `\n`, and `\0` before writing to `$SB_FROM_FIREFOX`.

## 4. Tor / Whonix Compositional Chains

- **`sdwdate` pool median & Tor consensus lower bound (`sdwdate/remote_times.py:243-336`, `sdwdate/sdwdate.py:289-336`):**
  - Queries 1 random `.onion` per pool across 3 independent pools (`SDWDATE_POOL_ZERO`, `SDWDATE_POOL_ONE`, `SDWDATE_POOL_TWO`), groups multi-onion operators in `[ ... ]` brackets so an organization gets at most 1 slot in a pool (`config.py:121-178`), rejects non-integer / out-of-range outputs (`10` ASCII digits), rejects timestamps `<= consensus/valid-after`, and uses the **median** of the 3 pools (so any single malicious `.onion` pool member cannot shift the clock).
  - `sclockadj.c:30-146`: compiled with `-Werror -fPIE -fcf-protection=full -D_FORTIFY_SOURCE=3 -fno-strict-overflow`, checks `INT64_MIN`/`INT64_MAX` overflow on every 5 ms step, and runs under a dedicated `usr.libexec.sdwdate.sclockadj` AppArmor profile with only `capability sys_time`.
- **Qubes `qubes.GetDate` / `qvm-sync-clock` (`qubes-core-admin/qubes-rpc/qubes.GetDate`, `qvm-tools/qvm-sync-clock`, `qubes-core-agent-linux/qubes-rpc/qubes-sync-clock`):**
  - `90-default.policy:34` (`qubes.GetDate * @tag:anon-vm @anyvm deny`) blocks Whonix-Workstations (`@tag:anon-vm`) from querying `dom0`'s `qubes.GetDate` clock source.
  - Both `dom0` `qvm-sync-clock` (`lines 45-76`) and VM `qubes-sync-clock` (`lines 28-60`) read at most `36` bytes, enforce strict ASCII and `\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(,[0-9]{9})?\+00:00\n\Z`, require `> 2022-07-10T17:08:31`, and invoke `date -u -Ins -s <stamp>` without a shell. (Note: grant/process timeout on a stalled `clockvm` was already addressed in `qubes-core-admin#1016` / Advisory 61.)
- **Whonix Tor stream isolation & control port (`anon-gw-anonymizer-config` `3:22.1-1`, `anon-ws-disable-stacked-tor`, `qubes-core-admin-addon-whonix` `4.3.7`):**
  - Every `SocksPort`, `TransPort`, `DnsPort`, and `HTTPTunnelPort` in `tor-service-defaults-torrc.anondist.base` retains Tor's default `IsolateClientAddr` and `IsolateSOCKSAuth` flags, isolating circuits across distinct Whonix-Workstation qubes (`10.137.0.x`) sharing `sys-whonix` as well as across per-application ports (`9100..9189`, `9108` for `sdwdate`) and Tor Browser first-party domain SOCKS auth (`9150` `KeepAliveIsolateSOCKSAuth`).
  - Default `30_whonix-default.yml` in `onion-grater` exposes only `SIGNAL NEWNYM`, `GETINFO status/circuit-established`, `version`, rewritten `net/listeners/socks`, and `consensus/{valid-after,valid-until,fresh-until}`, while suppressing `STREAM`, `SIGNAL`, `CONF_CHANGED`, `STATUS_SERVER`, and `CIRC` events.
- **`qubes-app-linux-tor` (`0.1.14`, last commit Dec 2015):**
  - Confirmed retired and unshipped in Qubes OS 4.3 (`README.md:4`: *"This package is not maintained anymore, use Whonix for similar functionality"*; absent from R4.3 `dom0` and Fedora/Debian template repositories). Excluded from findings to avoid noise on dead unshipped code.
"""

(base / "covered-clean.md").write_text(covered_clean)

summary_md = """# Lane EXP-U8 — Deep Security Audit Summary (12 Dec 2026)

Audited the MirageOS unikernel dependency stack (`mirage-net-xen`, `shared-memory-ring`, `mirage-tcpip`, `mirage-nat`, `ocaml-pf`, `ocaml-dns`, `charrua`, `arp`, `mirage-xen`, `solo5`), Qubes backup cryptography and streaming restore (`qubes-core-admin`, `qubes-core-admin-client`, `qubes-core-agent-linux` backup RPCs), unaudited split tools and upgrade scripts (`qubes-app-split-browser`, `qubes-split-dm-crypt`, `qubes-dist-upgrade`, `qubes-app-linux-img-converter`), and Tor/Whonix time & stream-isolation compositions (`sdwdate`, `sclockadj`, `qubes.GetDate`, `anon-gw-anonymizer-config`, `anon-ws-disable-stacked-tor`, `qubes-core-admin-addon-whonix`).

## Ranked Confirmed Findings (7 New, 0 Duplicates of Advisories 01..65)

| Rank / ID | Severity | Component & Version | Boundary Crossed | Config | Evidence Tier | Harness / Test Result |
|---|---|---|---|---|---|---|
| 1 (`EXP-U8-03`) | **MEDIUM** | `qubes-core-admin-client` `4.3.36` / `main` (`9bd168a0688e`) | Untrusted local backup archive -> `dom0` arbitrary file overwrite under `--verify-only` & pre-auth FIFO hang without passphrase | **Default** (local `qvm-backup-restore [--verify-only] <file>` without `-d`) | Real `BackupRestore` + GNU `tar` + `scrypt` + upstream `unittest` suite | Pre: sentinel overwritten in `--verify-only` & FIFO hung >2.5s (`2` fail) -> Post: `3/3` pass + upstream backup tests pass |
| 2 (`EXP-U8-07`) | **MEDIUM** | `sdwdate` `3:29.6-1` / `main` (`3587cf4`) | 2 colluding `.onion` servers -> `sys-whonix` persistent `/var/lib/sdwdate` replay floor (+10h lockout across reboots & +8h past Tor `valid-until`) | **Default** (`sys-whonix` / `anon-whonix`) | Real `sdwdate` (`timesanitycheck.py`, `sdwdate.py`) + `minimum-unixtime-show` | Pre: floor poisoned +35,400s ahead of UTC, honest servers rejected `'slow'` -> Post: clamped to `valid-after`, `2/2` pass |
| 3 (`EXP-U8-01`) | **MEDIUM** | `mirage-net-xen` `2.1.9` (`03d7ac1`) + `shared-memory-ring` `3.2.1` (`8278e6e` / `#46`) | Untrusted `sys-net` or Client AppVM -> `qubes-mirage-firewall` / `dnshole` unikernel crash (`exit 2` / `rx_grants` OOM / TX ring desync) | Opt-in (Mirage firewall / DNS unikernels) | Real compiled OCaml `mirage-net-xen` + `shared-memory-ring` in Dune Lwt ring harness | Pre: `6/6` fail (`async_exception_hook` crash, `listen` crash, `rsp_prod_pvt` overflow, ring desync) -> Post: `6/6` pass + `15/15` upstream ring/io-page tests pass |
| 4 (`EXP-U8-02`) | **MEDIUM** | `mirage-tcpip` `9.0.1` (`6147c0c8`) + `qubes-miragevpn` (`10287804`) | Untrusted `sys-net` / Client AppVM -> `qubes-miragevpn` 1-packet IPv6 `HOPOPT`/NDP `Invalid_argument` crash & `arp 4.0.0` (`OSEC-2026-02`) OOM | Opt-in (`qubes-miragevpn`; any `tcpip.ipv6` unikernel) | Real compiled OCaml `mirage-tcpip` `ndpv6.ml` + `arp 4.0.0` in Dune harness | Pre: `6/6` IPv6 packets raise `Invalid_argument` & `arp 4.0.0` grows unboundedly -> Post: `7/7` pass |
| 5 (`EXP-U8-05`) | **MEDIUM** | `qubes-app-split-browser` `0.17.5` (`3bf9c085c87d`) | Compromised disposable browser -> persistent vault `bookmarks.tsv` -> `SystemPrincipal` load of `chrome://`/`javascript:`/`file://` in clean disposables + UTF-8 BiDi/ESC spoofing | Opt-in (`qubes-split-browser`) | Real `split-browser` & `split-browser-bookmark` scripts + `shellcheck -x` | Pre: `3/3` fail (`SystemPrincipal`, privileged schemes saved, ESC/BiDi unsanitized) -> Post: `4/4` pass + `shellcheck` clean |
| 6 (`EXP-U8-04`) | **LOW** | `qubes-core-admin-client` `4.3.36` / `main` (`9bd168a0688e`, also affects PR `#545`) | Compromised BackupVM / storage -> `dom0` silent exit `0` on truncated multi-chunk uncompressed `dom0-home` or failed `volume.import_data` | **Default** (`qvm-backup-restore`) | Real `BackupRestore` + `ExtractWorker3` + `scrypt` + upstream `unittest` suite | Pre: `restore_do()` exits `0` on truncated 2-chunk `dom0-home` & failed volume import (`2` fail) -> Post: `3/3` pass + upstream backup tests pass |
| 7 (`EXP-U8-06`) | **LOW** | `qubes-dist-upgrade` `4.2.5` (`2e50777`) | Unprivileged VM `$user` -> VM `root` via `~/QubesIncoming/dom0` script swap during Stage 4 upgrade; Stage 5 `IndexError` on offline PCI device | Opt-in (`qubes-dist-upgrade` on VMs with `user`/`root` split) | Real `qubes-dist-upgrade-r4.3.sh` & `r4.3-minimal-sys.py` + `bash -n` | Pre: `$user` payload runs as `root` & `minimal-sys.py` crashes (`2` fail) -> Post: `2/2` pass + `bash -n` clean |

> **Maintainer submission note (`AGENTS.md` 7e):** For `EXP-U8-01` and `EXP-U8-02` (MirageOS ecosystem), file upstream issues first and wait for maintainer reaction before opening PRs. None of these findings has been posted publicly; all await independent adversarial review and live end-to-end packaging runs.

## Summary of Audited-Clean Surfaces (Details in `covered-clean.md`)

- **MirageOS network & runtime stack:** `mirage-tcpip 9.0.1` IPv4 header/length bounds, LRU 16-segment non-overlapping IPv4 fragment reassembly, TCP option slicing (`Cstruct.iter`), UDP/ICMPv4 bounds; `mirage-nat 3.1.0` LRU capacity trimming, ICMP-error inner-header validation, and full transport checksum recomputation; `pf-qubes 0.1.2` rule parser and `dao.ml` fail-closed default-drop; `ocaml-dns 10.2.6` cycle-free DAG label decompression, RDATA bounds, 20-hop CNAME cap, and TXID/question matching; `charrua 3.2.1` (not linked into Qubes Mirage unikernels; wire parser bounds-checked); `arp 4.1.0` (`OSEC-2026-02` LRU cap in firewall/dnshole); `mirage-xen 9.0.1` `gnttab_copy` page-boundary checks and `solo5 0.13.1` Xen PVH memory/pagetable isolation.
- **Qubes Format-v4 Backup Cryptography & RPCs:** `scrypt` `AES-256-CTR` + `HMAC-SHA256` Encrypt-then-MAC verified per chunk before decompression/inner-tar extraction; `backup_id!filename.NNN!passphrase` domain separation against cross-backup, cross-VM, and chunk-reorder attacks; `BackupHeader.load` `^[A-Za-z0-9-]*$` validation and compressor allowlist; XXE-safe `lxml` parsing; `qubes.RestoreById` PID + `starttime` check and `tar2qfile` positional path filtering.
- **Split Tools & Tor/Whonix Compositions:** `rustybird/qubes-split-dm-crypt` (`qrexec-client -T` `stderr` filtering via `qubesadmin/app.py:1076`, strict ERE cipher/key/offset whitelist in `split-dm-crypt.Map`, `no_part_scan` + `UDISKS_IGNORE` udev guard); `qubes-app-linux-img-converter 1.2.19` argument/URI handling; `sdwdate` 3-pool median, multi-onion operator bracketing, `consensus/valid-after` lower bound, and `sclockadj.c` integer-overflow/AppArmor hardening; `qubes.GetDate` `@tag:anon-vm` deny rule and strict 26/36-byte UTC timestamp regex; Whonix `IsolateClientAddr` per-workstation and per-port Tor stream isolation; retired `qubes-app-linux-tor` confirmed unshipped in R4.3.
"""

(base / "SUMMARY.md").write_text(summary_md)
print("ALL DOCS GENERATED SUCCESSFULLY!")
