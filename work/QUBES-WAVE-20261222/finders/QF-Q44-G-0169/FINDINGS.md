# Security Audit Findings — Chunk Q44-G-0169

Chunk: `Q44-G-0169` | tree `r44` | `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1-889`

---

## LEAD Q44-G-0169-01 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:816 | Missing OpenPGP key-usage enforcement in `command_SETKEY`/`command_SIGKEY`/`setkeydesc` allows RSA signing via `PKDECRYPT` without `PKSIGN` prompt

- **Trust boundary and call chain:** `guest (AppVM) -> VaultVM` over `qubes.Gpg2`.
  - `qubes.Gpg2.service:21` -> `splitgpg2/__main__.py:3` (`main`) -> `splitgpg2/__init__.py:1533` (`GpgServer.run`) -> `437` (`GpgServer.handle_command`) -> `528` -> `816` (`GpgServer.command_SETKEY`) / `811` (`GpgServer.command_SIGKEY`) -> `821` (`GpgServer.setkeydesc`), followed by `950` (`GpgServer.command_PKDECRYPT`) or `980` (`GpgServer.command_PKSIGN`).
- **Attacker control, vulnerable code, and root cause:**
  An untrusted client qube controls the Assuan command stream sent to `split-gpg2`, including the 40-hex keygrip passed to `SETKEY`/`SIGKEY` and the S-expression ciphertext MPI `a` passed to `PKDECRYPT` (`INQUIRE CIPHERTEXT`).
  ```python
    async def command_SIGKEY(self, untrusted_args: Optional[bytes]) -> None:
        args = self.verify_keygrip_arguments(1, 1, untrusted_args, False)
        await self.send_agent_command(b'SIGKEY', args)
        await self.setkeydesc(args)

    async def command_SETKEY(self, untrusted_args: Optional[bytes]) -> None:
        args = self.verify_keygrip_arguments(1, 1, untrusted_args, False)
        await self.send_agent_command(b'SETKEY', args)
        await self.setkeydesc(args)

    async def setkeydesc(self, keygrip: bytes) -> None:
        key: Union[KeyInfo, SubKeyInfo]
        info = self.keygrip_map.get(keygrip)
        if info is None:
            self.update_keygrip_map()
            info = self.keygrip_map.get(keygrip)
  ```
  Although `update_keygrip_map()` (lines 909, 912) stores each key's OpenPGP usage capability flags (`fields[11]`, e.g. `s`, `e`, `c`, `a`) in `BaseKeyInfo.capabilities`, neither `command_SETKEY`, `command_SIGKEY`, `setkeydesc`, `command_PKDECRYPT`, nor `command_PKSIGN` checks those flags. `gpg-agent` stores raw private key material in `private-keys-v1.d/` without OpenPGP usage restrictions and shares a single active key slot (`ctrl->keygrip`) between `SETKEY` and `SIGKEY`. For an RSA signing subkey (`[S]`), raw `PKDECRYPT` computes `c^d mod N`, which for an EMSA-PKCS1-v1_5 padded digest produces a valid RSA OpenPGP signature while passing through `PKDECRYPT`'s approval/autoaccept path instead of `PKSIGN`'s. Similarly, `SETKEY <E>` followed by `SIGKEY <S>` followed by `PKDECRYPT` reuses the shared slot to decrypt with the signing key, and `command_SIGKEY`/`command_SETKEY` send the selection command to `gpg-agent` before `setkeydesc` even verifies `keygrip_map` membership.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Requires opt-in `split-gpg2` configured with a `qubes.Gpg2` policy allowing the client qube, an RSA signing subkey in VaultVM (GnuPG 2.4 default Ed25519 keys are not affected because libgcrypt rejects `PKDECRYPT` on Ed25519), and either `pkdecrypt_autoaccept` enabled (timed or `yes`, while `pksign_autoaccept = no`) or a user willing to approve a `PKDECRYPT` prompt instead of a `PKSIGN` prompt. All code paths are directly verified from source (and previously confirmed live in tracker Trace 56).
