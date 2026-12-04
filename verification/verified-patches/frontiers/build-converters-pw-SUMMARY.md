# Patches and tests: PDF/image converters, Split SSH, Video Companion, PipeWire audio

Date: 2026-12-03. Work directory: `aws:/srv/qubes-lab/runs/frontiers-20261203/build-converters-pw/`.
Inputs: `lane3-converters-split/report.md` and `lane5-pipewire-stubdom-dom0upd/report.md`.
Revised after the `gemini-4-carbon` review (`verify-gemini-converters-pw/report.md`); see
"Review round 1".

## Read this first

- **Nothing here was tested on a live Qubes system.** All evidence comes from unit tests and
  end-to-end tests in throwaway Fedora 41 / Fedora 44 containers on the AWS host. dom0, the
  shared `/srv/qubes-lab/repos/` clones, and `/srv/qubes-lab/patches/` were not touched. Package
  freshness of the live lab was not checked.
- **Review status:**
  - **Done:** a hostile `gemini-4-carbon` review of all 41 commits. I confirmed every one of its
    findings independently and applied all of them (see "Review round 1").
  - **Not done:** the `anthropic/claude-fable-5-2` review that `AGENTS.md` also requires. The
    revised commits have not been re-reviewed either.
- **Severity is not assessed here.** The tests prove the code behaves differently before and after
  each fix. They do not prove that an attacker can reach the bug in a normal Qubes installation,
  except where stated.
- **AWS host:** `ssh aws` is instance `<aws-ec2-id>` (m8i.4xlarge, <aws-lab-ip>), not
  `<aws-ec2-id>` from `AGENTS.md`. It is not the forbidden `<aws-ec2-id>`.
- **Patch files:** all 7 apply with `git am` to the current upstream branches (unchanged as of
  19:35 UTC), and every commit has the `Co-authored-by` trailer. A secret scan of `patches/`,
  `logs/`, `stage/` and this file found nothing.

## Review round 1: gemini-4-carbon findings and what changed

| # | Finding | My independent check | Change |
|---|---|---|---|
| 1 | pdf `c071ef1` counts the 10 GiB limit over raw page bytes. These are temporary (each page is deleted after conversion), so long legitimate documents are cut off. | A 412-page A4 job at 300 dpi is rejected at page 412 with `c071ef1` and accepted without it (`pdf-c071ef1-412-page-regression-demo.log`). The math gives 411.4 pages at 300 dpi and 102.9 at 600 dpi. | **Dropped.** The total-output issue (PDF-02) is open again. |
| 2 | pdf `34a9ee4`: a Title with a line break such as `A\nPages: notanint` still crashes the conversion. | Reproduced with real `pdfinfo` (poppler 24.08 and 26.01). Real pdfinfo prints the actual `Pages:` line after all free-text fields (`pdf-real-pdfinfo-multiline-probe.log`). | Revised as `89ca86b`: only `Pages:\s+<digits>` lines count, and the last one wins. |
| 3 | QVC `9a1e11c`: the QubesDB lookup has no trailing `/`, so `dev` matches `dev-video0`. | The `handle_list()` source in qubes-core-qubesdb does a raw `strncmp` prefix match. With the reviewed commit, port `d` still returned a fake webcam. | Revised as `12f394c`: the lookup adds `/`, like `device_get()` does. |
| 4 | QVC `6b0f158`: refusing odd sizes breaks screen sharing of odd-sized displays. | The sender passes the monitor size unchanged. Odd sizes were accepted before the patch. | Revised as `01c0abf`: only 0 is refused. |
| 5 | imgconverter `b52946c` / `ddc6447`: `Path("icon.png")` now raises `AttributeError` (it worked before), and a leading `+` is also parsed as an option by `gm`. | `gm identify +icon.png` gives `Unrecognized option`. With the reviewed commit, a plain `Path('icon.png')` errors. | Revised as `a1914b3` / `6bfaf7a`: the name is converted with `os.fsdecode()`, and `./` is added for a leading `-` or `+`. |
| opt. | split-ssh filter prints a traceback when the client closes early or the agent socket is missing. | Confirmed (`split-ssh-filter-errors-prepost.log`). | **New, separate commit `f90109e`:** a one-line error, still exit 1. It can be dropped on its own. |

