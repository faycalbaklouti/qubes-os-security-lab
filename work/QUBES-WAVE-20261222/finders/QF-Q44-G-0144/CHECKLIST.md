# Bug-Class Sweep Checklist: Q44-G-0144

Target chunk: `qubes-core-agent-linux/misc/qvm-features-request:1-117` (tree `r44`, class `G`, 117 lines, 5 functions; byte-for-byte identical in `r43`).

## Trust-Boundary Placement Summary

`misc/qvm-features-request` is installed inside Linux guest qubes as `/usr/bin/qvm-features-request` (mode `0755`, non-setuid; `qubes-core-agent-linux/misc/Makefile:49`). It runs on the untrusted guest side of the `guest -> dom0` boundary, writing `/features-request/<feature>` keys into the guest's own QubesDB (`/var/run/qubes/qubesdb.sock`, mode `0666` by default in `qubes-core-qubesdb/daemon/db-daemon.c:44`) and invoking `qrexec-client-vm dom0 qubes.FeaturesRequest`. Its only automated callers are local root-owned `/etc/qubes/post-install.d/*.sh` scripts executed via `/etc/qubes-rpc/qubes.PostInstall` from local package-manager hooks (`dnf-qubes-hooks.py:103`, `yum-qubes-hooks.py:47`, `qubes-post-update.actions:4`, `debian/qubes-core-agent.postinst:208,223`, `archlinux/PKGBUILD.qubes-update-desktop-icons.hook:11`) or directly by `dom0`. Under default qrexec policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy`), `qubes.PostInstall` has no allow/ask rule, so no peer qube, NetVM, USBVM, or stubdom can invoke it or supply input to `qvm-features-request`.

## Bug-Class Sweep

### a. C memory & integer safety
- **Checked:** `misc/qvm-features-request:1-117` (pure Python 3) and the C extension call at `misc/qvm-features-request:90,98` (`qubesdb.QubesDB().write(path, value)` -> `qubes-core-qubesdb/python/qubesdb.c:126-145` `qdbpy_write` -> `qubes-core-qubesdb/client/qdb-client.c:667-700` `qdb_write`).
- **Findings:** No C code in this chunk and no reachable memory corruption. `qvm-features-request:94` checks `len(path) > 63` in Unicode code points rather than UTF-8 bytes, but `qdb-client.c:368` independently checks `strlen(path) >= QDB_MAX_PATH` (64 bytes) before `strcpy`, and `qubes-core-qubesdb/daemon/db-cmds.c:38-72` rejects non-ASCII characters. Clean.

### b. Shared memory & double-fetch
- **Checked:** `misc/qvm-features-request:38-45` (`is_chroot`), `misc/qvm-features-request:90-104` (`main` QubesDB write + `qubes.FeaturesRequest` trigger).
- **Findings:** No shared memory, Xen grant ring, or X11 SHM access. `is_chroot()` stats `"/"` (`:40`) and `"/proc/1/root"` (`:41`) sequentially and compares the full `os.stat_result` tuple (`:42`) rather than `(st_dev, st_ino)`, which is at most an intra-VM metadata race with no security impact. On the `guest -> dom0` boundary, dom0 reads its own QubesDB copy (`self.src.untrusted_qdb` in `qubes-core-admin/qubes/api/misc.py:56-75`) and treats all values as untrusted. Clean.

### c. Path, filename & filesystem safety
- **Checked:** `misc/qvm-features-request:40-41` (`"/"`, `"/proc/1/root"`), `misc/qvm-features-request:93-98` (`'/features-request/' + feature`), `misc/qvm-features-request:101` (`os.devnull`), and packaging (`qubes-core-agent-linux/misc/Makefile:49`).
- **Findings:** No temporary files, symlinks, or attacker-controlled filesystem paths. QubesDB (`qubes-core-qubesdb/daemon/db-core.c:96-140`) is a flat string-keyed store that does not normalize `..`, so `'/features-request/' + feature` cannot escape the `/features-request/` prefix, and empty `feature` (yielding trailing `'/'`) is rejected at `db-core.c:102`. Installed as `/usr/bin/qvm-features-request` (`0755`, non-setuid), so Python sets `sys.path[0]` to `/usr/bin` (root-owned), preventing cwd module hijacking of `import qubesdb` (`:30`). Clean.

### d. Protocol framing & escaping
- **Checked:** `misc/qvm-features-request:61-69` (`FeatureRequestAction.__call__`), `misc/qvm-features-request:92-98` (`main` QubesDB write).
- **Findings:** `request.split('=', 1)` (`:64`) splits on the first `=` and rejects missing `=` via `parser.error` (`:65-67`). QubesDB uses binary length-prefixed framing (`struct qdb_hdr` in `qubes-core-qubesdb/include/qubesdb.h:123-134`); CPython `"ss#"` (`qubesdb.c:128`) rejects NUL in `path`, and `db-cmds.c:80-89` rejects NUL in `value` and values `>= QDB_MAX_DATA` (3072). No XML, desktop-file, X11, regex, or glob generation occurs here. Clean.

