# Independent Round-3 Sign-Off Review — Expansion Lane E4 (`lane-e4-round3`)

- **Reviewer:** `gemini/gemini-4-carbon` (independent opposite-family Round-3 adversarial verifier)
- **Date:** 2026-12-09 (UTC)
- **Reviewed Deliverable Directory:** `/srv/qubes-lab/runs/expansion-20261209/lane-e4-round3/` (`SUMMARY.md`, `SHA256SUMS.txt`, `patches/SHA256SUMS.txt`, `patches/*.patch`, `tests/*`, `logs/*`)
- **Cross-Checked Round-2 Baseline Reviews:**
  - `/srv/qubes-lab/runs/expansion-20261209/verify-fable-e4-r2/review.md` (including `combined/*.patch` and `fixups/SUMMARY.remediation-text.r2-fixup.diff`)
  - `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e4-r2/review.md`
- **Isolated Verification Workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-e4-r3/` (`logs/00-*.log` .. `logs/04-*.log`; `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, `dom0`, and all Round-2 directories untouched; all clones created exclusively with `git clone --no-hardlinks`)
- **Final Round-3 Sign-Off Verdict:** **`12 / 12 PASS` (`SUMMARY.md` `PASS`, `SHA256SUMS.txt` `PASS`, `0` QSBs, `12 / 12` in `02-outside-threat-model-worth-fixing/`)**

---

## 1. Round-3 `12 / 12` Sign-Off Ledger

| # | Patch (`patches/<repo>.patch`) | Base `origin/HEAD` | Post-`git am` Tree | SHA-256 (`patches/SHA256SUMS.txt`) | R2 -> R3 Status | `git am --whitespace=error` | Round-3 Verification Evidence | Round-3 Verdict |
|---:|---|---|---|---|---|---|---|---|
| 1 | `qubes-builder-archlinux.patch` | `02f6d3b47785` | `67006cee5e11` | `21ad1ad2d84b8da1...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed; all 5 end-user remediation additions verified in `SUMMARY.md` | **`PASS`** |
| 2 | `qubes-builderv2.patch` | `12fc331b832e` | `8275a5be315b` | `7873d7fbf616add2...` | **Updated (R3, +11/-1)** | Clean (`1` commit) | `9/9` hostile trees -> `0/9` (`git` 2.43.0 & 2.54.0), `core.worktree` host-file leak `True -> False`, foreign-owner `safe.directory` preserved, `black -l 80` (`63/63`), `mypy` (`0` errors in touched files; identical `5` container-stub lines as upstream), `shellcheck` (`64` scripts, `0` warnings), `16 -> 26` pre/post `pytest`, FC42 11-file upstream `pytest` parity (`316` pass, `6` skip, same `12` executor-dependent failures) | **`PASS`** |
| 3 | `qubes-virtgpu-host.patch` | `b81683f9b12d` | `00ef4d93b5ca` | `98b7344ebf2a1c9b...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 4 | `qubes-gui-rust.patch` | `d5fa72c40e6e` | `8af184189317` | `7edbfe3791e01d62...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 5 | `qubes-builderv2-github.patch` | `4d5630ed3c3c` | `3a1c95b22d71` | `7895067109f0b4a3...` | **Updated (R3, +4/-0)** | Clean (`1` commit) | `4/4` hostile vectors -> `0/4` (`get_current_commit()` & `get_package_changes()`) and `G1..G4` `3/4 -> 1/4 -> 0/4`, `21`-case multi-distro `Upload-component`, `35`-case Flask auth parity (`0` HTTP 500s), `black -l 80` (`20/20`), `mypy` (`0` issues), `shellcheck` parity, `11 -> 14` pre/post `pytest`, FC42 7-file upstream `pytest` parity (`30` pass, same `6` failed + `13` service-dependent errors) | **`PASS`** |
| 6 | `qvm-create-windows-qube.patch` | `c8a9cb09e93a` | `381a85d99616` | `0c45c170acc06744...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 7 | `qubes-core-vchan-socket.patch` | `e1da6dacf190` | `3e2a04041448` | `9caeccd1d05e300b...` | **Updated (R3, +3/-2)** | Clean (`1` commit) | GCC 13.3.0 & Clang 18.1.3 `-Wall -Wextra -Werror -fsanitize=address,undefined`: `14/14` peer-close & bidirectional unread-bytes scenarios (`K in {0, 8}`, `N` up to `100,000` B, `0` lost bytes, `0.01–0.04 ms` idle CPU), `17`B/`1`B partial reads (`8,192` B & `20,000` B) + client-side unread close, `7/7` `vchan` + `4/4` `vchan-simple` (LSan) + `node`/`node-select`, & `22` upstream Python tests (`21` pass, `1` skipped) | **`PASS`** |
| 8 | `qubes-pecheck.patch` | `fce643c01882` | `696ed1b47757` | `e87520b5ad30ad7a...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R1 & R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 9 | `qubes-linux-template-builder.patch` | `44e9d8f979ec` | `a90de7a080de` | `c02bfdf0238306f3...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 10 | `qubes-python-hid.patch` | `d4a75b0bd3ba` | `d7519a2494de` | `d9eeb37036839069...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 11 | `panic_report.patch` | `057d15f51beb` | `01e28b1febb3` | `dc7be43015834a2d...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R1 & R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |
| 12 | `qubes-mgmt-salt-base-overrides.patch` | `ac7827c6e5f6` | `333cae191625` | `46d6e032d180f443...` | Byte-identical (`cmp -s`) | Clean (`1` commit) | Unanimous R1 & R2 dual-`PASS`; byte-identity, live GitHub `HEAD` match, & fresh `--no-hardlinks` `git am` confirmed | **`PASS`** |

