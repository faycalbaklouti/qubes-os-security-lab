# EXP-U22 Summary: GUI Daemon and GUI Agent Protocol Robustness Campaign

We built coverage-guided libFuzzer + ASan/UBSan harnesses for `QubesOS/qubes-gui-daemon` (`4.3.20-1.fc41` and `main` `4d8c2519ec70`, running against `Xvfb` with the shipped `shmoverride.so` preloaded) and `QubesOS/qubes-gui-agent-linux` (`4.3.21` and `main` `2ff799ab8542`), and ran a 4-hour campaign pinned to 6 cores (`12,947,638` total executions, `74,700` saved corpus inputs; `evidence/campaign-stats.txt`). No `dom0` memory-safety bug, cross-qube window interference, or clipboard isolation bypass occurred; three non-security (`tracker-only`) robustness and hygiene bugs were reproduced on both `main` and R4.3.2 and verified fixed with minimal patches.

## Confirmed Findings (Ranked)

| ID | Severity | Component & Version | Boundary / Scope | Config | Evidence Tier | PoC & Patch Result |
|---|---|---|---|---|---|---|
| `EXP-U22-01` | `LOW` (non-security DoS, `tracker-only`) | `qubes-gui-daemon` (`4.3.20-1.fc41`, `main` `4d8c2519ec70`) | Guest VM -> its own `qubes-guid` in `dom0` (`moveresize_vm_window` -> `do_shm_update` / `process_xevent_configure`) | Default (`guivm=dom0`, `xfwm4 4.18.0`, `override_redirect` enabled) | Real source + shipped `shmoverride.so` + real `xfwm4 4.18.0-4.fc41` on `Xvfb` + Clang ASan/UBSan | Reproduced & fixed (`finding-01/poc/before-after.log`, `finding-01/patch/`): withdrawn window remapped `override_redirect=1` with stale `_NET_FRAME_EXTENTS` hit `do_shm_update()` `SIGABRT` (`rc=77` -> `rc=0`), `116-125` `XMoveResizeWindow` calls on real `xfwm4` (`-> 1`), and `61s` WM timeouts (`rc=70` -> `12-42 ms`, `evidence/triage.tsv`). |
| `EXP-U22-02` | `LOW` (non-security hygiene, `tracker-only`) | `qubes-gui-agent-linux` (`4.3.21`, `main` `2ff799ab8542`) | Intra-qube X11 client -> `qubes-gui` -> own GUI daemon `MSG_MAP` / `handle_configure` log | Default (all Linux GUI qubes) | Real source + `Xvfb` + Clang ASan/UBSan + `-ftrivial-auto-var-init=pattern` wire oracle | Reproduced & fixed (`finding-02/poc/before-after.log`, `finding-02/patch/`): unchecked `XGetWindowAttributes()` on a destroyed window sent 4 uninitialized stack bytes (`0xaaaaaaaa`) in `MSG_MAP` (`rc=77` -> `rc=0`) and logged `-1431655766` stack coordinates in `handle_configure()` (`->` suppressed cleanly). |
| `EXP-U22-03` | `LOW` (non-security leak, `tracker-only`) | `qubes-gui-daemon` (`4.3.20-1.fc41`, `main` `4d8c2519ec70`) | Guest VM `MSG_CREATE` -> own `qubes-guid` heap when `dom0` user clicks Ignore on `VERIFY` dialog | Default (requires manual Ignore click per dialog) | Real source + shipped `shmoverride.so` on `Xvfb` + Clang ASan/UBSan + allocation tracker | Reproduced & fixed (`finding-03/poc/before-after.log`, `finding-03/patch/`): `handle_create()` leaked `88` B (`struct windowdata`) per rejected `MSG_CREATE` (`5` leaks -> `0`; sole normal-path leak across `11.05M` runs in `evidence/leak-sites.txt`). |

Because zero findings cross a security boundary in `dom0` or affect another qube's windows or clipboard, no private `u22` nested Qubes VM lab was needed and no items were queued in `JUDGE-QUEUE`.

## Harness Architecture and Security Oracles

All harness sources, build scripts, seed generators, and triage drivers are archived in `harness/`:

