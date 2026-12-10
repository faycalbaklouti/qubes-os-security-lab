# Final Round-5 Delta Sign-Off Review — `lane-e3-round5` (Mirage Firewall & QubesOS-Contrib)

**Bottom line (`10/10 PASS` — Full Round-5 Sign-Off):** `lane-e3-round5` cleanly integrates the Round-5 OpenVPN 2.6 profile-filter hardening in `qubes-tunnel.patch` and Fedora-scoped commit message wording in `qubes-remote-desktop.patch` (code diff unchanged from Round-4), preserves the other **8 patch files** byte-for-byte from Round-4, passes read-only `git apply --check --whitespace=error` across all `10/10` repositories at exact `upstream-refs-2026-12-09-204repos.json` SHAs, passes `sha256sum -c --strict` on both `patches/SHA256SUMS.txt` (`10/10` OK) and root `SHA256SUMS.txt` (`105/105` OK, `FAIL=0`), verifies all 20 `pre-fix`/`post-fix` logs (`exit=1 -> exit=0`) with uniform headers, and contains zero secrets, IPs, hostnames, instance IDs, model names, or `/srv/qubes-lab` paths across `SUMMARY.md`, `WITHDRAWN_E3.md`, `patches/*`, and `logs/*`.

---

## 1. Final Per-Patch Verdict Table (`10 PASS`, `0 NEEDS_FIX`)

