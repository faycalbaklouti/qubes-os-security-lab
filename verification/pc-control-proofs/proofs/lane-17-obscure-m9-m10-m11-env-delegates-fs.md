# Lane 17d (`lane-17-obscure-m9-m10-m11-env-delegates-fs`) — Obscure Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof (M9, M10, M11)

## Plain-English Summary

Across **16 audited Qubes OS 4.3.2 and Whonix repositories**, an untrusted qube, USB backend (`sys-usb`), UpdateVM, backup/archive source, or unprivileged local account gains **zero Program Counter (`PC` / `RIP`) control (`PC_CONTROLLED == 0`)** and **zero cross-boundary shell, interpreter, or dynamic-linker code execution (`0` sentinel hits)** through obscure environment-variable smuggling (**M9**), hidden parser/delegate/CLI option-injection sinks (**M10**), or symlink/hardlink/FIFO/`/proc/self/mem` startup-file overwrites (**M11**).

Both execution modes of `tests/run_test.py` — **live-lab mode** (`--require-lab`, assembling fresh `origin/HEAD` archives from `/srv/qubes-lab/repos/*` and applying verified patches from `/srv/qubes-lab/tracker/patches/verified/*`) and **clean-clone standalone mode** (`sudo -n unshare -m` with an empty `tmpfs` mounted over `/srv/qubes-lab`, running purely from `tests/vendor_extracts/`) — exit **`0`** (`9/9` pytest suites passed, `12/12` ELF objects verified with `0` dynamic indirect calls, `55/55` Python files verified with `0` AST boundary findings, and `0` leftover `/tmp/pc_lane17d_*` or `tests/` build/cache artifacts).

---

## Mechanism & Verdict Matrix

