# EXP-U40-ver: Independent Adversarial Verification of Audit Lane EXP-U40

Date: 2026-12-14 UTC
Verifier lane: `EXP-U40-ver`
Finder lane audited: `EXP-U40` (`/srv/qubes-lab/runs/completion-20261212/EXP-U40/`)

## Model Attribution

- **Finder lane (`EXP-U40`)**: `anthropic/claude-opus-5-5` (1,422 of 1,422 assistant messages in `/srv/lanes/EXP-U40/out.jsonl`; zero fallback turns).
- **Verifier lane (`EXP-U40-ver`)**: `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; 100% of turns, zero refusals or fallbacks). Independent model family from the finder.
- **Submission / user-facing docs policy compliance**: Zero items queued for `JUDGE-QUEUE` (no confirmed security findings; non-security submissions are stopped per the 14 Dec decision). Because the verifier ran on a Gemini model, no user-facing `proof-for-publish/` text or submitted patch/prose was authored by this lane. Existing Opus-authored tracker notes in `EXP-U40/proof-for-publish/` are referenced below, with a **HOLD for non-Gemini revision** on `exp-u40-02-gnome-software-plugin` because its runtime Debian 13 hook-failure claim was refuted.

## Summary Verdicts

| Finding | Verdict | Evidence tier | Proposed kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| `EXP-U40-01`: Debian 13 `libqubes-pure0` rebuilds Unicode allow-list from ICU 76 (+640 Unicode 16 code points), breaking Debian 13 -> Fedora / Debian 12 `qvm-copy` | **confirmed** | Live nested Qubes OS 4.3.2 (`e2e1-lab2`, KSM on at L0) + Debian trixie 3-arm container build + upstream source (`qubes-linux-utils` `origin/main` `3272160c`, `origin/release4.3` `252cbdb`) | `[bug:low]` | tracker only (non-security, no user report) | `EXP-U40/proof-for-publish/exp-u40-01-debian13-file-name-allowlist/` (Opus-authored, verified by `EXP-U40-ver/logs/verify_134.log`, `logs/f01-enum-summary.json`, `logs/trixie-container-verify.log`) |
| `EXP-U40-02`: `qubes-gnome-software-plugin` not shipped in R4.3, Debian `Architecture: all` packaging defect, and claimed Debian 13 (GNOME Software 48.3) quit-on-close hook failure | **downgraded** (sub-claims 1 & 2 confirmed; sub-claim 3 **refuted**) | Live nested Qubes OS 4.3.2 (`e2e1-lab2`, KSM on at L0) instrumented + 3-arm A/B on mapped window + Debian trixie container build + `lintian` + R4.3 repo metadata + GNOME Software `48.3`/`50.4` & plugin `13c83e04` source | `[bug:low]` (packaging & R4.3 availability only) | tracker only (non-security, unreleased feature; **HOLD** existing EXP-U40 folder for non-Gemini rewrite to remove refuted hook claim) | `EXP-U40/proof-for-publish/exp-u40-02-gnome-software-plugin/` (**DO NOT PUBLISH AS-IS** — must drop refuted Debian 13 hook claim first; verifier evidence in `EXP-U40-ver/logs/verify_f02_live.log`, `logs/verify_f02_ab.log`, `logs/trixie-container-verify.log`, `logs/repo-and-dup-check.log`) |
| `EXP-U40-03`: `drop_unsolicited_na=1` (`network/80-qubes.conf`) installed only on Debian templates | **confirmed** | Live nested Qubes OS 4.3.2 (`e2e1-lab2`, KSM on at L0) + upstream source (`qubes-core-agent-linux` `origin/main` `573c5c05`, `origin/release4.3` `e1cf5585`, commits `20d9a0bb` and `cae4590a`) | `[bug:low]` | tracker only (non-security parity/hardening, no user report) | `EXP-U40/proof-for-publish/exp-u40-03-drop-unsolicited-na-debian-only/` (Opus-authored, verified by `EXP-U40-ver/logs/verify_134.log`) |
| `EXP-U40-04`: Invalid UTF-8 in one `.desktop` file raises `UnicodeDecodeError` in dom0 `qubesappmenus/receive.py` on VM-initiated `qubes.SyncAppMenus` | **confirmed** | Live nested Qubes OS 4.3.2 (`e2e1-lab2`, KSM on at L0) 3-arm A/B + traceback + dom0 pull comparison + security probe + upstream source (`qubes-desktop-linux-common` `origin/main` `992d022`) | `[bug:low]` | tracker only (non-security reliability, no user report) | `EXP-U40/proof-for-publish/exp-u40-04-appmenus-invalid-utf8/` (Opus-authored, verified by `EXP-U40-ver/logs/verify_134.log`) |

## Per-Finding Adversarial Analysis & Independent Verification

### `EXP-U40-01` — Confirmed (`[bug:low]`, non-security, tracker only)

- **Upstream source verification (`qubes-linux-utils` `origin/main` `3272160c`, `origin/release4.3` `252cbdb`, zero diff between them on these files):**
  - `rpm_spec/qubes-utils.spec.in` lines 102, 105, 107, 111 pass `NO_REBUILD_TABLE=1`.
  - `debian/rules` lines 13 and 17 run `make all LIBDIR=/usr/lib DEBIANBUILD=1` and `make install ...` without `NO_REBUILD_TABLE=1`; `debian/control` includes `libicu-dev`.
  - `qrexec-lib/Makefile` lines 34-40 rebuild `unicode-allowlist-table.c` via `./unicode-generator` whenever `NO_REBUILD_TABLE` is empty. `make clean` (line 54) does not delete `unicode-allowlist-table.c`.
- **Threat-model challenge (could the 640 extra Debian 13 code points be a security bug when Debian 13 is the receiver?):**
  - Set difference verified from both EXP-U40's JSON exports and our own live enumeration (`logs/f01-enum-summary.json`, `logs/verify_134.log`): `deb13 - fed44 = 640`, `fed44 - deb13 = 0`, `fed44 == deb12` (`115,608` code points).
  - All 640 extra code points are Unicode 16.0 letters/digits/ideographs allowed by Qubes's own `qrexec-lib/unicode-generator.c` filter: 2 Cyrillic TJE (`U+1C89`, `U+1C8A`), 6 Latin (`U+A7CB..U+A7CD`, `U+A7DA..U+A7DC`), 10 Outlined Digits (`U+1CCF0..U+1CCF9`), and 622 CJK Extension I ideographs (`U+2EBF0..U+2EE5D`). Zero BiDi controls, zero combining marks, zero format/control/whitespace/RTL characters (`U+202E` RLO and `U+200D` ZWJ remain rejected on both). Because `libqubes-pure` already permits the Cyrillic, Latin, Greek, digit, and CJK blocks, these 640 additions create no new security boundary break.
  - In the Debian 13 -> Fedora 44 direction, the receiver fails closed (`Forbidden character`, exit 84).
- **Independent live reproduction (`e2e1-lab2`, nested Qubes OS 4.3.2, KSM on at L0, dom0 `boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d`, `logs/verify_134.log`):**
  - `e2e-u40ver-deb` (`debian-13-xfce`, `libqubes-pure0 4.3.19+deb13u1`): `116,248` code points, `sha256=6fa793197c3b5fd5`.
  - `e2e-u40ver-fed` (`fedora-44-xfce`, `qubes-utils-libs-4.3.19-1.fc44`): `115,608` code points, `sha256=4fcb8e35acd28022`.
  - `qvm-copy-to-vm` Debian 13 -> Fedora 44: `u40v-plain.txt` copied (`rc=0`); `u40v-Ᲊ-tje.txt`, `u40v-𮯰-cjk.txt`, `u40v-𜳰-digit.txt` all failed with `copy_rc=84` (`Forbidden character in file or link target`). dom0 `qrexec-policy-daemon` journal confirmed Debian 13 called `qubes.Filecopy+` for all four.
  - `qvm-copy-to-vm` Fedora 44 -> Debian 13: all four succeeded (`copy_rc=0`); dom0 journal confirmed Fedora 44 switched to `qubes.Filecopy+allow-all-names` for the three Unicode 16 names.
- **Independent 3-arm container build (`docker.io/library/debian:trixie`, `libicu-dev 76.1-4`, `logs/trixie-container-verify.log`):**
  - Stock `origin/main`: rebuilt table -> `116,248` (`sha256=6fa793197c3b5fd5`, matches live Debian 13), `validator-test` PASS.
  - Patched with `EXP-U40/finding-01/patch/0001-debian-build-with-the-checked-in-unicode-allowlist.patch` (`NO_REBUILD_TABLE=1`): no table rebuild -> `115,608` (`sha256=4fcb8e35acd28022`, matches live Fedora 44), `validator-test` PASS.
  - Reverted: rebuilt table -> `116,248` (`sha256=6fa793197c3b5fd5`).

### `EXP-U40-02` — Downgraded (`[bug:low]` packaging/availability only; Debian 13 quit-on-close hook failure **REFUTED**)

- **Sub-claim 1 (not shipped in R4.3) — CONFIRMED (`logs/repo-and-dup-check.log`):**
  - Independently fetched live `Packages.gz` / HTML indices on 2026-12-14: zero `gnome-software` packages in `deb.qubes-os.org/r4.3/vm` (`trixie`, `trixie-testing`, `trixie-securitytesting`, `bookworm`, `bookworm-testing`, `bookworm-securitytesting`) and `yum.qubes-os.org/r4.3/{current,current-testing,security-testing}/vm/fc44`. Only `qubes-builderv2/example-configs/qubes-os-main.yml:159` lists `gnome-software-plugin`.
- **Sub-claim 2 (Debian packaging defects) — CONFIRMED (`logs/trixie-container-verify.log`):**
  - Built `QubesOS/qubes-gnome-software-plugin` `origin/main` (`13c83e04`) with `dpkg-buildpackage -b -uc -us` in Debian trixie: produced `qubes-gnome-software-plugin_1.0.0-1_all.deb` with `Architecture: all` and unversioned `Depends: gnome-software`, yet containing an unstripped x86-64 ELF binary `/usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so`. `lintian 2.122.0+deb13u1` reported the same 6 errors (`arch-independent-package-contains-binary-or-object`, `triplet-dir-and-architecture-mismatch`, `unstripped-binary-or-object`, `library-not-linked-against-libc`, `no-copyright-file`, `extended-description-is-empty`).
- **Sub-claim 3 ("On Debian 13 with GNOME Software 48.3 its quit-on-close hook never attaches because `gs_plugin_qubes_init()` returns early before `GtkApplication`/window exist, breaking `QubesOS/qubes-manager#460`") — REFUTED (`logs/verify_f02_live.log`, `logs/verify_f02_ab.log`):**
  - **Upstream source check:** In GNOME Software `48.3` `src/gs-application.c:1095-1127`, `gs_application_startup()` constructs `app->shell = gs_shell_new()` and calls `gtk_application_add_window(GTK_APPLICATION(app), app->main_window)` **before** calling `gs_plugin_loader_setup_async()` (identical order to GNOME Software `50.4` `src/gs-application.c:1255-1294`).
  - **Live instrumented diagnostic on Debian 13 (`e2e1-lab2`, `gnome-software 48.3-2`, `logs/verify_f02_live.log`):** Adding a single `g_message` before `if (!GTK_IS_APPLICATION (app))` in `gs_plugin_qubes_init()` printed:
    ```text
    15:33:39:949 GsPluginQubes DIAG init: app=0x597713f0fd70 is_gapp=1 is_gtkapp=1 windows=0x59771435f220
    15:33:39:949 GsPluginQubes DIAG connecting hide on window=0x597713fa6ad0 type=GsShell
    15:33:39:949 Gs  opened plugin /usr/lib/x86_64-linux-gnu/gnome-software/plugins-22/libgs_plugin_qubes.so: qubes
    ```
    The hook **does** attach to `GsShell` on Debian 13 (`48.3-2`).
  - **Controlled 3-arm live A/B on the real mapped window (`e2e1-lab2`, unmodified `qubes-gnome-software-plugin` `13c83e04`, `logs/verify_f02_ab.log`):** Sending `WM_DELETE_WINDOW` only to a mapped (`map_state == 2`, `IsViewable`) window with geometry `>= 100x100` (`0x200004`, `1050x600`):
    - Arm 1 (stock plugin installed): `15:41:05:477 GsPluginQubes Window closed! Exiting Gnome Software`, `with_stock_plugin_STATE=EXITED`.
    - Arm 2 (plugin moved aside): `without_plugin_STATE=RUNNING` (PID 3172 still running 12 s later).
    - Arm 3 (stock plugin restored): `15:41:46:624 GsPluginQubes Window closed! Exiting Gnome Software`, `with_stock_plugin_restored_STATE=EXITED`.
  - **Root cause of EXP-U40's false positive:** EXP-U40's `closewin.py` matched any root child whose `WM_CLASS` contained `oftware` without checking `map_state` or dimensions. At `t=5s` (before the `1050x600` window mapped), it sent `WM_DELETE_WINDOW` to GTK4's unmapped `1x1+0+0` (`map_state=0`) X11 client leader window (`0xa00002` / `0x200002`), printed `windows closed: 1`, and exited the polling loop without ever closing the real window.