- In-process persistent targets (`harness/guid_glue.c`, `harness/agent_glue.c`, `harness/u22_redirect.h`, `harness/u22_rt.c`): compile unmodified `gui-daemon/xside.c` (+ `trayicon.c`, `png.c`, `txrx-vchan.c`, `double-buffer.c`, `error.c`, `list.c`) and `gui-agent/vmside.c` (+ `clipboard-png.c`, `encoding.c`, `txrx-vchan.c`, `error.c`, `list.c`) with Clang 19 `-O1 -g -fsanitize=address,undefined,float-divide-by-zero -ftrivial-auto-var-init=pattern`, resetting X11 and daemon/agent state cleanly between inputs.
- Real `Xvfb` + shipped `shmoverride.so` (`harness/worker-common.sh`, `harness/stubxen.c`): each daemon worker runs against its own `Xvfb :1` (`xorg-x11-server-Xvfb-21.1.23-3.fc41`) preloaded with `stubxen.so` and the shipped `qubes-gui-daemon-4.3.20-1.fc41` `shmoverride.so`, exercising real `shm.id.1` lock/mmap validation, `MFNDUMP` foreign page mapping, and `/dev/xen/gntdev` `WINDOW_DUMP` attachment.
- Structured multi-party record format & structure-aware custom mutator (`harness/u22_fmt.h`, `harness/guid_mut.c`, `harness/guid_drv.c`, `harness/agent_drv.c`): interleaves guest `VCHAN` message streams across multiple windows with `PUMP` cycles, simulated `dom0` user input (`KEY`, `BUTTON`, `MOTION`, `COPY`, `PASTE`), system-tray XEMBED cycles (`TRAY`), screensaver windows, a reparenting WM model (`U22_WM=1` modeling `xfwm4`'s `_NET_FRAME_EXTENTS` retention), and an honest-agent `MSG_CONFIGURE` echo mode.
- Custom runtime oracles:
  1. `U22-CLIPBOARD-LEAK` and `U22-CLIPBOARD-UNSOLICITED` (`harness/guid_drv.c:157-167, 877-880`): abort if `qubes-guid` ever sends clipboard data to a qube without a `dom0` paste keypress or modifies `/run/qubes/qubes-clipboard.bin*` without a `dom0` copy keypress.
  2. `U22-UNINIT-OUT` (`harness/u22_rt.c`): scans every outbound vchan message body for `0xaa` stack-init patterns from `-ftrivial-auto-var-init=pattern` (caught `EXP-U22-02`).
  3. Per-input heap/Pixmap leak and zombie-child tracking (`harness/u22_rt.c`, `evidence/leak-sites.txt`): records any allocation left behind after a clean input and aborts on `U22-ZOMBIE` or `U22-XSERVER-LOST` (caught `EXP-U22-03`).

## Campaign Statistics (~4 Hours, Pinned to 6 Cores)

Full per-worker metrics are in `evidence/campaign-stats.txt` and `evidence/campaign.txt` (`boot_id=f5499e3c-8777-430a-b19c-e05bdad32330`, Fedora 41 container `u22-fuzz:f41c`):

| Worker Log | Target & Build | Configuration Variants Cycled | Executed Inputs | Inline PCs | Peak Cov Edges | Peak Features | Saved Artifacts |
|---|---|---|---:|---:|---:|---:|---:|
| `fuzz-main-0.log` | `qubes-guid` `main` (`4d8c251`) | `default` (`wm=0`) | `2,033,774` | `2,828` | `810` | `5,287` | `0` |
| `fuzz-main-1.log` | `qubes-guid` `main` (`4d8c251`) | `default`..`noovr` (`wm=0`, pre-WM slice) | `184,153` | `2,828` | `821` | `5,067` | `0` |
| `fuzz-main-2.log` | `qubes-guid` `main` (`4d8c251`) | `verbose`, `ebuf`, `hvm`, `guivm`, `deny`, `default` | `2,091,855` | `2,828` | `828` | `5,374` | `0` |
| `fuzz-main-5.log` | `qubes-guid` `main` (`4d8c251`) | `default` (`wm=0`, initial slice) | `186,794` | `2,828` | `808` | `4,956` | `0` |
| `fuzz-mainwm-1.log` | `qubes-guid` `main` (`4d8c251`) | `U22_WM=1` (`default`, `utf8fs`, `tray*`, `ebuf`, `hvm`, `guivm`, `deny`, `noovr`) | `66,693` | `2,827` | `810` | `5,103` | `1` |
| `fuzz-mainwm2-1.log` | `qubes-guid` `main` (`4d8c251`) | `U22_WM=1` (all 11 variants) | `932,537` | `2,827` | `834` | `5,461` | `10` |
| `fuzz-r43-3.log` | `qubes-guid` `4.3.20` | `default` (`wm=0`) | `3,744,767` | `2,615` | `751` | `4,888` | `0` |
| `fuzz-r43-4.log` | `qubes-guid` `4.3.20` | 10 non-default variants (`wm=0`, pre-WM slice) | `281,290` | `2,615` | `774` | `4,630` | `0` |
| `fuzz-r43wm-4.log` | `qubes-guid` `4.3.20` | `U22_WM=1` (initial WM slice) | `93,593` | `2,614` | `750` | `4,695` | `0` |
| `fuzz-r43wm2-4.log` | `qubes-guid` `4.3.20` | `U22_WM=1` (all 11 variants) | `1,438,402` | `2,614` | `782` | `5,046` | `11` |
| `fuzz-amainfix-6.log` | `qubes-gui` `main` (`2ff799a` + `11330b`/Adv09) | `default`, `verbose`, `uinput`, `wipe`, `nomod`, `big` | `1,257,738` | `1,171` | `459` | `2,993` | `2` |
| `fuzz-ar43fix-7.log` | `qubes-gui` `4.3.21` (+ `11330b`/Adv09) | `default`, `verbose`, `uinput`, `wipe`, `nomod` | `636,042` | `1,080` | `396` | `2,472` | `3` |
| **Total** | | **11 daemon variants + 6 agent variants** | **`12,947,638`** | | | | **`27`** (+`22` pilot) |

Saved corpus totals: `29,181` (`corpus-main`), `26,309` (`corpus-r43`), `11,917` (`corpus-amainfix`), and `7,293` (`corpus-ar43fix`) = `74,700` corpus files (`evidence/campaign-stats.txt`). Full-corpus LLVM `-print_coverage=1` sweeps (`evidence/funcs-guid-main.txt`, `evidence/funcs-agent-main.txt`) confirmed coverage of all `68` runtime functions in `qubes-guid` and all runtime message/event handlers in `qubes-gui`.

## Triage of All Artifacts and Duplicate Exclusions

Every campaign (`27`) and pilot (`22`) artifact was replayed across stock and patched `main` and R4.3 builds in `evidence/triage.tsv`:

| Artifact Group | Count | Root Cause & Disposition |
|---|---:|---|
| `r43wm2-*-crash-*` (`do_shm_update` assert) | `7` | Confirmed on both `4.3.20` and `main` (`4d8c251`), including under real `xfwm4 4.18.0-4.fc41` (`evidence/f02-real-xfwm4.log`) -> **`EXP-U22-01`**. |
| `mainwm*-timeout-*`, `mainwm2-*-slow-unit-*`, `r43wm2-*-timeout-*` | `15` | Stale `_NET_FRAME_EXTENTS` `ConfigureNotify` / `force_on_screen` / `moveresize_vm_window` loop (`8.5 s` to `>61 s`; all `15` drop to `11-42 ms` with `EXP-U22-01` patch in `evidence/triage.tsv`) -> **`EXP-U22-01`**. |
| `agent` `U22-UNINIT-OUT` (`process_xevent_map` + `handle_configure`) | `2` sites | Found on first agent smoke/verify run (`mk-f01-seed.py`), masked via `U22_NO_KNOWN_SKIP` so fuzzing could continue -> **`EXP-U22-02`**. |
| `leaks-*.log` (`handle_create` `88`-byte leak) | `238,237` log lines | Single normal-path leak site across all daemon runs (`xside.c:3237` / `2983` in `evidence/leak-sites.txt`) -> **`EXP-U22-03`**. |
| `amainfix-*-crash-*` & `ar43fix-verbose-7-crash-65c82faf` (`handle_targets_list` heap OOB read) | `3` | Format-8 `TARGETS` property indexed as `Atom[]` in `vmside.c:1268` (hit during early 01:22Z slice before `is_long_property` rebuild at 01:27Z). **Excluded as duplicate of Tracker Advisory 09** (`patches/qubes-gui-agent-linux.patch`). |
| `ar43fix-*-crash-194375ec` / `a7698274` (`vmside.c:2096` `attr.x + key.x` UBSan signed overflow) | `2` | Trusted GUI daemon sending `INT_MAX` pointer coordinates to `handle_motion()` / `handle_crossing()`. **Non-security hardening note `N-A1`** (agent trusts GUI daemon per Qubes design). |
| Source audit hits: `xside.c:2170` (`w + h <= 0`) and `shmoverride.c:575` (`if (!xc_hnd)`) | `2` | **Excluded as duplicates**: `w + h <= 0` is already in `patches/qubes-gui-daemon.patch`; `if (!xc_hnd)` is already fixed in open PR `QubesOS/qubes-gui-daemon#199`. |
| `pilot-crashes/*` (`double_buffer` UAF & early clipboard trigger) | `22` | **Harness-only artifacts** from pilot iteration (`trk_sweep` freeing static `double-buffer.c` allocation before `-DU22_NO_ALLOC_TRACK`, and `keys_since_seed` reset before `keys_unpumped` fix); `0/22` reproduce on `mainwm2` or `r43wm2` in `evidence/triage.tsv`. |

## Summary of Audited-Clean Surfaces

Details and file/line citations are in `covered-clean.md`:
- `qubes-gui-daemon` (`gui-daemon/xside.c`, `trayicon.c`, `png.c`, `gui-common/txrx-vchan.c`, `double-buffer.c`): clean across protocol handshake, `CHECK_NONVAR_LEN` / `discard_vchan_data` message framing, `MSG_MFNDUMP` and `MSG_WINDOW_DUMP` dimension/64-bit byte-size checks, `do_shm_update` 2px `override_redirect` border clamping, clipboard policy/timestamp/metadata/lock isolation (`0` triggers of `U22-CLIPBOARD-LEAK` and `U22-CLIPBOARD-UNSOLICITED` across `11.05M` runs), UTF-8 window title validation, `<vmname>:` `WM_CLASS` prefixing, `CURSOR_X11_MAX` cursor bounds, and tray tint/bg/border rendering.
- `shmoverride.so` (`shmoverride/shmoverride.c`): clean across `/dev/xen/gntdev` `(st_dev, st_ino, st_rdev)` identity verification, `PROT_READ` + `MAP_SHARED` + `offset == 0` + exact segment-size enforcement, overflow-checked `munmap`, and `:display` cmdline parsing.
- `qubes-gui-agent-linux` (`gui-agent/vmside.c`, `clipboard-png.c`, `encoding.c`, `txrx-vchan.c`): clean across all daemon->agent message handlers, libpng RGBA clipboard conversion (direct and `INCR`), UTF-8 clipboard validation, cursor bitmap hashing (`<= 512x512` guard), and `0` heap leaks across `1.89M` runs.

## Model Execution Provenance

- Earlier interrupted/declined attempts: `anthropic/claude-fable-5-2` built and ran the 4-hour fuzzing campaign and started `triage-all.sh` on `aws4` before hitting a provider safety refusal on the resume turn; `google/gemini-4-neon` (thinking `xhigh`) inspected the completed `triage.tsv`, real-`xfwm4` behavior, and tracker duplicate overlap before hitting a provider safety stop.
- Completion of this turn: `google/gemini-4-carbon` (thinking `high`) completed full-corpus LLVM coverage extraction, duplicate verification against PR `#199` / Advisories `09` & `23`, standalone git patch generation and `-Wall -Wextra -Werror` + ASan/UBSan + real-`xfwm4` before/after verification for `EXP-U22-01`..`03`, deliverable publication to `aws`, and `aws4` cleanup.