- **Decisive verification observation:**
  With an RSA `[S]` subkey in VaultVM, `pksign_autoaccept = no`, and `pkdecrypt_autoaccept = yes`, issuing `SETKEY <RSA-S-keygrip>` (or `SETKEY <E-keygrip>` then `SIGKEY <RSA-S-keygrip>`) followed by `PKDECRYPT` succeeds without any `PKSIGN` confirmation prompt and returns raw modular exponentiation bytes accepted as a valid OpenPGP signature over the attacker-chosen digest; after a fix enforcing `BaseKeyInfo.capabilities` across `SETKEY`/`SIGKEY`/`RESET`/`PKDECRYPT`/`PKSIGN`, `SETKEY <RSA-S-keygrip>` or `PKDECRYPT` on a non-`e` key must fail with Assuan `ERR` (`Wrong key usage`) and produce no private-key operation.
- **Duplicate check:**
  **Already reported (not yet fixed in `r44`).** Tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: `ADV:58` (`58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md`), open upstream issue `QubesOS/qubes-issues#11366`, and open PR `QubesOS/qubes-app-linux-split-gpg2#43`.
- **Other tree (`r43`) status:**
  `qubes-app-linux-split-gpg2` is not present under `/srv/lanes/qubeswave/trees/r43/` (only 11 repos are in `trees/r43/`). Prior tracker records (`ADV:58`) note `r43` / `v1.1.9` had the same unpatched code.
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 5 r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.command_SIGKEY`: returned `command_SETKEY` (816, same bug), `command_HAVEKEY` (762, read-only query, clean), `command_SETKEYDESC` (939, faked `OK`, clean), `command_KEYINFO` (770, read-only query, clean).
  - `qubesidx.py query --tree r44 -k 6 "gpg-agent key usage capability check signing decryption subkey keygrip"`: returned `command_SIGKEY` (811), `command_HAVEKEY` (762), `update_keygrip_map` (891, parses `fields[11]` capabilities), `setkeydesc` (821), `command_SETKEY` (816), and `command_READKEY` (1018, public-key read under `allow_keygen`, clean). No other repo proxies `gpg-agent` Assuan `SIGKEY`/`SETKEY` directly.
- **Confidence:** `high` — directly proven from source (unambiguous missing capability check on `BaseKeyInfo.capabilities` in `r44`, corroborated by `ADV:58`).

---

## LEAD Q44-G-0169-02 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:424 | Stale `qubes-auto-keyring` `st_mtime` check misses secret-subkey deletion/passphrase updates in `private-keys-v1.d/` and rebuilds destructively without locking or stopping `gpg-agent`

- **Trust boundary and call chain:** `guest (AppVM) -> VaultVM` over `qubes.Gpg2`.
  - `qubes.Gpg2.service:21` -> `splitgpg2/__main__.py:3` (`main`) -> `splitgpg2/__init__.py:1526` (`GpgServer.load_config`) -> `424–431` -> `328` (`GpgServer.setup_subkey_keyring`).
- **Attacker control, vulnerable code, and root cause:**
  An untrusted client qube controls when and how many concurrent `qubes.Gpg2` sessions it initiates against the shared VaultVM keyring (`~/.gnupg/qubes-auto-keyring` by default when `source_keyring_dir` is unset), and can continue using any secret subkey left inside `qubes-auto-keyring`.
  ```python
        if self.source_keyring_dir is not None:
            if not self.source_keyring_dir.startswith('/'):
                raise ValueError('Source keyring directory {!r} is not '
                                 'absolute!'.format(self.source_keyring_dir))
            self.gnupghome += '/qubes-auto-keyring'
            try:
                os.makedirs(self.gnupghome, 0o700)
            except FileExistsError:
                stat1 = os.stat(self.source_keyring_dir)
                stat2 = os.stat(self.gnupghome)
                if stat1.st_ino == stat2.st_ino and stat1.st_dev == stat2.st_dev:
                    raise ValueError('{!r} and {!r} are the same directory'
                                     .format(self.gnupghome, self.source_keyring_dir)) from None
                if stat1.st_mtime <= stat2.st_mtime:
                    return
            self.setup_subkey_keyring()
  ```
  And in `setup_subkey_keyring()` (lines 328–357):
  ```python
    def setup_subkey_keyring(self) -> None:
        assert self.source_keyring_dir is not None
        shutil.rmtree(self.gnupghome)
        os.mkdir(self.gnupghome, 0o700)
        xferflags = ('gpg', '--no-armor', '--batch', '--with-colons',
                     '--no-tty', '--disable-dirmngr')
        export_cmd = xferflags + ('--export-secret-subkeys', '--homedir',
                                  self.source_keyring_dir)
        import_cmd = xferflags + ('--import', '--homedir', self.gnupghome,)
        self.log.info('Creating subkeys-only keyring in %r from original keyring %r',
                      self.gnupghome, self.source_keyring_dir)
        with subprocess.Popen(export_cmd,
                              stdout=subprocess.PIPE,
                              stdin=subprocess.DEVNULL,
                              stderr=subprocess.PIPE) as exporter, (
             subprocess.Popen(import_cmd,
                              stdin=exporter.stdout,
                              stdout=subprocess.PIPE,
                              stderr=subprocess.PIPE)) as importer:
            pass
        if exporter.returncode or importer.returncode:
            ...
  ```
  Four defects compound in this default path:
  1. **Stale secret-key retention (`load_config:424-430`):** POSIX `os.stat(dir).st_mtime` updates only when directory entries directly inside `source_keyring_dir` (`~/.gnupg`) are created, renamed, or unlinked. In GnuPG 2.1+, all secret keys live in the subdirectory `private-keys-v1.d/<keygrip>.key` (and GnuPG 2.4 `keyboxd` stores public keys in `public-keys.d/pubring.db`). Deleting a secret subkey file (`rm ~/.gnupg/private-keys-v1.d/<grip>.key`, `gpg-connect-agent DELETE_KEY`, or `gpg --delete-secret-keys` if it does not create a dotlock directly in `~/.gnupg`) or adding/changing a subkey passphrase (`gpg --passwd` / `gpg-agent PASSWD`, which rewrites inside `private-keys-v1.d/`) does **not** advance `os.stat(self.source_keyring_dir).st_mtime`. `stat1.st_mtime <= stat2.st_mtime` stays `True`, `load_config` returns early without calling `setup_subkey_keyring()`, and untrusted client qubes retain signing/decryption access to the deleted or previously passphrase-less secret subkey indefinitely.
  2. **Running `gpg-agent` not killed/reloaded on rebuild (`setup_subkey_keyring:330-357`):** Even when `setup_subkey_keyring()` runs, it never invokes `gpgconf --homedir <gnupghome> --kill gpg-agent` or `RELOADAGENT`. The already-running `gpg-agent` for `qubes-auto-keyring` keeps its Unix socket in `/run/user/<uid>/gnupg/d.<hash>/` and retains cached passphrases in memory across the rebuild.
  3. **Unlocked concurrent rebuild race (`setup_subkey_keyring:330-331`):** No file lock guards `shutil.rmtree(self.gnupghome)` + `os.mkdir` + `gpg --import`. Concurrent `qubes.Gpg2` connections from one or more client qubes during first initialization or after a source keyring update race on `rmtree`/`mkdir`, causing `FileNotFoundError`/`FileExistsError` crashes or tearing down `qubes-auto-keyring` mid-import for other client qubes sharing the VaultVM.
  4. **Broken `Popen` context-manager piping (`setup_subkey_keyring:340-355`):** `with Popen(...) as exporter, Popen(...) as importer: pass` exits `importer.__exit__` immediately after spawn, closing `importer.stdout` and `importer.stderr` while `gpg --import` is still executing (causing `EPIPE` on `gpg --import` output), while leaving `exporter.stderr` open and unread until `importer.wait()` returns (deadlocking if `exporter` writes >64 KiB to stderr). It also logs closed `BufferedReader` reprs (lines 353–355) instead of captured output and silently continues with an empty wiped `self.gnupghome` on non-zero `exporter`/`importer` return codes.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Affects the **default** `split-gpg2` configuration (`source_keyring_dir` unset -> `qubes-auto-keyring` automatically enabled). Security impact occurs when a VaultVM administrator deletes a secret subkey or adds/changes a passphrase in `~/.gnupg` expecting client qubes to lose access (or be prompted for the new passphrase).
  - *Assumption to verify in live test:* Whether the exact installed GnuPG 2.4 `gpg --delete-secret-keys` and `gpg --passwd` CLI invocations avoid creating/removing a temporary dotlock file directly inside `~/.gnupg/` (which would incidentally bump `~/.gnupg`'s `st_mtime`); direct `private-keys-v1.d/` changes, `gpg-connect-agent DELETE_KEY`/`PASSWD`, and `keyboxd` (`public-keys.d/`) modifications unconditionally leave `~/.gnupg` `st_mtime` unchanged.
- **Decisive verification observation:**
  In a VaultVM using default `split-gpg2` config (`source_keyring_dir` unset): (1) have a client qube run one `qubes.Gpg2` command so `~/.gnupg/qubes-auto-keyring` is populated; (2) in VaultVM, delete the secret subkey (`gpg --delete-secret-keys` or `gpg-connect-agent "DELETE_KEY <grip>" /bye`) or set a passphrase via `gpg --passwd` on `~/.gnupg`; (3) compare `stat` mtime of `~/.gnupg` vs `~/.gnupg/qubes-auto-keyring` and have the client qube invoke `HAVEKEY`/`PKSIGN`/`PKDECRYPT` again. The stale copy in `qubes-auto-keyring` still succeeds without refreshing (and for the race, two concurrent `qubes.Gpg2` connections on a newly updated keyring race on `shutil.rmtree`/`os.mkdir`).
- **Duplicate check:**
  **New.** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `qubes-auto-keyring`, `setup_subkey_keyring`, and `source_keyring_dir`: zero hits.
- **Other tree (`r43`) status:**
  `qubes-app-linux-split-gpg2` is not present under `/srv/lanes/qubeswave/trees/r43/`.
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 5 r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.load_config` and `setup_subkey_keyring`: all top hits (`load_config_files`, `GpgServer.__init__`, `main`, `update_keygrip_map`, `setkeydesc`) are inside `splitgpg2/__init__.py` itself.
  - `qubesidx.py query --tree r44 -k 6 "shutil rmtree directory st_mtime keyring cache refresh gpg import export"`: checked top cross-repo hit `qubes-core-admin/qubes/storage/reflink.py:185` (`ReflinkVolume._remove_stale_precache`), which compares `st_mtime_ns` and `st_size` on a single regular image file (not a nested directory tree), so it is not affected by the directory-mtime trap.