- **Threat-model check:** No security boundary crossed; remaining confirmed sub-claims are packaging and release-availability bugs in an unreleased R4.4 feature (`[bug:low]`, tracker only). `EXP-U40/proof-for-publish/exp-u40-02-gnome-software-plugin/` must be rewritten by a non-Gemini writer lane before tracker publication.

### `EXP-U40-03` — Confirmed (`[bug:low]`, non-security, tracker only)

- **Upstream source verification (`qubes-core-agent-linux` `origin/main` `573c5c05`, `origin/release4.3` `e1cf5585`):**
  - `network/80-qubes.conf` contains `net.ipv6.conf.*.drop_unsolicited_na = 1` (added in `20d9a0bb`, 2017; other sysctls moved to `81-qubes.conf.optional` in `cae4590a`, 2022).
  - `Makefile` installs `network/80-qubes.conf` only in `install-deb` (line 283); `rpm_spec/core-agent.spec.in` uses `make install-vm` and omits `80-qubes.conf` from `%files`.
- **Threat-model challenge (is missing `drop_unsolicited_na=1` on Fedora a Qubes security vulnerability?):**
  - Between downstream qubes and `sys-firewall`/`sys-net`, each client uses its own point-to-point `vifX.0`; Linux's IPv6 neighbor table is keyed per device, `accept_untracked_na` is `0`, and `network/qubes-antispoof.nft` enforces `(iifname, ip6 saddr)` in `table ip6 qubes`. A compromised AppVM cannot poison another AppVM's neighbor entry.
  - On `sys-net`'s external LAN interface, the upstream LAN is untrusted by Qubes design (IPv4 `drop_gratuitous_arp=0` on both distros, and solicited NAs / RAs / ARP are equally spoofable on an untrusted LAN).
  - Verdict: genuine packaging parity bug against commit `20d9a0bb`, no security impact under the Qubes threat model (`[bug:low]`, tracker only).