- **Not applied:** the reviewer's other optional note, creating a new `~/.ssh` with mode 0700
  (`umask 0077`). Before the patch, a missing `~/.ssh` was even created root-owned
  (`split-ssh-keydir-prepost.log`), so this is extra hardening, not a regression.
- **Rebased with identical content** (only the surrounding diff context changed, because of the
  drop): `d0be45b`→`c8057ea`, `331c4fd`→`4a4d4f4`, `a74af81`→`148fc82`, `36a889a`→`df393c5`.
- `logs/range-diff-*.txt` shows exactly what changed per series. The reviewed versions are kept
  as the branches `review/gemini-reviewed` and `review/gemini-reviewed-release4.3` in the `src/`
  clones.
- Logs ending in `-v2` are from this round. The other logs are from the first round and use the
  old commit hashes.

## Where I did not follow the request, and why

1. **No `--` for GraphicsMagick (qubes-linux-utils).** `gm` does not support `--`: GraphicsMagick
   1.3.42 (Ubuntu) and 1.3.45 (Fedora 41 and 44) fail with `Unrecognized option (--)`, so adding
   it would break every image conversion (`logs/imgconv-gm-dashdash-probe.log`). Instead:
   - `load_from_file()` adds `./` before names that start with `-` or `+`.
   - `save()` is unchanged. `gm convert` always treats its last argument as the output file
     (`logs/imgconv-gm-leading-dash-probe.log`).
2. **No total size limit in pdf-converter page mode.** The requested `MAX_OUTPUT_SIZE` check
   rejected legitimate documents, so it was dropped (review finding 1).
3. **Split SSH forwards one extension.** The filter also forwards
   `session-bind@openssh.com` (message 27, that exact name only). With only messages 11 and 13
   allowed, keys added with destination limits (`ssh-add -h`) stop working completely
   (`logs/split-ssh-real-ssh-login.log`). The reviewer agreed this commit should stay. To get the
   strict 11/13-only version, drop `886d4b1`; commit `f90109e` on top of it applies either way.
4. **qubes-app-linux-pdf-converter has no `release4.3` branch upstream.** Qubes 4.3 ships
   `qubes-pdf-converter-2.2.1`, which is tag `v2.2.1` = `main` (`655ef2e`). The `main` patch is
   therefore also the 4.3 patch.
5. **Patches are in this directory, not in `/srv/qubes-lab/patches/`.** I did not want to
   overwrite shared files before the remaining review. Copy them after review.
6. **One behavior change to decide on:** an invalid `org.qubes-os.audio-domain-xid` PipeWire
   module property now makes the module fail to load, instead of silently using dom0.

## Claims from the input reports that the evidence does not support

- **QVC `ProtocolError` from `Port()` (lane 3, QVC-01 item 3):** not possible with the current
  `qubes-core-admin` `release4.3` (`16d5a73`). `Port()` does no validation, and device lookups
  never raise `KeyError`. Instead, any class name from the VM creates a new device collection in
  qubesd. The fix covers that case.
- **pdf-converter crash on non-UTF-8 metadata (PDF-04):** not reproduced with real `pdfinfo`
  (poppler 24.08 and 26.01 replace bad text with U+FFFD; see `logs/pdf-real-pdfinfo-probe.log`).
  `errors="replace"` is purely defensive. The "Pages:" crashes, both the inline and the
  multiline form, **are** reproduced with real `pdfinfo`.
- **pdf-converter server batch-cancel bug:** the bug is real, but in normal scheduling the queue
  is always empty when that error path runs. The test builds that state directly.

## Results by repository

The "before" column is the new test run against the parent commit's code. The "after" column is
the same test run against the fix. Logs are in `logs/`.

### 1. qubes-app-linux-pdf-converter — `main` (= 4.3) — 5 commits — `patches/qubes-app-linux-pdf-converter.patch`

| Commit | What it fixes, in plain English | Before | After |
|---|---|---|---|
| `8784e5a` | A compromised DisposableVM could answer a password-protected PDF with "video" and get an **unencrypted** `.trusted.ogv` saved next to the original. Video output is now refused when a password is set. | the `.ogv` is written, the original is archived | job fails, nothing written |
| `10f9d58` | A password containing a line break broke the request sent to the DisposableVM. Such passwords are now refused (CLI and GUI prompt). | accepted | refused (exit 2) |
| `c8057ea` | When setup failed, one of its two tasks kept running in the background. Both are now cancelled. | task left running | cancelled |
| `4a4d4f4` | The server's error path called `.cancel()` on the wrong object (`AttributeError`). | AttributeError | correct error, task cancelled |
| `89ca86b` | A PDF whose title contains "Pages:", or a title with a line break followed by "Pages: …", could not be converted. | ValueError (**real pdfinfo**, Fedora 41 and 44) | 3 pages |