- **Confidence:** `medium` — the POSIX top-level `st_mtime` blind spot on `private-keys-v1.d/`, missing `gpg-agent` reload/kill, unlocked `rmtree` race, and broken `Popen` context manager are 100% certain in source; rated `medium` pending verification of whether specific `gpg` CLI subcommands (`--delete-secret-keys`, `--passwd`) avoid touching top-level dotlocks in `~/.gnupg/` on Qubes 4.3/4.4 GnuPG builds.

---

## LEAD Q44-G-0169-03 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:436 | `run()` and `close()` continue dispatching pipelined client commands after `close_on_filtered_error()`

- **Trust boundary and call chain:** `guest (AppVM) -> VaultVM` over `qubes.Gpg2`.
  - `qubes.Gpg2.service:21` -> `splitgpg2/__main__.py:3` (`main`) -> `splitgpg2/__init__.py:1533` (`GpgServer.run`) -> `436–437` (`while not self.client_reader.at_eof(): await self.handle_command()`) -> `532` (`GpgServer.close_on_filtered_error`) -> `515` (`GpgServer.close`), and `547` (`GpgServer.handle_inquire`) -> `515` (`GpgServer.close`).
- **Attacker control, vulnerable code, and root cause:**
  An untrusted client qube controls the byte stream written to qrexec stdin and can pipeline many Assuan commands in a single write (up to `StreamReader`'s 64 KiB internal buffer).
  ```python
    async def run(self) -> None:
        await self.connect_agent()
        try:
            while not self.client_reader.at_eof():
                await self.handle_command()
        finally:
            ...

    def close(self, reason: str, log_level: int = logging.ERROR) -> None:
        self.log.log(log_level, '%s; Closing!', reason)
        # pylint: disable=protected-access
        cast(Any, self.client_reader)._transport.close()
        self.client_writer.close()
        if self.agent_writer is not None:
            self.agent_writer.close()
  ```
  When the first command triggers `Filtered` (or an error or `BYE`), `close_on_filtered_error()` calls `self.close()`, which closes the transports but sets no `closed` flag and leaves already-buffered bytes in `self.client_reader._buffer`. In Python's `asyncio.StreamReader`, `at_eof()` returns `self._eof and not self._buffer`, which stays `False` as long as pipelined lines remain buffered. `run()` therefore keeps calling `handle_command()` on every remaining buffered command. Although `agent_writer` is closing, each subsequent buffered command still runs its local VaultVM side effects: filtered commands synchronously spawn `notify-send` (`close_on_filtered_error:509`), `PKSIGN`/`PKDECRYPT` pop up `zenity` confirmation dialogs (`request_timer:636`) and touch `timestamp_path` (`641`) if approved, and unknown `SIGKEY`/`SETKEY` spawn `gpg --list-secret-keys` (`setkeydesc:825` -> `update_keygrip_map`). Thus a single approved qrexec call can trigger thousands of VaultVM notifications or confirmation dialogs after the session was supposed to be terminated.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Requires opt-in `split-gpg2` with `qubes.Gpg2` policy permitting the client qube (even an `ask` policy approved once by the user permits a single connection to pipeline thousands of commands). No unverified assumptions; behavior follows directly from CPython `asyncio.StreamReader.at_eof()`.
- **Decisive verification observation:**
  Send a single write containing a rejected command followed by additional commands (e.g., `BADCMD\nBADCMD\n...` or `BADCMD\nPKSIGN\n`) on one `qubes.Gpg2` session and count calls to `handle_command()` / `notify-send` / `zenity`. Unpatched `r44` executes the trailing pipelined commands and invokes `notify-send`/`zenity` after the first `close_on_filtered_error()`; with a `self.closed` flag checked in `run()`, zero trailing commands are dispatched.
- **Duplicate check:**
  **Already in tracker, not sent upstream / not fixed in `r44`.** Documented in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` and patched in `ref/tracker/patches/qubes-app-linux-split-gpg2.patch` (`Upstream: Not sent`). Still present in `r44`.
- **Other tree (`r43`) status:**
  `qubes-app-linux-split-gpg2` is not present under `/srv/lanes/qubeswave/trees/r43/`.
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 5 r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.run`: all top hits (`main`, `connect_agent`, `send_agent_command`, `GpgServer.__init__`) are in `splitgpg2/__init__.py`.
  - `qubesidx.py query --tree r44 -k 6 "asyncio StreamReader at_eof close pipelined"`: checked `qubes-core-admin/qubes/api/__init__.py:426` (`QubesDaemonProtocol.eof_received`, single-request protocol using `transport.abort()`, not a multi-command `at_eof()` loop) and `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:142` (`read_all_up_to_limit`, bounded single-message reader). No cross-repo sibling found.
- **Confidence:** `high` — deterministic `asyncio.StreamReader.at_eof()` semantics verified directly from source and corroborated by `ADV:14`.

---

## LEAD Q44-G-0169-04 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:647 | Missing `client_writer.drain()` backpressure in `client_write()`/`handle_command()` allows VaultVM memory exhaustion

- **Trust boundary and call chain:** `guest (AppVM) -> VaultVM` over `qubes.Gpg2`.
  - `qubes.Gpg2.service:21` -> `splitgpg2/__main__.py:3` (`main`) -> `splitgpg2/__init__.py:1533` (`GpgServer.run`) -> `437` (`GpgServer.handle_command`) -> `528` (`command_*`, e.g. `command_NOP:948`, `command_AGENT_ID:759`, `command_OPTION:749`, `command_KEYINFO:773`, `command_HAVEKEY:768`) -> `668` (`fake_respond`) / `1120,1124` (`handle_agent_response`) -> `647` (`GpgServer.client_write`).
- **Attacker control, vulnerable code, and root cause:**
  An untrusted client qube controls both its outbound command rate on stdin and whether it reads responses from stdout (qrexec pipe).
  ```python
    async def handle_command(self) -> None:
        try:
            untrusted_line = await self.read_one_line_from_client()
            if not untrusted_line:
                # EOF
                return

            untrusted_cmd, untrusted_args = extract_args(untrusted_line)
            try:
                command = self.commands[untrusted_cmd]
            except KeyError as e:
                raise Filtered from e
            await command(untrusted_args=untrusted_args)
        except Filtered as e:
            ...

    def client_write(self, data: bytes) -> None:
        self.log_io('C <<<', data)
        self.client_writer.write(data)
  ```
  Although `splitgpg2/stdiostream.py` defines `StdoutWriterProtocol` specifically to provide `_drain_helper()` / `pause_writing()` / `resume_writing()` flow control for `StreamWriter.drain()`, neither `client_write()`, `handle_command()`, nor `handle_agent_response()` ever awaits `self.client_writer.drain()`. When a malicious client stops reading from stdout and streams lightweight commands (`NOP`, `AGENT_ID`, `OPTION putenv=x`, `KEYINFO --list`), `self.client_writer.write()` appends responses endlessly into asyncio's transport write buffer in VaultVM RAM, causing unbounded memory growth and VaultVM OOM DoS affecting all services in VaultVM.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Requires opt-in `split-gpg2` with `qubes.Gpg2` policy permitting the client qube to open one connection. No unverified assumptions; `drain()` does not appear anywhere in `splitgpg2/__init__.py`.
- **Decisive verification observation:**
  Connect to `GpgServer` over a pipe, pause reading on the client stdout pipe, and continuously write `AGENT_ID\n` or `KEYINFO --list\n` to stdin. Observe the VaultVM `splitgpg2` process RSS and transport write-buffer size grow linearly without stalling; after adding `await self.client_writer.drain()` in `handle_command` and `handle_agent_response`, the server blocks reading further commands once the write-buffer high-water mark is reached.
- **Duplicate check:**
  **Already in tracker, not sent upstream / not fixed in `r44`.** Documented in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` and patched in `ref/tracker/patches/qubes-app-linux-split-gpg2.patch` (`Upstream: Not sent`). Still present in `r44`.
- **Other tree (`r43`) status:**
  `qubes-app-linux-split-gpg2` is not present under `/srv/lanes/qubeswave/trees/r43/`.
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 5 r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.client_write`: checked `agent_write` (1088, local trusted `gpg-agent` socket), `fake_respond` (667, calls `client_write`), `close` (499), and `qubes-core-admin/qubes/api/__init__.py:543` (`QubesDaemonProtocol.write`, single-response/event transport write with `watch_hangup()`).
  - `qubesidx.py query --tree r44 -k 6 "asyncio StreamWriter write without drain backpressure buffer"`: checked `qubes-core-admin/qubes/backup.py:995–1028` (`handle_streams`), which loops `stream_out.write(buf)` in 400 KiB chunks without `await stream_out.drain()` (separate chunk/repo, worth noting as a potential sibling pattern in `qubes-core-admin`).
- **Confidence:** `high` — `drain()` is completely absent from `splitgpg2/__init__.py` while `StdoutWriterProtocol._drain_helper` exists specifically for it; corroborated by `ADV:14`.

---

## LEAD Q44-G-0169-05 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:793 | `command_GENKEY` accepts duplicate `--timestamp=` options expanding past `MAX_LINE_LENGTH` (and lacks user confirmation under opt-in `allow_keygen`)

- **Trust boundary and call chain:** `guest (AppVM) -> VaultVM` over `qubes.Gpg2` (when opt-in `allow_keygen = yes`).
  - `qubes.Gpg2.service:21` -> `splitgpg2/__main__.py:3` (`main`) -> `splitgpg2/__init__.py:1533` (`GpgServer.run`) -> `437` (`GpgServer.handle_command`) -> `528` -> `775` (`GpgServer.command_GENKEY`) -> `809` (`GpgServer.send_agent_command`) -> `1065` -> `1090` (`GpgServer.agent_write`).
- **Attacker control, vulnerable code, and root cause:**
  When `allow_keygen = yes` is configured for a client qube, the client controls `untrusted_args` passed to `GENKEY` (up to `MAX_LINE_LENGTH = 1000`).
  ```python
    async def command_GENKEY(self, untrusted_args: Optional[bytes]) -> None:
        if not self.allow_keygen:
            raise Filtered
        args = []
        if untrusted_args is not None:
            cache_nonce_seen = no_protection = False
            for untrusted_arg in untrusted_args.split(b' '):
                if untrusted_arg in (b'--no-protection', b'--inq-passwd'):
                    ...
                    no_protection = True
                    args.append(untrusted_arg)
                elif untrusted_arg.startswith(b'--timestamp='):
                    # Allow --timestamp=, but set creation time to now, no
                    # matter what the client passed.
                    if cache_nonce_seen:
                        # option must come before cache_nonce
                        raise Filtered
                    args.append(time.strftime('--timestamp=%Y%m%dT%H%M%S',
                                              time.gmtime()).encode('ascii'))
  ```
  Unlike `no_protection` and `cache_nonce_seen`, `command_GENKEY` does not track whether `--timestamp=` was already seen. Each 12-byte `--timestamp=` token is expanded into a 27-byte `--timestamp=YYYYMMDDTHHMMSS` token (+15 bytes). Sending 36 repeated ` --timestamp=` tokens (475 bytes <= 1000) expands `cmd_with_args` to 1015 bytes > `MAX_LINE_LENGTH` (1000). This is the exact QSB-124 line-expansion pattern; in `r44`, it is caught at the last moment by `if len(data) > MAX_LINE_LENGTH: raise AssertionError(...)` in `agent_write:1090`, which prevents Assuan command injection into `gpg-agent` (unlike pre-QSB-124), so it fails closed by closing the attacker's own connection via `handle_command`'s `except BaseException` (`close('error')`, skipping `close_on_filtered_error`'s `ERR` and notification). Separately, `command_GENKEY` never invokes `request_timer`, so under opt-in `allow_keygen = yes` an untrusted client can generate unlimited 4096-bit RSA keys without prompting the user, consuming VaultVM CPU and disk.
- **Preconditions under Qubes OS defaults and unverified assumptions:**
  Not reachable under default `split-gpg2` configuration (`allow_keygen = no` by default; `README.md` explicitly warns `allow_keygen = yes` is "not security supported"). No Assuan injection occurs in `r44` because `agent_write:1090` uses explicit `raise AssertionError` (cannot be bypassed with Python `-O`).
- **Decisive verification observation:**
  With `allow_keygen = yes`, send `GENKEY` followed by 36 space-separated `--timestamp=` tokens (total length 475 bytes). Unpatched `r44` raises `AssertionError("BUG: About to send too long line to agent!")` inside `agent_write:1090` instead of `Filtered`; after tracking `timestamp_seen`, the second `--timestamp=` raises `Filtered` immediately in `command_GENKEY`.
- **Duplicate check:**
  **Already in tracker, not sent upstream / not fixed in `r44`.** Patched in `/srv/lanes/qubeswave/ref/tracker/patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch` (referenced in `ADV:14`). Still present in `r44`.
- **Other tree (`r43`) status:**
  `qubes-app-linux-split-gpg2` is not present under `/srv/lanes/qubeswave/trees/r43/` (note tracker also has `p5-ipc-userspace/qubes-app-linux-split-gpg2-r43.patch` targeting the same lines on `release4.3`).
- **Cross-repo variant check:**
  - `qubesidx.py similar -k 5 r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.command_GENKEY`: checked `command_HAVEKEY` (762, length-preserving), `command_READKEY` (1018, single 40-char keygrip + `-- `, <= 52 bytes), `command_SETKEY` (816, fixed 48 bytes), `command_SIGKEY` (811, fixed 48 bytes).
  - `qubesidx.py query --tree r44 -k 6 "assuan line length MAX_LINE_LENGTH timestamp option duplicate argument"`: checked `qubes-app-linux-split-gpg/qubes.Gpg.service` (uses classic `gpg-server`, not Assuan) and `splitgpg2/__init__.py:extract_args` (170). No other Assuan option-expansion path found.
- **Confidence:** `low` — the missing duplicate `--timestamp=` check and unprompted keygen are certain in source, but security severity is low because `allow_keygen` is opt-in and explicitly documented as unsupported, and `agent_write:1090` (`raise AssertionError`) prevents overlong-line injection into `gpg-agent`.