- **Independent live reproduction (`e2e1-lab2`, nested Qubes OS 4.3.2, KSM on at L0, `logs/verify_134.log`):**
  - `e2e-u40ver-deb` (`qubes-core-agent 4.3.48-1+deb13u1`): `net.ipv6.conf.{all,default,lo}.drop_unsolicited_na = 1`, owned by `qubes-core-agent: /etc/sysctl.d/80-qubes.conf`.
  - `e2e-u40ver-fed` (`qubes-core-agent-4.3.48-1.fc44`): `net.ipv6.conf.{all,default,lo}.drop_unsolicited_na = 0`, `/etc/sysctl.d/80-qubes.conf` absent.

### `EXP-U40-04` — Confirmed (`[bug:low]`, non-security, tracker only)

- **Upstream source verification (`qubes-desktop-linux-common` `origin/main` `992d022`):**
  - `qubesappmenus/receive.py:130-136`: the `vm is None` (stdin) branch reads `sys.stdin.readline(appmenus_line_size)` in UTF-8 text mode with no `UnicodeDecodeError` handler.
  - `qubesappmenus/receive.py:140-151`: the dom0-pull (`else`) branch reads bytes from `p.stdout.readline(...)` and catches `UnicodeDecodeError` on `.decode('ascii')`.
  - `qubes-core-agent-linux` `qubes-rpc/qubes.GetAppmenus` runs `awk -b`, forwarding raw bytes from `.desktop` files.