| # | Patch File (`SHA-256` prefix) | Upstream Base (`upstream-refs-2026-12-09-204repos.json`) | Placement & Severity | R4 -> R5 Delta & `git apply --check` | Pre/Post Verification Logs & `SHA256SUMS.txt` | Final Verdict |
|---:|---|---|---|---|---|---|
| 1 | `qubes-mirage-firewall.patch` (`22225766a410...`) | `1c582c82f6da3516e430b543b884df1d60598baa` | `02-outside-threat-model-worth-fixing/` (`MEDIUM`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** all 4 steps & 22/22 OCaml scenarios (`12 failed / exit=1` -> `all pass / exit=0`), checksums match | **`PASS`** |
| 2 | `qubes-app-split-git.patch` (`fe761ba1fd0a...`) | `12fd1451d5270a25bedafd1e7edff749fb1c796c` | `02-outside-threat-model-worth-fixing/` (`MEDIUM`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** all 4 steps (`24 failed / exit=1` -> `39/39 pass / exit=0`), clean `under-test` labels, zero path leaks | **`PASS`** |
| 3 | `qubes-tunnel.patch` (`15fbe0613c3e...`) | `30854921e7d44b871a92f2c17bc90616a7a47956` | `02-outside-threat-model-worth-fixing/` (`MEDIUM`) | Updated OpenVPN filter hardening; clean `--whitespace=error`, `sh -n`/`bash -n`/`shellcheck -S warning` clean | **OK:** all 3 stages run pre/post (`exit=1 -> exit=0`), proving root execution pre-fix vs blocked/stripped post-fix while keeping ordinary directives | **`PASS`** |
| 4 | `qubes-core-admin-addon-bridge-device.patch` (`db7e7f56b0d0...`) | `81eac87b53eb1d0750ae8fad3bf82a70a05f3a47` | `02-outside-threat-model-worth-fixing/` (`LOW`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** pre-fix spin-freeze/option/MAC bugs (`exit=1`) -> post-fix R4.1, R4.2, and clean `git archive` `v4.3.53` (`exit=0`) | **`PASS`** |
| 5 | `qubes-desktop-linux-i3-gaps.patch` (`ad7474a08a4c...`) | `96782d77aada352eb4c83668ffd6fb7ad3c2ad8b` | `02-outside-threat-model-worth-fixing/` (`LOW`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** `Xvfb`+ASan/`libxcb` custom label `#F5F5F5` (`exit=1`) -> `#BD2727` + Fedora 41 `rpmbuild -bb` (`exit=0`), byte-identical to R4 | **`PASS`** |
| 6 | `qubes-remote-desktop.patch` (`a27fcda43270...`) | `33777db8ca23769e68007d992ed92bd545ededd9` | `02-outside-threat-model-worth-fixing/` (`LOW`) | Commit message scoped to Fedora qubes; code diff from `diff --git` onward byte-identical to R4; clean `--whitespace=error` | **OK:** Fedora 41 `0.0.0.0:5900/5901` & missing Debian `x0vncserver` dep (`exit=1`) -> loopback-only & dep present (`exit=0`) | **`PASS`** |
| 7 | `qubes-qmenu.patch` (`4296cb34a63b...`) | `34afaa3527fe9fc757eee52b50ed4be92b67548f` | `02-outside-threat-model-worth-fixing/` (`LOW`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** clean `git archive` base `/pre` vs `/post` comparison + `Xvfb` `setxkbmap` (`exit=1 -> exit=0`) | **`PASS`** |
| 8 | `qubes-qvm-screenshot-tool.patch` (`2b38aedcbbbe...`) | `67c5c2fb59476b410484734b01b723332cd20ed6` | `02-outside-threat-model-worth-fixing/` (`LOW`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** pre-fix fails without `display` and on `debian-12.1` (`exit=1`) -> post-fix passes and blocks `--vm --all` (`exit=0`) | **`PASS`** |
| 9 | `qubes-app-split-browser.patch` (`263130f4b168...`) | `3bf9c085c87d00513ada798bb54d894cf2250393` | `02-outside-threat-model-worth-fixing/` (`LOW`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** pre-fix `mawk` syntax error, missing `gawk` dep, `UnboundLocalError` (`exit=1`) -> post-fix all 3 pass (`exit=0`) | **`PASS`** |
| 10 | `securedrop-workstation-keyring.patch` (`14c7dbff289d...`) | `2652d2fc9b2999c8efebcff2c18707fe9f55f1b9` | `02-outside-threat-model-worth-fixing/` (`LOW`) | Byte-identical to R4; clean `--whitespace=error` | **OK:** pre-fix `prereqs` `exit=0`, `/tmp` file, `ada/slash-branch` fail, vacuous CI (`exit=1`) -> post-fix all 4 pass (`exit=0`) | **`PASS`** |

*(Withdrawn 11th candidate `qubes-core-agent-linux-addon-bridge-device.patch` remains absent from `patches/` and retracted in `WITHDRAWN_E3.md`.)*

---

## 2. Round-5 Delta Verification Details

1. **Updated Patches (`qubes-tunnel.patch` & `qubes-remote-desktop.patch`) and 8 Unchanged Patches (`PASS`):**
   - Verified `8/10` `.patch` files in `lane-e3-round5/patches/` are byte-for-byte identical to `lane-e3-round4/patches/`.
   - **`qubes-remote-desktop.patch` (`a27fcda43270...`):** Only the commit message changed (clarifying that Fedora VNC units lacked `-localhost` while Debian's wrapper already defaults to localhost and default Qubes in-qube firewall rules block external access unless opened). Every byte from `diff --git` onward (and post-apply git tree `a5136db50faf67af4e5c32347782ca33ff1a19e4`) is identical to Round-4.
   - **`qubes-tunnel.patch` (`15fbe0613c3e...`):**
     - Pipes `qtunnel.conf` through `LC_ALL=C tr -d '\000'` before `LC_ALL=C awk` so NUL bytes cannot hide directives past OpenVPN's 256-byte line buffer.
     - Normalizes quotes, backslashes, and leading `--` via `norm(w)`, unwraps `setenv opt <directive>` loops (`while (name == "setenv" && i + 2 <= n && norm(word[i + 1]) == "opt")`), and drops matches in `filter_opts` (which now includes `tls-crypt-v2-verify`, `dns-updown`, `pkcs11-providers`, and `engine`).
     - Restricts remaining `setenv` directives to the explicit OpenVPN/`qtunnel-connect` variable allowlist (`opt`, `tunnel_dns`, `CLIENT_CERT`, `FORWARD_COMPATIBLE`, `GENERIC_CONFIG`, `PUSH_PEER_INFO`, `REMOTE_RANDOM_HOSTNAME`, `SERVER_POLL_TIMEOUT`, `[IU]V_[A-Za-z0-9_]*`), blocking `setenv LD_PRELOAD` and uppercase `setenv OPT` variants.
     - Drops path-bearing `providers` lines (`name == "providers" && line ~ /\//`) while preserving named providers (`providers legacy default`), and explicitly documents in both the commit message and `SUMMARY.md` that the profile filter is best-effort and untrusted profiles still require manual review.
     - Syntax and lint verification on a fresh patched clone: `sh -n` + `bash -n` pass on `qtunnel-setup`, `tunnel-restrict-firewall`, and `20-qubes-tunnel.sh`; `bash -n` passes on `qtunnel-connect` (`#!/usr/bin/bash -p`); `shellcheck -S warning` reports **`0` warnings and `0` errors** across all 4 scripts.
   - All `10/10` patches pass read-only `git apply --check --whitespace=error` cleanly on `/srv/qubes-lab/repos/<repo>` at the exact `upstream-refs-2026-12-09-204repos.json` commits, plus `git am --whitespace=error` and `git diff --check` (`logs/00-git-am-verify.log`, `exit=0`).

2. **Manifests, Pre/Post Logs & Test Harness Refinements (`PASS`):**
   - `patches/SHA256SUMS.txt`: **`10/10` OK** (`sha256sum -c --strict`, `FAIL=0`).
   - Root `SHA256SUMS.txt`: **`105/105` OK** (`sha256sum -c --strict`, `FAIL=0`, exact `105`-file complete coverage of all non-`work/` files including the new `tests/tunnel_lab/hook-strip-probe.sh`, zero hidden scratch directories).
   - All `20` `pre-fix`/`post-fix` logs carry uniform `run_pre_post.sh` headers and exit cleanly (`10/10` `pre-fix.log` `# exit status: 1` -> `10/10` `post-fix.log` `# exit status: 0`):
     - `logs/qubes-tunnel-{pre,post}-fix.log` (`393` lines -> `410` lines) now redacts the build host kernel string (`<host-kernel>`) and runs `hook-strip-probe.sh` against real OpenVPN 2.6.20, demonstrating `EXECUTED AS ROOT` on `setenv opt route-up`, `setenv LD_PRELOAD`, `providers`, and `pkcs11-providers` pre-fix versus `STRIPPED` / `blocked` post-fix while keeping all 5 ordinary directives (`client`, `remote`, `setenv opt block-outside-dns`, `setenv CLIENT_CERT 0`, `providers legacy default`).
     - `logs/qubes-core-admin-addon-bridge-device-post-fix.log` verifies R4.3 against a clean `git archive` export of `qubes-core-admin v4.3.53` (`16d5a7333423497c0dcfd4ced50a69e958b0743b`).
     - `logs/qubes-qmenu-{pre,post}-fix.log` mounts a clean `git archive` of upstream base `34afaa3527fe` at `/pre` so pre/post rows accurately contrast base vs tree-under-test behavior.

3. **Secrets, Host/IP, Model-Name, and Lab-Path Hygiene Scan (`PASS`):**
   - Scanned all `34` publication-facing files (`SUMMARY.md`, `WITHDRAWN_E3.md`, `patches/*`, `logs/*`): **`0` hits** for secrets, private keys, API tokens, public/private IPs, hostnames, instance IDs, lab VM names, AI model names, internal audit IDs, or `/srv/qubes-lab` paths.
