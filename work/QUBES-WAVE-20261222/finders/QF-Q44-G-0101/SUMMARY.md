# Summary — Chunk Q44-G-0101

- **Chunk**: `Q44-G-0101` (`r44`, class `G`, 277 lines across 8 files in `qubes-core-admin/qubes-rpc/`, all byte-for-byte identical in `r43`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 8 |
| `clean` | 3 |
| `lead` | 5 |
| `unreachable` | 0 |
| `not-built` | 0 |

(`qubes-core-admin/qubes-rpc/qubes.GetDate:main` carries 2 distinct leads, giving **6 leads** total in `FINDINGS.md` across the 5 `lead` functions.)

## Leads Grouped by Confidence (`FINDINGS.md`)

### High confidence (2)
1. **`LEAD Q44-G-0101-01`** (`qubes-core-admin/qubes-rpc/admin.vm.volume.Import:48`, **new**) — Missing `--` option terminator before positional arguments to `qubesd-query` (lines 48-52, 100-104), combined with `qrexec-daemon`'s `chdir("/var/run/qubes")` (`qrexec-daemon.c:362`), lets a caller permitted wildcard `admin.vm.volume.Import *` / `ImportWithSize *` (shipped default `85-admin-backup-restore.policy:22-23` and opt-in `admin-local-rwx`) inject `-c<name>` to probe running qubes/files in `/var/run/qubes/` via stderr error differences and connect directly to internal dom0 Unix sockets (`qmemman.sock`, `qrexec.<vm>`, `qubesdb.<vm>.sock`, `policy.sock`, `policy-agent.sock`, `icon-receiver.sock`).
2. **`LEAD Q44-G-0101-02`** (`qubes-core-admin/qubes-rpc/qubes.GetDate:49`, **already reported, still unfixed in `r44`/`r43`** — `ADV:61`, `QubesOS/qubes-issues#11373`, `QubesOS/qubes-core-admin#1016`) — Unbounded `clockvm.run_service().wait()` without timeout or concurrency cap lets a compromised `sys-net` (`clockvm`), including by invoking `qubes.GetDate` itself in a loop under `90-default.policy:35`, pile up hung dom0 `qrexec-client` processes (33 `xen_gntalloc` pages each) and exhaust dom0's 1,024-page grant pool.

### Medium confidence (4)
3. **`LEAD Q44-G-0101-03`** (`qubes-core-admin/qubes-rpc/qubes.GetDate:49`, **new**, not addressed by PR `#1016`) — `stdout=None` (and inherited stderr) passthrough in dom0 forwards an unbounded, unvalidated arbitrary binary stream from compromised `sys-net` (`clockvm`) directly into offline qubes (`vault`, `netvm = None`) under default `90-default.policy:35`.
4. **`LEAD Q44-G-0101-04`** (`qubes-core-admin/qubes-rpc/admin.vm.Console:22`, **new**) — PTY path reuse TOCTOU between `qubesd-query` returning `/dev/pts/N` (`qubes/api/admin.py:875-879`) and `sudo flock ... socat - OPEN:"$path"` lets an opt-in limited management/GUI VM race target kill against an unmanaged qube start to attach as root to the unmanaged qube's autologin `/dev/hvc0` root console.
5. **`LEAD Q44-G-0101-05`** (`qubes-core-admin/qubes-rpc/qubes.ConnectTCP:5`, **partially new**) — Bash arithmetic evaluation of untrusted `$PORT` in `[[ "$PORT" -ge 1 ]] && [[ "$PORT" -le 65535 ]]` leaks arbitrary dom0 session environment variable values in stderr syntax errors and numeric env vars via oracle (**new**), in addition to the known octal/plus/16-bit-wraparound port canonicalization mismatch against `socat` (`ADV:11` / `core-admin.md` L4, still unfixed in `r44`/`r43`). Requires custom wildcard `qubes.ConnectTCP *` policy targeting `dom0`.
6. **`LEAD Q44-G-0101-06`** (`qubes-core-admin/qubes-rpc/qubes.GetRandomizedTime:27`, **new**) — Stateless per-call independent `Uniform(-180, +180)` jitter around dom0's UTC wall clock lets a compromised `@tag:anon-vm` qube recover dom0's exact UTC time and second-boundary clock phase via ~100-360 repeated calls under default `90-default.policy:38`, bypassing the `qubes.GetDate` deny rule (`90-default.policy:34`).

### Low confidence (0)
- None.

## Clean Functions (3)
- `qubes-core-admin/qubes-rpc/qubes.FeaturesRequest:<script-main>` (lines 3-4)
- `qubes-core-admin/qubes-rpc/qubes.NotifyTools:<script-main>` (lines 3-4)
- `qubes-core-admin/qubes-rpc/qubes.NotifyUpdates:<script-main>` (lines 3-4)