- **Threat-model challenge (can an untrusted VM abuse `qubes.SyncAppMenus` across a security boundary?):**
  - Live dom0 policy (`/etc/qubes/policy.d/90-default.policy:64`) is `qubes.SyncAppMenus * @anyvm dom0 allow`.
  - Verified `qubesappmenus/__init__.py:79-103`: `templates_dirs(vm)[0]` and `template_icons_dirs(vm)[0]` always target `/home/user/.local/share/qubes-appmenus/<QREXEC_REMOTE_DOMAIN>/...` (the caller's own directory, never its TemplateVM or another VM).
  - Verified `receive.py:62-71,161-198`: although the stdin branch accepts valid UTF-8 lines, `line_rx` and every regex in `fields_regexp` use explicit ASCII character classes (`[a-zA-Z0-9...]`), dropping non-ASCII values and shell metacharacters. An unhandled `UnicodeDecodeError` terminates only the one-shot per-call `qvm-sync-appmenus` process before touching disk.
- **Independent live reproduction (`e2e1-lab2`, nested Qubes OS 4.3.2, KSM on at L0, `qubes-desktop-linux-common-4.3.1-1.fc41`, `logs/verify_134.log`):**
  - Arm A (clean `u40v-a.desktop` via `qrexec-client-vm dom0 qubes.SyncAppMenus /etc/qubes-rpc/qubes.GetAppmenus`): `sync_rc=0`, `u40v-a.desktop` created in dom0.
  - Arm B (add `u40v-b.desktop` + `u40v-bad.desktop` containing `Comment=bad \377\376 bytes`): `sync_rc=1`, `u40v-b.desktop` not created.
  - Direct stdin invocation reproducing `qubes.SyncAppMenus`: `File "/usr/lib/python3.13/site-packages/qubesappmenus/receive.py", line 132, in get_appmenus` -> `UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 90: invalid start byte`, `direct_rc=1`.
  - dom0 pull (`qvm-sync-appmenus --verbose e2e-u40ver-deb`) with `u40v-bad.desktop` still present: succeeded, creating both `u40v-b.desktop` and `u40v-bad.desktop` (bad line skipped).
  - Arm C (`u40v-bad.desktop` removed, `u40v-c.desktop` added, stdin path rerun): `sync_rc=0`, `u40v-c.desktop` created.
  - Security probe (valid UTF-8 `ö`, `$(id)`, `%VMNAME%`, `../../../etc/passwd` icon, `..` entry name): `evil` dropped (`Warning: ignoring key 'Name' of evil`, missing required `Name`); `..` wrote strictly inside `apps.templates/...desktop` with sanitized `Exec=qvm-run -q -a --service -- %VMNAME% qubes.StartApp+..`.

## Coverage Spot-Checks of EXP-U40 Clean & Rerun Claims

Because EXP-U40 reported zero security findings, we spot-checked its upstream citations, raw logs, and clean-surface claims:

1. **Debian vs Fedora `qubes-core-agent-linux` parity (`covered-clean.md` §1-2):** Verified `origin/release4.3:qubesagent/firewall.py` has zero references to `expire` (confirming EXP-U27-01 is dom0-only); verified `qubes-rpc/vm-file-editor.c:83-128` (`get_filename()`) sanitizes all bytes outside `[0-9A-Za-z._-+@]` to `_` and aborts on `/`; verified `patches.debian/` contains only `01_add_anacron.patch` and a reverted resize patch.
2. **PR #715 and `.theme` files (`SUMMARY.md`, `covered-clean.md` §4):** Verified `QubesOS/qubes-core-agent-linux#715` diff checks exact equality `application/x-desktop`; verified live on `e2e-u40ver-deb` (`logs/verify_134.log`) that `.theme` has MIME type `application/x-theme` handled by `panel-desktop-handler.desktop` ("Create Launcher on the panel", no code execution on open). Spot-checked `EXP-U40/reruns/openinvm/e2e-exp-u40-d13x.log` second run (lines 282-550): stock ran `report.desktop` (`marker='uid=1000(user)...'`), PR #715 blocked `.desktop`, `.DESKTOP`, and `.kdelnk` (`marker='NO-MARKER'`, `zenity --error`), while `.theme` still reached `xfce4-panel --add=launcher` with `NO-MARKER`.
3. **Debian reruns of EXP-U6, EXP-U27-02, EXP-U21-01, PR #703-#715, and LSM (`covered-clean.md` §3, §5, §6, §8):** Spot-checked `EXP-U40/reruns/net/net-run.log`, `EXP-U40/reruns/misc/misc-run.log`, and `EXP-U40/poc/pr-debs/{BUILT.txt,package-hashes-and-diffs.txt}` — all raw logs match EXP-U40's reported counts, `boot_id`, and `qfile-unpacker` SELinux (`qubes_qfile_unpacker_t` on Fedora 44) vs AppArmor (`unconfined` on Debian 13) contexts. Verified live template features on `e2e1-lab2`: `fedora-44-xfce` has `selinux=1`, `debian-13-xfce` has `apparmor=1`.
4. **Minimal templates (`minimal-templates.md`):** Verified `https://doc.qubes-os.org/en/latest/user/templates/minimal-templates.html` matches EXP-U40's package table (including `qubes-core-agent-networking`, Fedora `iproute`, `qubes-input-proxy-sender`, optional passwordless root, and no mention of SELinux/AppArmor). Spot-checked `EXP-U40/lab/net/net-run.log` and `EXP-U40/scripts/net_u40.py`: `qubes-firewall`/`qubes-iptables`/`qubes-network` came up active with `ip_forward=1` and all 5 nft tables loaded, and EXP-U40 honestly disclosed that zero packets reached the uplink (inconclusive traffic check, likely timing on overloaded `aws3` without waiting on `qubes.WaitForNetworkUplink`).
5. **Flatpak & `qubes-manager#460` (`SUMMARY.md`, `covered-clean.md` §9):** Verified `QubesOS/qubes-manager#460` diff (`qubesmanager/settings.py` calls `root_template.run_service_for_stdio("qubes.StartApp+org.gnome.Software")` with the comment `# This is enforced by qubes-gnome-software-plugin`; `appmenu_select.py` checks `qvm-appmenus --get-available`). Spot-checked `EXP-U40/flatpak/e2e-exp-u40-fp-d13.log` and `icon-test.log`: OSTree GPG enforcement (`public key not found`, `no summary signatures found`), updates-proxy isolation, and `receive.py` dropping hostile `org.u40.Probe2` match the logs. (Note: with `EXP-U40-02` sub-claim 3 refuted, `qubes-manager#460` is **not** broken by `gs_plugin_qubes_init()` on Debian 13 once the plugin is installed.)

## Duplicate Check (2026-12-14)

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,done,held}`, `/srv/qubes-lab/tracker/{advisories,proofs,docs}`, earlier `EXP-*/SUMMARY.md` lanes, and GitHub REST/search (`QubesOS/qubes-issues`, `QubesOS/qubes-linux-utils`, `QubesOS/qubes-gnome-software-plugin`, `QubesOS/qubes-core-agent-linux`, `QubesOS/qubes-desktop-linux-common`):

- **Zero duplicates** for `EXP-U40-01`, `EXP-U40-02`, `EXP-U40-03`, and `EXP-U40-04` (only prior mention is `e4-qubes-extra` ledger noting `qubes-gnome-software-plugin` `Architecture: all` from source, without patch or live test).

## Judge-Queue Items

None. Zero security findings were confirmed; non-security submissions are stopped (14 Dec decision).

## Raw Logs

- `logs/verify_134.log` — live nested Qubes OS 4.3.2 (`e2e1-lab2`) reproduction of `EXP-U40-01`, `EXP-U40-03`, `EXP-U40-04` + `.theme` / LSM spot-checks
- `logs/f01-enum-summary.json` — live `libqubes-pure.so.0` code-point enumeration comparison (`deb13` vs `fed44`)
- `logs/trixie-container-verify.log` — Debian trixie container 3-arm build of `qubes-linux-utils` (`EXP-U40-01`) + `qubes-gnome-software-plugin` `.deb` build & `lintian` (`EXP-U40-02`)
- `logs/verify_f02_live.log` — live Debian 13 (`e2e1-lab2`) stock + instrumented `gs_plugin_qubes_init()` diagnostic proving hook attaches to `GsShell` and identifying the `1x1` unmapped window
- `logs/verify_f02_ab.log` — live Debian 13 (`e2e1-lab2`) controlled 3-arm A/B closing the real mapped `1050x600` window, refuting `EXP-U40-02` sub-claim 3
- `logs/repo-and-dup-check.log` — R4.3 upstream repo metadata, duplicate checks, and upstream git commit records