---

## 2. Manifest Integrity, Upstream Freshness, Byte-Identity & Header Hygiene (`logs/00-*.log`, `logs/01-*.log`)

1. **Upstream `origin/HEAD` Freshness (`logs/00-live-github-head-check.log`):** Live `git ls-remote` against GitHub on `2026-12-09` confirmed all `12 / 12` base commit SHAs equal upstream's current default-branch `HEAD`.
2. **`sha256sum -c --strict patches/SHA256SUMS.txt`:** **PASS (`12 / 12` `OK`)** — all 12 patches in `lane-e4-round3/patches/` match `patches/SHA256SUMS.txt`.
3. **Root `sha256sum -c --strict SHA256SUMS.txt`:** **PASS (`65 / 65` `OK`)** — every file in `lane-e4-round3/` (`SUMMARY.md`, `patches/SHA256SUMS.txt`, 12 patches, 28 logs, and 23 test scripts/sources) matches the root manifest under `--strict`.
4. **`cmp -s` Byte-Identity of the 9 Unanimous Round-2 Dual-`PASS` Patches:** **PASS (`9 / 9`)** — `cmp -s` against `lane-e4-round2/patches/` returned `rc=0` for `qubes-builder-archlinux.patch`, `qvm-create-windows-qube.patch`, `qubes-virtgpu-host.patch`, `qubes-gui-rust.patch`, `qubes-pecheck.patch`, `qubes-linux-template-builder.patch`, `qubes-python-hid.patch`, `panic_report.patch`, and `qubes-mgmt-salt-base-overrides.patch`.
5. **Header, Trailer & `git am --whitespace=error` Verification (`12 / 12`):** Every patch applies cleanly (`rc=0`) onto a fresh `git clone --no-hardlinks` clone of `origin/HEAD` with `1` commit, empty `git diff --check`, `From: faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, and a single `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` trailer (zero reviewer author headers or extra trailers). Post-`git am` tree IDs (`git rev-parse HEAD^{tree}`) match `8275a5be315b` (`qubes-builderv2`), `3a1c95b22d71` (`qubes-builderv2-github`), and `3e2a04041448` (`qubes-core-vchan-socket`).
6. **Read-Only Preservation & Hygiene:** `sha256sum -c --strict` confirmed `lane-e4-round2/SHA256SUMS.txt` (`62 / 62`) and `verify-fable-e4-r2/SHA256SUMS.txt` (`9 / 9`) remain untouched; `/srv/qubes-lab/repos/`, `/srv/qubes-lab/tracker/`, and `dom0` were not touched; and zero host IP addresses, cloud instance identifiers, or secrets appear anywhere in `lane-e4-round3/` or `verify-carbon-e4-r3/`.

---

## 3. Independent Adversarial Verification of the 3 Updated Round-3 Patches

### 3.1 `qubes-core-vchan-socket.patch` — Verdict: **`PASS`** (`logs/02-vchan-r3-gcc-clang-and-python.log`)

- **Code Audit of the 5-Line Bidirectional Unread-Bytes Fix (`vchan/socket.c`):**
  - When a peer closes an `AF_UNIX` stream socket while unread bytes written by us still sit in the peer's receive queue (`K > 0`), Linux marks our socket with `ECONNRESET` and `poll()` sets `POLLERR` alongside `POLLHUP` (and `POLLIN` while queued data from the peer remains).
  - In Round 2, `if (fds[0].revents & (POLLERR | POLLNVAL)) done = 1;` terminated `comm_loop()` after reading only the first `4,096`-byte ring chunk, losing `95,904` of `100,000` queued bytes.
  - In Round 3 (`tree 3e2a04041448`), `done = 1` is triggered immediately only on `POLLNVAL`, while `POLLERR` is routed with `POLLHUP` into `else if ((fds[0].revents & (POLLHUP | POLLERR)) && !(fds[0].revents & POLLIN))`:
    1. While `POLLIN` was requested and returned (`ring_available > 0` and queued bytes remain), `comm_loop()` reads into `read_ring` and does not enter the `else if`.
    2. Once `read_ring` fills (`ring_available == 0`), the next iteration polls once with `fds[0].events = 0`, receives `POLLHUP | POLLERR` without `POLLIN`, and probes `recv(socket_fd, &peek, 1, MSG_PEEK | MSG_DONTWAIT)`:
       - If `0` bytes remain in the kernel socket (`N = 4,096`), `recv()` returns `0` (`K = 0`) or `-1 / ECONNRESET` (`K > 0`), setting `done = 1` and reporting `VCHAN_DISCONNECTED` immediately before the application reads while keeping all `4,096` bytes intact in `read_ring`.
       - If `>= 1` byte remains in the kernel socket (`N > 4,096`), `recv()` peeks 1 byte (`p == 1`), sets `peer_hup_with_unread = 1`, and subsequent iterations set `fds[0].fd = -1` whenever `fds[0].events == 0`, sleeping on `user_event_pipe` at `< 0.05 ms` CPU until `libvchan_read()` frees ring space.
- **Compiler, Sanitizer & Functional Matrix (`GCC 13.3.0` and `Clang 18.1.3` `-Wall -Wextra -Werror -fsanitize=address,undefined`):**
  - **14-Scenario Peer-Close Matrix (`K in {0, 8}` x `N in {0, 1, 4095, 4096, 4097, 16384, 100000}`):**
    - Upstream (`pre`, GCC without `-Werror`): `8 / 14` failed (`~300.0 ms` CPU busy-spin during `300 ms` idle whenever `N >= 4,096`).
    - Round 2 (`r2`, GCC `-Werror`): `3 / 14` failed (`K = 8` with `N = 4,097`, `16,384`, `100,000` lost `1`, `12,288`, and `95,904` bytes respectively).
    - **Round 3 (`r3`, GCC `-Werror` ASan+UBSan):** **`14 / 14 PASS`** (`0` lost bytes, `0` corrupted bytes, `0.01–0.04 ms` idle CPU across `300 ms` sleep, immediate disconnect seen before reading for `N <= 4,096` and clean disconnect after reading for `N > 4,096`).
    - **Round 3 (`r3`, Clang `-Werror` ASan+UBSan):** **`14 / 14 PASS`** (`0` lost bytes, `0` corrupted bytes, `0.01–0.02 ms` idle CPU).
  - **Additional Adversarial C Probes (`GCC` + `Clang` `-Wall -Wextra -Werror -fsanitize=address,undefined`):**
    - Exact `2x` ring multiple (`N = 8,192`, `K = 8`) drained in alternating `17`-byte and `1`-byte partial reads after `200 ms` idle: **`PASS`** (`0.01–0.02 ms` idle CPU, `8,192 / 8,192` bytes verified).
    - Large multi-ring stream (`N = 20,000`, `K = 64`) drained in alternating `17`-byte and `1`-byte partial reads after `200 ms` idle: **`PASS`** (`0.01–0.03 ms` idle CPU, `20,000 / 20,000` bytes verified).
    - Client-side `libvchan_client_init()` receiving `20,000` bytes from a closing `AF_UNIX` server with `K = 32` unread bytes on the server: **`PASS`** (`0.02 ms` idle CPU, `20,000 / 20,000` bytes verified).
  - **Full Lane C Suite + 22 Upstream Python Tests:** `7 / 7` threaded `vchan` tests, `4 / 4` `vchan-simple` tests (with LSan), and `node` / `node-select` `argc` bounds checks passed on both `GCC` and `Clang`; upstream `python3 -m unittest discover` ran `22` tests (`21` passed, `1` skipped `'not possible in simple implementation'`, matching upstream).

### 3.2 `qubes-builderv2.patch` — Verdict: **`PASS`** (`logs/03-builderv2-r3-full.log`)

- **Host-Side `git` Isolation & Regression Matrix (`git 2.43.0` on host and `git 2.54.0` in Fedora 42):**
  - **9-Hostile-Tree Command-Execution Matrix (`K1`, `K2`, `K2b`, `K3`, `K3h`, `K4`, `K4b`, `K5`, `K6`):**
    - Upstream (`pre`): `9 / 9` hostile trees executed an untrusted command on the host.
    - Round 2 (`r2`): `3 / 9` (`K3` empty `<source>/.git/` + bare-parent `<source>/config`; `K4` nested `sub/.git/` directory; `K4b` nested `sub/.git` `gitdir:` pointer file) still executed an untrusted command via `qb package diff`.
    - **Round 3 (`r3`, `tree 8275a5be315b`):** **`0 / 9` executed** on both `git 2.43.0` and `git 2.54.0` (`--git-dir <resolved_dir/.git> --work-tree <resolved_dir>` in `run_host_git()` closes `K3`, and `--ignore-submodules=all` on `status` and `diff` in `cli_package.py` closes `K4` and `K4b`).
  - **`core.worktree` Host-File Diff Leak Probe:** `leaked=True` on `pre` and `r2` -> **`leaked=False` on `r3`** (`--work-tree <resolved_dir>` overrides `core.worktree` in `.git/config`).
  - **Foreign-Owner `safe.directory = *` Regression Check (`git 2.54.0`, repository owned by `tester`, operator `root` with `safe.directory = *`):**
    - `pre`: `get_source_commit_hash()` -> `ok 8e7d6832cefe`, `get_version()` -> `ok 1.0`.
    - `r2`: **FAILED** (`Cannot determine source commit hash` / `Cannot determine version` because `GIT_CONFIG_GLOBAL=/dev/null` suppressed `safe.directory`).
    - **`r3`:** **`ok 8e7d6832cefe` and `ok 1.0`** (`--git-dir` bypasses git's implicit-discovery ownership refusal; as accurately documented, this also allows validated foreign-owned trees when `safe.directory` is unset).
- **Upstream CI Linters & `pytest` Parity (Fedora 42):**
  - `black -l 80 --check qubesbuilder`: **`PASS`** (`63` files unchanged).
  - `mypy qubesbuilder`: identical `5` container-stub lines in untouched `qubesbuilder/executors/container.py` before and after (`diff -u` empty); `mypy --follow-imports=silent` on all `4` touched Python files: **`Success: no issues found in 4 source files`**.
  - `shellcheck -x -e SC1117` (`64` shell scripts): **`PASS`** (`0` warnings).
  - Pre/post regression suite: `16` pre-fix `FAIL` -> `26` post-fix `PASS`.
  - Upstream `pytest` across all `11` upstream test files: **`316 passed, 12 failed, 6 skipped`** on both `pre` and `r3` with **`100%` identical** failing test IDs (`diff -u` empty; all 12 require a live container or Qubes executor).

### 3.3 `qubes-builderv2-github.patch` — Verdict: **`PASS`** (`logs/04-builderv2-github-r3-full.log`)

- **Host-Side `git` Isolation & Multi-Distribution `Upload-component` Matrix (Fedora 42, `git 2.54.0`):**
  - **Hostile `git` Matrices in `githubbuilder/notify_issues.py`:**
    - `G1..G4` (`NotifyIssueCli.get_current_commit()`): `3 / 4` executed on `pre` -> `1 / 4` (`G3` empty `.git/` + bare-parent `config` `gpg.program`) executed on `r2` -> **`0 / 4` executed on `r3`** (`tree 3a1c95b22d71`).
    - `V1..V4` (4 executing vectors across both `get_current_commit()` and `get_package_changes()`): **`4 / 4` executed on `pre` -> `2 / 4` (`V3`, `V4`) on `r2` -> `0 / 4` executed on `r3`**.
  - **`Upload-component` Multi-Distribution Parsing & Dispatch (`21` cases) + `16` Other Commands:** Comma-separated (`vm-trixie,vm-fc42`), space-separated (`vm-trixie vm-fc42 host-fc41`), and mixed (`vm-trixie,vm-fc42 host-fc41`) distribution lists pass through `utils/parse-command` and `github-command.py` `_run_dispatch` into `argparse` (`--distribution` list intact without overwrite), while `all,vm-trixie`, `all vm-trixie`, empty items, leading `-`, `.` in dist names, commas in non-distribution fields, and `..` in `Build-iso` are rejected cleanly.
  - **Flask Webhook Auth & Non-ASCII UTF-8 `hmac.compare_digest` Parity (`35` cases):** `100%` identical HTTP decisions between `pre` and `r3` (`diff -u` empty) with **`0` HTTP 500s**.
- **Upstream CI Linters & `pytest` Parity (Fedora 42):**
  - `black -l 80 --check .`: **`PASS`** (`20` files unchanged).
  - `mypy` (with `qubes-builderv2` on `PYTHONPATH`/`MYPYPATH`): **`Success: no issues found in 4 source files`**.
  - `shellcheck -x` (`6` shell scripts): **`100%` identical** to upstream (`diff -u` empty).
  - Pre/post regression suite: `11` pre-fix `FAIL` -> `14` post-fix `PASS`.
  - Upstream `pytest` across all `7` upstream test files: **`30 passed, 6 failed, 13 errors`** on both `pre` and `r3` with **`100%` identical** failing/erroring test IDs (`diff -u` empty; all 19 require external services).

---

## 4. `SUMMARY.md` Wording, Remediation Additions & Threat-Model Audit — Verdict: **`PASS`**

1. **Threat-Model Placement (`0` QSBs / `12` Non-QSB):** Placing **`0 / 12`** in `01-in-qubes-threat-model-qsb/` and **`12 / 12`** in `02-outside-threat-model-worth-fixing/` is exact; every non-security or hardening item is explicitly marked `"no security impact demonstrated"`, ArchLinux carries `"no remote compromise demonstrated"`, and `qubes-virtgpu-host` explicitly marks `SUBMIT_3D` `"partly fixed"`.
2. **All Round-2 `SUMMARY.md` Wording Corrections Verified Present:**
   - `verify-fable-e4-r2/fixups/SUMMARY.remediation-text.r2-fixup.diff` is applied cleanly (`--fuzz=0`): includes the R4.2 plain-KVM lab boot-mount observation (`ramfs` missing in `8 of 11` lab boots due to `/proc/xen` in `/etc/fstab` vs masked `proc-xen.mount`), non-hidden `chattr +i /etc/pacman.d/gnupg/private-keys-v1.d` followed by `lsattr -d` checking for `"i"`, benign `gpg: error reading key: No public key` explanation, running `pacman -Syu` before shutdown, repeating steps in template clones and StandaloneVMs, later-boot `archlinux-keyring` `"There is no secret key available to sign with"` explanation and 3-line ephemeral refresh commands, and both R4.3 and R4.2 signing key fingerprints.
   - Unexplained `"211/211"`, `"29/29"`, and `"22/22"` counts are removed and replaced with exact upstream `pytest` / `unittest` file-selection and parity counts (`316` pass / `6` skip / same `12` executor-dependent failures; `30` pass / same `6` failed + `13` service-dependent errors; `22` run: `21` pass, `1` skipped).
   - `Post-git am Tree` (`git rev-parse HEAD^{tree}`) replaces non-reproducible commit SHAs; `qubes-builder-archlinux` container vs real-`root` KVM evidence tiers, `qvm-create-windows-qube` sample-page vs live link check, `qubes-python-hid` mock-execution vs bundled-`hid.c`-compilation distinction, pre/post upstream-entry-point test counts, and the Round-1 `3` unpatched repositories note are all accurately stated.