### e. Command & option injection (Shell/C/Python)
- **Checked:** `misc/qvm-features-request:33-35` (`is_active`), `misc/qvm-features-request:72-80,84` (`argparse`), `misc/qvm-features-request:101-110` (`qrexec-client-vm` invocation), plus caller scripts `qubes-core-agent-linux/qubes-rpc/post-install.d/{10-qubes-core-agent-features.sh,10-qubes-core-agent-rpc.sh,10-qubes-core-agent-memory-hotplug.sh,90-qubes-core-agent.sh}`.
- **Findings:** Both `subprocess.call(["systemctl", "is-active", "--quiet", service])` (`:34`, called only with constant `"qubes-qrexec-agent"` at `:88`) and `subprocess.check_call(['qrexec-client-vm', 'dom0', 'qubes.FeaturesRequest'], stdin=devnull, stdout=devnull)` (`:102-104`) use static argv lists with `shell=False` and zero untrusted input. No `eval`, `exec`, `os.system`, or `QREXEC_*` environment variable usage. All `post-install.d` callers prefix arguments with fixed feature names (`supported-rpc.`, `os-distribution=`, etc.), preventing leading-dash option confusion in `argparse`. Clean.

### f. Policy, authorization & state machine
- **Checked:** `qubes-core-admin/qubes-rpc-policy/90-default.policy:25`, `qubes-core-admin/qubes/api/misc.py:36-80`, `misc/qvm-features-request:51-59` (`FeatureRequestAction.__init__`), `misc/qvm-features-request:83-114` (`main`).
- **Findings:** `qubes.FeaturesRequest` is allowed from `@anyvm` to `dom0` by design, and dom0 treats the entire `/features-request/` QubesDB subtree as untrusted (`qubes/api/misc.py:56-75`). `qubes.PostInstall` is not allowed from peer qubes in default policy. `FeatureRequestAction.__init__` uses a mutable default `default={}` (`:58`), which only affects hypothetical repeated in-process `parse_args()` calls (not CLI invocations). No authorization or cross-boundary state-machine defect in this chunk. Clean.

### g. Network & firewall
- **Checked:** `misc/qvm-features-request:1-117`.
- **Findings:** Not applicable; this script performs no networking, nftables/iptables management, routing, DNS, or proxy operations. Clean.

### h. Error paths & resource exhaustion
- **Checked:** `misc/qvm-features-request:33-45, 83-117`.
- **Findings:** No cross-boundary resource exhaustion or DoS is reachable by an untrusted qube. Observed only minor intra-VM reliability quirks (not security issues):
  1. `is_chroot()` (`:38-45`) catches `PermissionError` but not `FileNotFoundError` (e.g., if `/proc` is not mounted inside a chroot) and compares full `stat_result` tuples (`:42`) rather than `(st_dev, st_ino)`.
  2. `main()` (`:98`) does not catch `qubesdb.Error` around `qdb.write(path, value)`, so an invalid feature character, empty feature name, multi-byte UTF-8 name exceeding 63 bytes, or value exceeding `QDB_MAX_DATA` aborts later writes and `--commit` in that invocation.
  3. `main()` (`:101`) opens `os.devnull` without closing the FD before returning at `:113-114` (reclaimed immediately on CLI exit at `:117`).
  4. `main()` (`:85-89`) returns `None` (exit code `0`) when in a chroot or when `qubes-qrexec-agent` is inactive (intended behavior).
  None of these crosses a Qubes trust boundary. Clean.

### i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/qsb-066-2021.txt`, `/srv/lanes/qubeswave/ref/tracker/docs/audits/entry-points-2026-12-17.md`, `/srv/lanes/qubeswave/ref/tracker/docs/audits/exp-u36-2026-12-14.md`, `/srv/lanes/qubeswave/ref/tracker/docs/submissions.md`, and `r43` comparison tree (`/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/misc/qvm-features-request`).
- **Findings:**
  - `QSB-066` covered libvirt XML injection via ManagementVM Admin API and explicitly confirmed `qubes.FeaturesRequest` was not affected.
  - `AUDIT:entry-points-2026-12-17`, `AUDIT:exp-u36-2026-12-14`, `QubesOS/qubes-core-admin#1022`, and `QubesOS/qubes-core-admin#1023` all pertain to dom0-side `qubes.FeaturesRequest` handling in `qubes-core-admin` / `qubes-gui-daemon`, not the guest helper `misc/qvm-features-request`.
  - No historical QSBs or prior tracker advisories target `qubes-core-agent-linux/misc/qvm-features-request`, and `r43` and `r44` are identical (`0` lines added/removed). Clean.