| Mechanism | Audited Components (`origin/HEAD` + Verified Patches) | Adversarially Tested Vectors | Verification Method | `PC_CONTROLLED` | Sentinel / Overwrite Hits | Verdict |
|---|---|---|---|---:|---:|---|
| **M9a — `qrexec` & Setuid Env Isolation** | `qubes-core-qrexec` (`af105736920a`), `qubes-linux-utils` (`caf6beb0f4a5`), `qubes-core-admin-linux` (`a2ff2c3b2864`), `qubes-core-agent-linux` (`573c5c057134`) | `LD_PRELOAD`, `LD_AUDIT`, `LD_LIBRARY_PATH`, `GCONV_PATH`, `PYTHONPATH`, `PYTHONINSPECT`, `BASH_ENV`, `ENV`, `IFS`, `PS4`, Shellshock `() { :; };`, caller `QREXEC_*` spoofing, embedded `\n` | `static_assert` on `qrexec.h` wire structs; `pc_guard.h` + ASan/UBSan execution of `qubes_pure_is_valid_qube_name`, `sanitize_name`, `exec_qubes_rpc2` (`use_shell=false` & `true`); `qrexec.policy.parser` | **`0`** | **`0`** | **PASS** |
| **M9b — `pam_exec` `yk-auth`** | `qubes-app-yubikey` (`da8f9e368261` + `s6` patch, Adv. `41-MEDIUM`) | Untrusted `sys-usb` responses with `() { :; };`, `LD_PRELOAD=...`, `BASH_ENV=...`, `$(touch ...)`, `` `touch ...` ``, `[ -o ... ]`, `BASH_FUNC_grep%%`, empty key/response | Sandboxed `/bin/bash` execution of pre-fix & post-fix `bin/yk-auth` (`bash -n` clean) with mock `qvm-run` | **`0`** | **`0`** (post-fix also closes empty-key `rc=0 -> 1` bypass) | **PASS** |
| **M9c — Linux ELF `AT_SECURE` & `ld-linux`** | Linux kernel `binfmt_elf` (`7.0.0-1018-aws`) + glibc `ld-linux` / `secure_getenv()` | Real constructor `.so` via `LD_PRELOAD` & `LD_AUDIT`, plus `LD_LIBRARY_PATH`, `GCONV_PATH`, `HOSTALIASES`, `TMPDIR`, `PYTHONPATH`, `BASH_ENV` | Positive control (`AT_SECURE=0`, constructor fires) vs real UID `65534 -> 0` `04755` setuid `execve` (`AT_SECURE=1`) | **`0`** | **`0`** across `AT_SECURE=1` (`raw=NULL`, `sec=NULL`) | **PASS** |
| **M10a — YAML Deserialization** | `onion-grater` (`347c8f0af8c7` + `frontiers` patch), `qubes-mgmt-salt` (`f3619c8a669c` + `s5` patch) | `!!python/object/apply:os.system`, `!!python/object/new:subprocess.Popen`, `!!python/name:builtins.getattr` | Python AST audit (`100%` `yaml.safe_load`, `0` `yaml.load`) + runtime `ConstructorError` proof | **`0`** | **`0`** | **PASS** |
| **M10b — Jinja2 SSTI & XML XXE/XSLT** | `qubes-core-admin` (`cbc49fc8033b`), `qubes-core-admin-client` (`9bd168a0688e`), `qubes-mgmt-salt` | `{{ ''.__class__.__mro__ }}`, `{% for c in ... %}`, `<!ENTITY xxe SYSTEM "file://...">`, parameter entity `%pe;`, XSLT/XInclude check | `jinja2.Environment(FileSystemLoader, StrictUndefined, autoescape=True)` render + `lxml.etree` (`XMLParser(resolve_entities=False, no_network=True)` & `Core3VM.handle_firewall_xml`) | **`0`** | **`0`** (`0` MRO evaluation, `0` secret disclosure) | **PASS** |
| **M10c — GraphicsMagick Coders & Options** | `qubes-linux-utils` (`qubesimgconverter`, Adv. `33-MEDIUM`), `qubes-app-linux-img-converter` (`a2a93245a43c`), `qubes.GetImageRGBA`, `/usr/bin/gm` | `msl:/tmp/...` XML `<write>`, `ephemeral:/tmp/...` file-delete coder, `-write`, `+write`, newline `png\nmsl:...` type prefix | Post-fix `Image.get_through_dvm`, `Image.load_from_file` (`./-write`), `qvm-convert-img` (`--`), and real `/usr/bin/gm` via `qubes.GetImageRGBA` | **`0`** | **`0`** (`0` MSL writes, `0` `ephemeral:` deletes) | **PASS** |
| **M10d — SSH / GPG / Tar Option Injection** | `qubes-mgmt-salt` (`ssh-wrapper`), `qubes-whonix` (`qubes-remote-support-provider`), `split-gpg` (`7cf73390709f`), `split-gpg2` (`c72f19ce425e`), `qvm-template`, `qvm-console` | `-oProxyCommand=touch ...`, `scp` `dst_path` `"; touch ...; #`, `--use-agent`, `--agent-program=...`, `--trusted-key`, Assuan `EXEC`/`OPTION agent-program`, `--checkpoint-action=exec=...` | Native C `gpg-common.c` under `pc_guard.h` + ASan/UBSan; `ssh-wrapper` `scp` piped into real `/bin/bash`; `splitgpg2.GpgServer`; `qvm_template.check_target_name`; `qvm-console` | **`0`** | **`0`** | **PASS** |
| **M10e — Qt & GTK/Pango Markup** | `qubes-manager` (`55a87fe7ae5d`, Adv. `36-LOW`), `qubes-desktop-linux-manager` (`d5aefb9de99c`, Adv. `43-LOW`) | `<a href="file:///tmp/...">`, `<script>...</script>`, `<img src="/etc/shadow">`, `AT&T <b>TRUSTED</b>` | Post-fix `escape_for_rich_text` / `plain_text_as_rich_text` (`html.escape`) + real `GLib.markup_escape_text` & `Pango.parse_markup` | **`0`** | **`0`** (100% literal text) | **PASS** |
| **M11 — Symlink / Hardlink / FIFO / `/proc/self/mem`** | `qubes-linux-utils` (`unpack.c`), `qfile-unpacker`, `qfile-dom0-unpacker`, `qubes-desktop-linux-common` (`#11324`, Adv. `21-MEDIUM`), `qubes-whonix` (`replace-ips`, Adv. `34`/`44`) | `../.bashrc` traversal, stream & pre-planted symlinks -> `.bashrc` / `/proc/self/mem` / parent dir, hardlink to root-owned file, `mkfifo` named pipes, `S_IFIFO`/`S_IFCHR`/`S_IFBLK`/`S_IFSOCK` | Real `do_unpack_ext()` under `pc_guard.h` + ASan/UBSan (`O_NOFOLLOW\|O_CREAT\|O_EXCL`, `--only-regular-files`), `appicons_create` SHA-256 tree snapshot, `replace-ips` (`O_DIRECTORY\|O_NOFOLLOW\|O_NONBLOCK` + `seteuid`) | **`0`** | **`0`** (`0` writes outside sandbox, `<1s` non-blocking FIFO reject) | **PASS** |

