# Qubes R44 missed-defect triage (4 remaining rows, Gemini 4 Neon)

Cross-family source review of the 4 rows omitted by `QSC-MT-R44-1-SOL` (`row_idx` 2, 3, 25, 26 of `<lanes>/qubeswave/qsc-r44G-missed-defects.tsv`) classified 1 `sec-candidate` (`P2`), 1 `bug-note`, and 2 `code-note` items. None duplicate existing entries in `<lanes>/qubeswave/live-qubes-queue.tsv` or `<lanes>/tracker-push/docs/submissions.md`.

| Result | Rows |
| --- | ---: |
| `sec-candidate` | 1 |
| `bug-note` | 1 |
| `code-note` | 2 |
| `duplicate` | 0 |
| `refuted` | 0 |

## Security candidate (`P2`)

### Row 26 (`Q44-G-0092`): Predictable second-resolution `backup_id` allows cross-backup chunk/file splicing on collision

`Backup.__init__` sets `self.backup_id` to naive local wall-clock time at 1-second resolution plus `os.getpid()` (`qubes-core-admin/qubes/backup.py:369-371`). Backup format v4 relies on `backup_id` as the sole cryptographic domain separator binding independently encrypted files (`qubes.xml`, `vm<qid>/firewall.xml`, `vm<qid>/private.img`, etc.) to a single backup archive via `scrypt` passphrase `"{backup_id}!{filename}!" + passphrase` (`backup.py:428-433, 648-658, 675-754`). The `backup-header` file containing `backup-id=...` is stored in plaintext (`backup.py:578-586`), and `qubes.xml` carries no cryptographic digest of per-VM archives (only `backup-size`, `backup.py:854-856`).

In Qubes OS, `admin.backup.Execute` instantiates `Backup` inside the long-lived `qubesd` daemon (`qubes-core-admin/qubes/api/admin.py:2500-2547`), so `os.getpid()` stays constant across backups. Two backups can therefore receive the exact same `backup_id` in two ways:

1. Two different backup profiles run concurrently via `admin.backup.Execute` in the same local second (`api_admin_running_backups` at `api/admin.py:2530-2534` only blocks concurrent runs of the same profile name).
2. A repeated local wall-clock second occurs while `qubesd` retains its PID, either across an autumn DST fall-back (`datetime.datetime.now()` is naive local time with no UTC or DST offset) or after a backward clock step from `clockvm` (default `sys-net`; `qvm-tools/qvm-sync-clock:72` accepts any UTC timestamp after `2022-07-10T17:08:31`).