- Tests: 95 before the series, 111 after, on Fedora 41 (Python 3.13) and Fedora 44 (Python 3.14)
  as non-root, with both pytest and upstream's `unittest discover`.
- On the host, which has no `pdfinfo`, 109 pass and the 2 real-pdfinfo tests are skipped.
- pylint 10.00/10.
- The reviewed `34a9ee4` fails both new multiline tests (`pdf-prepost-v2.log`).
- Logs: `pdf-prepost-v2.log`, `pdf-full-suite-v2.log`, `pdf-real-pdfinfo-multiline-probe.log`,
  `pdf-c071ef1-412-page-regression-demo.log`.
- Not done (from the report): the total output limit (PDF-02, see above), the `qpdf` dependency
  and the password in `argv`, `/tmp` staging, the concurrency limit, the GNOME script, the global
  `CLIENT_VM_CMD` change, same-name outputs, and `EXDEV` in `_archive`.

### 2. qubes-linux-utils `imgconverter` — `main` and `release4.3` (identical code) — 3 commits each

Patches: `patches/qubes-linux-utils.patch` and `patches/qubes-linux-utils-release4.3.patch`.

| Commit (main / r4.3) | What it fixes | Before | After |
|---|---|---|---|
| `657acab` / `0d00dd8` | A real file such as `Screenshot_..._14:30:00.png` could not be converted: the name was split at the colon, and part of the local folder path was sent to the DisposableVM as the "file type". | sent `/tmp/…/Screenshot_2026-12-03_14:-`, failed | sends `-`, converts |
| `d820702` / `05c3260` | The `TYPE:` prefix was not checked, so a line break added extra lines to the request. Only `[A-Za-z0-9+-]+` is allowed now (`re.fullmatch`, because `$` would accept a trailing newline). | sent `bad\ntype:-` | nothing sent, error |
| `a1914b3` / `6bfaf7a` | `load_from_file()` returned an empty image for names starting with `-` or `+` (real `gm` error). `Path` and `bytes` names keep working. | size `()` | correct image |

- Tests: 14 before, 22 after. All pass on both branches, on the host (gm 1.3.42) and on Fedora
  41/44 (gm 1.3.45).
- The reviewed `b52946c` errors on `Path('icon.png')` (`img-prepost-v2.log`).
- The only dom0 caller passes absolute paths, so the `load_from_file()` issue is robustness only.
- Logs: `img-prepost-v2.log`, `img-full-suite-v2.log`, `imgconv-gm-*.log`.

### 3. qubes-app-linux-split-ssh — `main` — 5 commits — `patches/qubes-app-linux-split-ssh.patch`

These are end-to-end tests with the real `start-agent` and `qubes.SshAgent`, real `ssh-agent`,
`ssh-add`, `ssh-keygen -Y sign/verify`, and real `ssh`/`sshd`. They ran with OpenSSH 9.9p1
(Fedora 41) and 10.2p1 (Fedora 44). qrexec is replaced by `socat EXEC` (one service run per
connection).

Before the fixes, a client could do all of the following:

- add its own key to the vault's agent
- delete all keys (`ssh-add -D`)
- lock the agent with its own password (`ssh-add -x`)
- make the vault's `ssh-pkcs11-helper` load a library from `/usr/lib64` (`ssh-add -s`). Its
  constructor ran inside the vault.

The PKCS#11 test is lab-assisted: the test harness installed the library, and it exports
`C_GetFunctionList`, which OpenSSH 9.3p2+ requires. This shows the client chooses which
*installed* library is loaded. It does not show that a client can plant a library.