---

## Key Technical Proofs

### 1. M9 — `qrexec` Wire Protocol, `exec_qubes_rpc2()`, `pam_exec` `yk-auth`, and Linux `AT_SECURE`

1. **Zero Environment Block in `qrexec` Wire Protocol (`qrexec.h`):**
   Compile-time `static_assert` checks in `tests/test_pc_m9_m10_m11_native.c` verify the exact byte layouts of `struct trigger_service_params` (`128` bytes), `struct trigger_service_params3` (`offsetof(service_name) == 96`), `struct trigger_service_params4` (`offsetof(service_name) == 160`), and `struct exec_params` (`offsetof(cmdline) == 8`). Caller `environ` is never serialized across vchan.
2. **Allowlisted `QREXEC_*` Construction & Caller Spoof Stripping (`libqrexec/exec.c`):**
   - `qubes_pure_is_valid_qube_name()` (`qube-name.c`) enforces `\A[A-Za-z][A-Za-z0-9_.-]{0,30}\Z` (rejecting all `=`, `/`, `;`, whitespace, newlines, `()`, `{}`, `$`), while `qrexec-daemon.c:sanitize_name(..., "+")` rewrites any byte outside `[A-Za-z0-9_.-+]` to `'_'` before policy evaluation or target invocation.
   - `should_strip_env_var()` strips any pre-existing `QREXEC*` entries from `envp` (except `QREXEC_SERVICE_PATH` and `QREXEC_AGENT_PID`), and `exec_qubes_rpc2()` populates only the fixed allowlist (`QREXEC_REQUESTED_TARGET_TYPE`, `QREXEC_REQUESTED_TARGET` / `QREXEC_REQUESTED_TARGET_KEYWORD`, `QREXEC_SERVICE_FULL_NAME`, `QREXEC_REMOTE_DOMAIN`, `QREXEC_SERVICE_ARGUMENT`). Even in `use_shell=true` (`/bin/sh -lc`), values are passed as positional parameters `$1..$5` (`export "QREXEC_SERVICE_FULL_NAME=$2" ...`) rather than interpolated into shell syntax (`PC_CONTROLLED=0`, `0` sentinel hits).
3. **Linux Kernel `AT_SECURE=1` Dynamic Linker Scrubbing (`tests/at_secure_helpers.c`):**
   - Positive control (`RUID=1000, EUID=1000, AT_SECURE=0`): `LD_PRELOAD=libbenign_preload.so` runs `__attribute__((constructor))` and writes the control sentinel.
   - Privilege transition (`RUID=65534 -> EUID=0` on a `04755` binary, `AT_SECURE=1`): `ld-linux` strips `LD_PRELOAD`, `LD_AUDIT`, `LD_LIBRARY_PATH`, `GCONV_PATH`, `HOSTALIASES`, and `TMPDIR` (`getenv() == NULL`, `secure_getenv() == NULL`, **`0` constructor executions**), while `secure_getenv()` returns `NULL` for `PYTHONPATH` and `BASH_ENV`.

### 2. M10 — Deserializers, Template/XML Parsers, GraphicsMagick, CLI Options, and UI Markup