Threat-model grounds:
- Attacker and control: an untrusted backup storage VM (`target_vm`) or untrusted storage medium holding multiple backups, which sees the plaintext `backup-id` in `backup-header` and can replace individual `.enc` archive members before restore (optionally combined with a compromised `clockvm` stepping dom0's clock back for scheduled backups).
- Boundary crossed: untrusted backup storage to dom0 backup restore integrity.
- Precondition: two backups share the same passphrase, share at least one archive member path (such as `qubes.xml.000`, `vm<qid>/firewall.xml.000`, or `vm<qid>/private.img.00N`), and instantiate `Backup` in `qubesd` during the same local second (or repeated local second under DST fall-back / `clockvm` step-back). Note that `scrypt` generates a fresh random salt per chunk, so collision does not cause cipher keystream reuse; the impact is cross-backup file/VM/chunk mix-and-match passing `scrypt` HMAC verification on restore.
- Priority: `P2`, because exploiting the collision requires overlapping member paths, passphrase reuse, and a same-second or clock-repeat collision rather than being unconditionally triggerable by storage alone.
- Duplicate check: `Q44-G-0092-02` in `live-qubes-queue.tsv` covers `get_backup_summary` visibility filtering, and no backup item in `docs/submissions.md` covers `backup_id` collision.

## Functional bug (`bug-note`)

### Row 25 (`Q44-G-0090`): `Qubes.load` leaks its exclusive `qubes.xml` lock and file descriptor on error

`Qubes.load(lock=False)` acquires an exclusive `fcntl.lockf(..., LOCK_EX)` lock and stores the open handle in `self.__locked_fh` at `qubes-core-admin/qubes/app.py:1447` (`_acquire_lock` at `:1616-1654`), then parses `qubes.xml` and runs stages 1 through 5 (`:1448-1503`) with no `try/finally` before calling `self._release_lock()` at `:1505-1506`. Any XML parse error or stage initialization failure leaves `self.__locked_fh` open and holding `LOCK_EX` even when `lock=False`. A retained `Qubes(load=False)` instance keeps the lock until `close()` and raises `AssertionError("double lock")` (`:1617`) on a subsequent load attempt. Even a failed `Qubes(load=True, lock=False)` constructor call retains `self` until cyclic GC because `__init__` creates reference cycles (`self.domains`, `self.host`, `self.vmm.libvirt_reconnect_cb`) at `:1344-1370` before calling `self.load()`. When `qubesd` hits a startup error (`qubes/tools/qubesd.py:55-60`), the process exits and the OS releases the lock, and `qubes.xml` is dom0-only (`0660 root:qubes`), so there is no cross-boundary security impact.

## Code notes (`code-note`)

### Row 2 (`Q44-G-0008`): `load_clipboard_metadata` returns success on post-closing-brace parse or read errors

`load_clipboard_metadata()` (`qubes-gui-daemon/gui-daemon/xside.c:897-991`) initializes `open_braces = -1`, sets it to `1` on `{` and `0` on `}`, breaks on parse errors (`:913-916, :928-931, :936-942, :949-952`), never checks `ferror(file)`, and returns `open_braces == 0` at `:990`. Parse errors inside the object and truncations before `}` leave `open_braces != 0` and return `false`, but a parse error or I/O error occurring after a closing `}` still returns `true`. Because `/var/run/qubes/qubes-clipboard.bin.metadata` is written only by trusted dom0/GuiVM code (`save_clipboard_metadata` at `:861-895` opens with `"w"` and writes one `{ ... }\n` object with nothing after `}`), no untrusted guest controls this file; this is a low-impact parser-hardening edge case. Nearby queue entries `VAR-25` and `Q43-D-0004-02` cover write-side partial/interrupted clipboard file mismatches rather than this parser return condition.

### Row 3 (`Q44-G-0010`): `ebuf_random_delay` `continue` inside `do-while` evaluates uninitialized `ebuf_rand_data.val`

In `ebuf_random_delay()` (`qubes-gui-daemon/gui-daemon/xside.c:3026-3051`), `union ebuf_rand ebuf_rand_data` (`:3031`) is uninitialized, and on `randsize != sizeof(uint32_t)` line `:3046` executes `continue;` inside a `do-while` loop. In C, `continue` jumps to the `while` condition at `:3047`, reading `ebuf_rand_data.val` even after a failed or short `getrandom()` call (UB). Because `events_max_delay` is bounded to `<= 5000` (`:5106`), `maxval <= 5001` and the rejection threshold is at least `UINT32_MAX - 5000`, so an uninitialized value almost always exits the loop instead of retrying and feeds `:3049`. On Linux dom0/GuiVM, post-boot 4-byte `getrandom(..., 0)` calls cannot return `EINTR` or short reads, `events_max_delay` defaults to `0` (`guid.conf:99`), and no guest can induce `getrandom` failure, making this a real C error-path defect that is practically unreachable in normal Linux operation.

## Verification scope

I read the checked-out `r44` source files and callers in `<lanes>/qubeswave/trees/r44/` read-only, and checked `<lanes>/qubeswave/live-qubes-queue.tsv` and `<lanes>/tracker-push/docs/submissions.md` for duplicates. No patches, live Qubes runs, postings, or pushes were performed.