| Commit | What it fixes | Before → after |
|---|---|---|
| `cda51bc` | `ssh-agent -P ""`: no PKCS#11/FIDO provider libraries, even from inside the vault. **PKCS#11 smartcards in the vault stop working.** FIDO keys using the built-in `internal` provider skip this check (verified in the OpenSSH 9.9p1/10.2p1 source; not tested, no token). | library loaded → refused |
| `fc7ed2e` | The key directory is created as the user (`runuser … mkdir`) instead of root `install -d -o`. | root followed the user's symlink and changed a root-owned dir to `user:user 0700`; `~/.ssh` was created root-owned → unchanged / user-owned |
| `be732f6` | New `src/ssh-agent-filter` (Python 3): forwards only messages 11 and 13; everything else gets `SSH_AGENT_FAILURE`; at most 256 KiB per message. Packaging updated (`python3` dependency). | add / delete-all / lock succeed → all refused, vault key intact |
| `886d4b1` | Also forwards `session-bind@openssh.com` (see "Where I did not follow the request", item 3). | `ssh-add -h` keys unusable → work and are enforced as before |
| `f90109e` | Connection errors (client closed early, agent socket missing) give a one-line message instead of a traceback. | traceback → `split-SSH: [Errno 32] Broken pipe`, exit 1 in both cases |

- With the final tree, all 70 e2e and raw-protocol checks pass on both OpenSSH versions. The
  raw-protocol checks cover every other message type, look-alike or truncated extension names,
  oversized, zero-length and truncated messages, and several requests sent at once.
- Real `ssh` logins behave exactly as with the original socat: compare
  `split-ssh-e2e-final-v2.log` with the unpatched runs in `split-ssh-real-ssh-login.log`.
- Logs: `split-ssh-e2e-final-v2.log`, `split-ssh-filter-errors-prepost.log`,
  `split-ssh-e2e-matrix.txt` (each first-round commit × each OpenSSH version),
  `split-ssh-keydir-prepost.log`, `split-ssh-real-ssh-login.log`.
- `sh -n` and `shellcheck` are clean.

### 4. qubes-video-companion — `main` — 7 commits — `patches/qubes-video-companion.patch`

The dom0-extension tests run against the real `qubes-core-admin` and `qubes-core-qrexec`
`release4.3` code, with a fake VM whose device lookups behave like qubesd's.

| Commit | What it fixes | Before | After |
|---|---|---|---|
| `73c599a` | Auto-attach on qube start called a method that does not exist. | AttributeError | works |
| `1e33c69` | The VM-supplied `parent` value is now accepted only as `usb:<id>`, the only form the sender writes. | ValueError (no colon); **RecursionError** for `webcam:dev-video0`; any class name accepted | ignored, "Camera"/"unknown" |
| `6f1fd48` | A non-ASCII format entry is now skipped. | UnicodeDecodeError | skipped with warning |
| `12f394c` | `device-get` checks the port ID and looks it up with a trailing `/`. `""`, `dev-video0/formats`, and prefixes such as `dev` or `dev-video1` (when `dev-video10` exists) returned fake devices. | fake device | none |
| `148fc82` | The sender exits on a port ID other than `dev-video0`. Before, it streamed anyway, and dom0 could not detach it. | continued | exit 1 |
| `df393c5` | The receiver reads the 6-byte header in a loop. | split read failed | works |
| `01c0abf` | The receiver refuses a width, height or fps of 0. Odd sizes stay allowed. | accepted | refused |

- New unit tests: 22, all passing. Before/after results are in `qvc-prepost.log` (first round)
  and `qvc-prepost-v2.log` (revised commits, plus the reviewed commits failing the new tests).
- The RecursionError is shown in `qvc-self-parent-recursion-demo.log`.
- pylint 10.00/10 on the changed sender and receiver files.
- **Not tested:** whether these exceptions affect live qubesd or `qvm-device`.
- `release4.3` was not patched (not requested). The dom0 extension and `webcam.py` are identical
  there; `receiver.py` differs slightly.

### 5. qubes-gui-agent-linux `pipewire/qubes-pw-module.c` — `main` and `release4.3` — 9 commits each (unchanged; review: all pass)

Patches: `patches/qubes-gui-agent-linux.patch` and `patches/qubes-gui-agent-linux-release4.3.patch`.
On `release4.3`, one conflict was resolved by hand: that branch has no `main_thread_event`.

Commit 1 adds `pipewire/tests/`, a test harness that builds the module source with ASan and
UBSan. PipeWire's real main loop, data loop and context are used. The calls that need a daemon
are replaced (`-Wl,--wrap`), and libvchan and libqubesdb are fake. The QubesDB fake copies the
real library's watch-event handling (`qubes-core-qubesdb` v4.3.3). Run it with
`make -C pipewire/tests check`.