- **YAML (`onion-grater`, `onion-grater-merger`, `qubes-mgmt-salt`):** AST scan confirms `0` calls to `yaml.load` / `unsafe_load` / `full_load`; feeding `!!python/object/apply:os.system` and `!!python/object/new:subprocess.Popen` raises `yaml.constructor.ConstructorError` with `0` sentinel hits.
- **Jinja2 & `lxml.etree` (`qubes-core-admin`, `qubes-core-admin-client`):** `qubes/app.py` uses `jinja2.FileSystemLoader` with `autoescape=True` and `StrictUndefined` (never `from_string(untrusted)`), rendering `{{ ''.__class__.__mro__ }}` as inert escaped text. Both `lxml.etree.XMLParser(resolve_entities=False, no_network=True)` and default `lxml.etree.fromstring` / `Core3VM.handle_firewall_xml` refuse external `file://` entities (`0` secret disclosure, `0` XSLT/XInclude sinks in AST).
- **GraphicsMagick (`qubesimgconverter` + `qubes.GetImageRGBA` + real `/usr/bin/gm`):** Post-fix `Image.get_through_dvm` treats existing colon-containing paths as literal files (`-\n`) and enforces `re.fullmatch(r'[A-Za-z0-9+-]+', filetype)` on `TYPE:PATH` prefixes; `Image.load_from_file` prefixes `-`/`+` filenames with `./`; `qvm-convert-img` passes `--`; and `qubes.GetImageRGBA` feeds `/tmp/qimg-XXXXXXXX` into real `/usr/bin/gm`, rejecting MSL XML payloads with `0` `<write>` creations and `0` `ephemeral:` deletions.
- **CLI Option Wrappers (`ssh-wrapper`, `split-gpg`, `split-gpg2`, `qvm-template`, `qvm-console`, `qubes-remote-support-provider`):** `ssh-wrapper` absorbs `-oProxyCommand=...` in `argparse` without ever invoking `/usr/bin/ssh`, and post-fix `scp()` quotes `dst_path` with `shlex.quote()` + `|| exit 1` (verified against real `/bin/bash` so failed redirection never executes stdin payload lines). Compiled `gpg-common.c` (`dyn_indirect_calls=0`) rejects `--use-agent`, `--agent-program`, `--homedir`, `--exec-path`, server-side `--verify <file>`, and post-fix `--trusted-key` (`PC_CONTROLLED=0`). `splitgpg2.GpgServer` rejects unallowed Assuan commands/options with `Filtered`.
- **Qt & GTK/Pango Markup (`qubes-manager`, `qui`):** `escape_for_rich_text()` and `GLib.markup_escape_text()` (verified via `Pango.parse_markup`) neutralize `<a href="...">`, `<script>`, and `<img>` into exact literal text.

### 3. M11 — Unpackers, `appicons_create` (`#11324`), and `replace-ips` Filesystem Guards

- **Native C Unpacker (`qrexec-lib/unpack.c` + `unicode.c`, `14 + 10` functions, `0` indirect calls):** Under `pc_guard.h` + ASan/UBSan, `do_unpack_ext()` deterministically rejects `../.bashrc` and `/proc/self/mem` path traversals (`exit=84`, `EILSEQ`), escaping stream symlinks (`exit=67`, `ENOLINK`), pre-planted leaf symlinks to `.bashrc` or `/proc/self/mem` and pre-planted FIFOs via `O_CREAT | O_EXCL | O_NOFOLLOW` (`exit=17`, `EEXIST`), symlinked intermediate directories via `opendir_safe(..., O_DIRECTORY | O_NOFOLLOW)` (`exit=20`), special modes `S_IFIFO`/`S_IFCHR`/`S_IFBLK`/`S_IFSOCK` (`exit=22`, `EINVAL`), and all symlinks when `flags=0` (`--only-regular-files` in `qfile-dom0-unpacker`).
- **`appicons_create` (`qubes-desktop-linux-common`, `#11324`):** Post-fix `if x and '/' not in x` skips traversal and `/proc/self/mem` entries in `menu-items`; SHA-256 tree snapshots verify `0` modifications outside `apps.icons`.
- **`replace-ips` (`qubes-whonix`):** Component-by-component `O_DIRECTORY | O_NOFOLLOW` directory walking, `seteuid`/`setegid` drop to the `/home/<user>` owner, `O_RDONLY | O_NOFOLLOW | O_NONBLOCK`, and `S_ISREG` + `st_uid == owner_uid` checks reject symlinks to `.bashrc` and `/proc/self/mem`, symlinked parent directories, hardlinks to root-owned files, and FIFOs (non-blocking in `< 0.2s`) while atomically updating legitimate regular config files.

---

## Reproducing Both Modes

```bash
# 1. Live-lab mode (requires /srv/qubes-lab/repos and /srv/qubes-lab/tracker/patches/verified):
python3 -B reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/run_test.py --require-lab

# 2. Clean-clone standalone mode under mount-namespace isolation with tmpfs over /srv/qubes-lab:
CLONE="$(mktemp -d /tmp/pc_lane17d_clone_XXXXXX)"
cp -a reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests "$CLONE/tests"
sudo -n unshare -m bash -euo pipefail -c "mount -t tmpfs tmpfs /srv/qubes-lab && python3 -B '$CLONE/tests/run_test.py'"
rm -rf -- "$CLONE"
```