| Commit (main / r4.3) | Fix | Before | After |
|---|---|---|---|
| `73c494b` / `328fd9b` | `parse_number()` accepted `""`, `" 5"`, `"+5"`. `""` meant domain 0. | accepted | -EINVAL |
| `20025ad` / `e3aacf7` | Parse errors were returned as `-errno` (= 0, which means dom0). | `"12abc"` gave domain 0 | -EINVAL |
| `be5a8a2` / `a85e190` | The `org.qubes-os.audio-domain-xid` property was ignored, so vchans were created for **domain 0**. | `libvchan_server_init(0)` | `(5)` |
| `ad1ce60` / `4f55d63` | `(res = add_qdb_cb() != 0)` returned +1 on failure. | 1 | -EIO |
| `bbb52cc` / `2e3a3ff` | QubesDB watch left in the loop after the module was freed. | **ASan heap-use-after-free** in `qdb_cb` (after unload and after failed init) | clean |
| `adf221e` / `426c475` | Watch events piled up in libqubesdb's list, one per event. | list length 5 after 5 events | 0 |
| `e171157` / `e2893bf` | The playback buffer was not returned when the vchan failed. | lost | requeued |
| `6cd8a90` / `ee1145c` | Playback chunk is now validated: data pointer, `offset`/`size` against `maxsize`. | **ASan heap-buffer-overflow READ of 8192** from a 4096-byte buffer; abort on offset ≠ 0; UBSan NULL | clamped / skipped |

- Every fix fails before and passes after on Fedora 41 (GCC 14, PipeWire 1.2.8) and Fedora 44
  (GCC 16, PipeWire 1.6.12), on both branches (`pw-prepost.log`, `pw-prepost-release4.3.log`).
  Key stack frames are in `pw-prefix-sanitizer-excerpts.log`.
- Re-run in this round: 17 tests × 2 branches × 2 Fedora releases = 68/68 passing
  (`pw-full-suite-v2.log`).
- The real `qubes-pw-module.so` builds with the upstream Makefile (`-Wall -Wextra -Werror`) plus
  `-fsanitize=address,undefined`: exit 0, no warnings, for baseline and patched code on both
  branches and both Fedora releases (`pw-module-so-build.log`).
- These are unit-level results. I did not show that a local PipeWire client can produce an
  oversized chunk, and I did not test vchans to dom0 on real Xen.
- Not done (from the report): PW-04, PW-05, `add_stream()` ordering, and
  `pw_properties_update_string()` error codes.

## How to re-run

The containers are `localhost/bcpw-fc41:latest` and `localhost/bcpw-fc44:latest`, built from
`containers/Containerfile.*` on top of `frontiers-fc4x-rust`. To re-run each commit's tests
against the code before and after the fix:

```
bash stage/prepost.sh <repo> <commit> <test-file> -- <test command>
```

Prefix it with `IMAGE=localhost/bcpw-fc44:latest` to run inside the container. Examples are
the commands at the top of each log.

To re-run the end-to-end tests:

- Split SSH: `podman run --rm --network=none -v <tree>:/src:ro -v $PWD/stage:/stage:ro localhost/bcpw-fc44:latest bash /stage/test-split-ssh-e2e.sh /src`
- The `ssh`/`sshd` login test needs network access, because it installs `openssh-server`.
- Filter error handling: `python3 stage/test-ssh-agent-filter-errors.py <ssh-agent-filter>`
  (needs `ssh-agent`).

## Directory contents

- `src/`: fresh upstream clones with branches `fix/security-hardening`, plus
  `*-release4.3` worktrees on `fix/security-hardening-release4.3`, and the
  `review/gemini-reviewed*` backup branches. `qubes-core-admin` and `qubes-core-qrexec`
  (`release4.3`) are used read-only by the QVC tests.
- `patches/`: the 7 `git format-patch` series (41 commits).
- `logs/`: all evidence referenced above, including `range-diff-*.txt`.
- `stage/`: the edit scripts, test scripts and commit messages used to build each commit.
  Scripts named `*2.py` are the revised versions.
- `tests/pdfprobe/`: the PDFs used for the real-pdfinfo probes.
- `containers/`, `venv/` (pylint).
