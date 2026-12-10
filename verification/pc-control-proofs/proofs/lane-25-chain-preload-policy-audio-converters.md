# Lane 25 — Multi-Step Preloaded Disposable, `qrexec` Policy, PipeWire Audio, Disposable Converter, and GUI Prompt Chains

Chaining preloaded-disposable tag and firewall lag into `qrexec` policy rules and PipeWire `domid = 0` audio fallback produces zero cross-qube Program Counter (`PC` / `RIP`) control (`PC_CONTROLLED = 0`) in `dom0` both before and after patching. Chaining malicious sender files through disposable image or PDF converters into the receiving qube, or combining GUI border clipping with `qubes.StartApp` and `qubes-manager` markup, likewise yields `PC_CONTROLLED = 0` and zero command execution across every hop.

---

## Evidence Scope & Trace References

- **Evidence tier:** Standalone C and Python harnesses, real upstream repository extraction with verified patches applied, and static ELF/AST verification on the build host. No new live Qubes OS VM session was executed in this lane.
- **Recorded traces:** Extends the 31-lane single-surface baseline in `Trace 46` (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`) into the multi-step cross-component chain verification suite recorded in `Trace 47`.
- **Execution modes verified:**
  1. Full lab mode (`tests/run_test.py --require-lab`): `rc = 0` against read-only `/srv/qubes-lab/repos/*`, `/srv/qubes-lab/tracker/patches/verified/*`, and pre-built `qubes-pw-module.so`, `pacat-simple-vchan.fc41`, and `qubes-guid.fc41`.
  2. Clean-clone standalone mode (`sudo -n unshare -m` with an empty `4 MiB` `tmpfs` mounted over `/srv/qubes-lab`): `rc = 0`.
  3. Fail-closed negative gate (`--require-lab` under the same `unshare -m` `tmpfs` mount): `rc = 2` (`rc != 0`).

---

## Multi-Step Chain Verdict Summary

| Chain | Composed Stages / Hops | Pre-Fix Cross-Boundary `PC_CONTROLLED` | Post-Fix `PC_CONTROLLED` | Pre-Fix -> Post-Fix Stage Severance |
|---|---|---:|---:|---|
| **Chain C7-A** | `49-MEDIUM` preloaded DispVM bogus `audiovm-dom0` tag + stale firewall -> `20/50-LOW` `@tag:audiovm-*` & stale `default_dispvm` `qrexec` policy -> `35-LOW` `pipewire-qubes` `get_domid_from_qdb()` returning `domid = 0` (`dom0`) | **`0`** (`dom0` vchan audio client closed when `vm.audiovm != dom0`; local `spa_source` UAF is `Class B` in-qube only) | **`0`** (`exit = 0`, `canary_hits = 0` across all stages) | `p6` `qubes-core-admin` reconciles `audiovm-*`/`guivm-*` tags on `clone-properties` and discards stale preloads; `h02` + `p5` `qrexec` enforces `@dispvm:` denies and rejects non-DVM `default_dispvm`; `pipewire-qubes` returns `-22` (`-EINVAL`) and removes `qdb_watch_source` before `free()`. |
| **Chain C7-B** | Malicious sender qube -> disposable converter (`33-MEDIUM` `qubesimgconverter` `msl:`/`ephemeral:`/`-write` & `qubespdfconverter`) -> receiver qube RGB/PDF/Video parser | **`0`** (`0` `eval` / `shell=True`, strict decimal header & byte-count checks in receiver) | **`0`** (`0` delegate executions, `0` unencrypted `VIDEO ` outputs) | `qubesimgconverter` treats existing colon paths as literal `-\n`, restricts `TYPE:` to `[A-Za-z0-9+-]+`, and prefixes `./-write`; `qvm-convert-img` passes `--`; `qubespdfconverter` blocks `VIDEO ` headers when `--password` is set and anchors `Pages:` parsing. |
| **Chain C7-C** | `#11316` / `08-MEDIUM` `P4-01` `qubes-guid` border/titlebar clip -> `01-MEDIUM` `qubes.StartApp` `>37`-char App-ID & `36-LOW` `qubes-manager` RichText markup | **`0`** (X11 integer geometry + memory-safe Python/Qt handlers + fixed-argv `.desktop` launch) | **`0`** (`bad_framed_ovr_state = 0`, DispVM override active, HTML escaped) | `p4` `qubes-guid` withdraws `IconicState` framed windows and blocks framed `override_redirect`; `qubes.StartApp` compares `arg.encode()` against QubesDB `bytes`; `qubes-manager` wraps `html.escape()` output in `<p>...</p>`. |

---

## Chain-by-Chain Technical Verification

### 1. Chain C7-A — Preloaded DispVM `audiovm-dom0` Tag + `qrexec` Policy + PipeWire `domid = 0`

1. **Stage 1 (`qubes-core-admin`: `qubes/ext/audio.py`, `qubes/ext/gui.py`, `qubes/firewall.py`, `qubes/vm/dispvm.py`, `qubes/vm/mix/dvmtemplate.py`):**
   - Before the `p6` fix, `QubesVM.__init__()` fires `domain-init` and stamps `audiovm-dom0` onto a new disposable before `DispVM.__init__()` clones `audiovm = None` from its template. Neither `AUDIO` nor `GUI` handles `clone-properties`, so the disposable keeps the wrong `audiovm-dom0` tag while `DispVM.is_preload_outdated()` overlooks firewall-rule tightening, expired temporary rules, and tag changes.
   - After the `p6` fix, `AUDIO.on_clone_properties` and `GUI.on_clone_properties` strip stale `audiovm-*` and `guivm-*` tags, and `DispVM.is_preload_outdated()` plus `DVMTemplateMixin.on_dvmtemplate_policy_changed` invalidate outdated preloaded disposables.
2. **Stage 2 (`qubes-core-qrexec`: `qrexec/policy/parser.py`):**
   - Before `h02` and `p5`, the bogus `audiovm-dom0` tag from Stage 1 makes `@tag:audiovm-dom0` source rules match the `audiovm=None` disposable, `@dispvm:<template>` source deny rules fail open on plain-string source names, deleted `@dispvm:<gone>` rules raise `KeyError` during `ask` evaluation, and a non-disposable `default_dispvm` returns policy-layer `AllowResolution` (blocked separately by `qubesd`).
   - After `h02` and `p5`, all four policy paths evaluate cleanly in pure Python (`0` AST dynamic-execution sinks across `qrexec/policy/*`) and deny unauthorized calls with `AccessDenied`.
3. **Stage 3 (`qubes-gui-agent-linux`: `pipewire/qubes-pw-module.c` + `dom0` `pacat-simple-vchan` boundary):**
   - Before `PW-01..03`, `get_domid_from_qdb()` and `get_domid_from_props()` return `-errno` (`0`, which is `dom0`) when `parse_number()` rejects `"-1"`, `""`, `"none"`, or `"12abc"` with `errno == 0`, and `pipewire__module_init()` leaves `impl->domid == 0` when `org.qubes-os.audio-domain-xid` is set.
   - Why `dom0` `PC_CONTROLLED = 0` holds pre-fix: `qvm-start-daemon` and `qubesguidaemon/mic.py` in `dom0` check the `vm.audiovm` property rather than the `audiovm-dom0` tag. Because `vm.audiovm` is `None`, `dom0` has no `pacat-simple-vchan` client open for the disposable (`dom0_vchan_opened = 0`, `connect_rc = -111` `-ECONNREFUSED`, `canary_hits = 0`, `dom0_PC_CONTROLLED = 0`).
   - Inside the disposable's own user PipeWire process, `impl_decref()` freeing `struct impl` without `spa_loop_remove_source(&impl->qdb_watch_source)` is an intra-qube `Class B` teardown UAF (`canary_hits = 1` locally pre-fix, caught by ASan with `rc = 86`), with zero cross-qube reachability into `dom0`.
   - After `PW-01..03` (`-DFIX_APPLIED`), `parse_number()` rejects non-digit prefixes with `-22` (`-EINVAL`), `get_domid_from_qdb()` propagates `-22` (`0` vchan init calls toward `domid = 0`), and `impl_decref()` removes `qdb_watch_source` and closes QubesDB before `free(impl)` (`exit = 0`, `canary_hits = 0`, `PC_CONTROLLED = 0`).

### 2. Chain C7-B — Sender Qube -> Disposable Img/PDF Converter -> Receiver Qube Parser

- **Hop 1 -> Hop 2 (`qubesimgconverter`, `qvm-convert-img`, `qubes.GetImageRGBA` + `/usr/bin/gm`, `qubespdfconverter/server.py`):**
  - Post-fix `Image.get_through_dvm()` checks `not os.path.exists(filename)` before splitting on `:` (sending literal `-\n` for existing colon filenames such as `msl:literal_image.png`) and validates `TYPE:PATH` prefixes with `re.fullmatch(r'[A-Za-z0-9+-]+', filetype)` (rejecting `png\nmsl:...`, slashes, spaces, and shell characters with `0` bytes written).
  - Post-fix `Image.load_from_file()` prefixes `-write` and `+write` with `./`, and `qvm-convert-img` passes `--` before filenames. Feeding an MSL XML document (`<read .../><write .../>`) into real `/usr/bin/gm` through `qubes.GetImageRGBA` over `-\n` exits non-zero with `0` file writes and `0` `ephemeral:` deletions.
  - Post-fix `PdfRenderer.page_count()` matches `re.fullmatch(r"Pages:\s+([0-9]+)", line)` so multiline `/Title` metadata containing `Pages: $(...)` or `Pages: 999999` causes zero command execution and cannot spoof the trailing integer page count.
- **Hop 2 -> Hop 3 (Receiver Qube `Image.get_from_stream`, `c7b_receiver_rgba_header_parse_model`, `qubespdfconverter/protocol.py` & `client.py`):**
  - Both pre-fix and post-fix, receiver parsers reject shell metacharacters (`100 100; touch ...`, `$(...) 10`), oversized or wrapping dimensions (`65535 65535`, `8193 5120`, `4294967296 1`, `0 10`, `-1 10`), and truncated RGBA/RGB payloads (`12` bytes vs `64` expected) via `re.compile(br'^\d+ \d+\n$')`, integer bounds checks, and exact byte-length verification (`0` `eval`, `0` `shell=True`, `PC_CONTROLLED = 0`).
  - Post-fix `qubespdfconverter` `Job._setup()` raises `OutputFileError` if a compromised disposable replies with a `VIDEO ` header on a `--password` job, preventing unencrypted `.trusted.ogv` output, and `validate_password()` rejects embedded CR/LF/NUL bytes.

### 3. Chain C7-C — GUI Border Clipping -> `qubes.StartApp` & `qubes-manager` RichText

- **Step 1 (`qubes-guid` `#11316` / `08-MEDIUM` `P4-01`):** Native C execution under `pc_guard.h` (`gcc` and `clang`, native `-O2` and ASan/UBSan) plus `elf_cfg_check.py` on `qubes-guid.fc41` (`handle_map`, `moveresize_vm_window`: `0` dynamic indirect calls/jumps) confirms `canary_hits = 0` and `PC_CONTROLLED = 0` pre-fix and post-fix, while `-DFIX_APPLIED` eliminates the framed `override_redirect` state (`bad_framed_ovr_state: 1 -> 0`).
- **Step 2a (`qubes.StartApp` + `qubesagent/xdg.py`):** Post-fix `qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg.encode()` restores `XDG_DATA_DIRS='/usr/share/qubes/xdg-override'` for `>37`-character reverse-DNS/Flatpak IDs (`io.gitlab.librewolf-community.librewolf`), while unknown or traversal App-IDs (`../../evil;touch ...`) exit `1` without calling `launch()` (`PC_CONTROLLED = 0` pre & post).
- **Step 2b (`qubes-manager` `utils.py`, `backup.py`, `restore.py`, `qvm_template_gui.py`):** Post-fix `plain_text_as_rich_text()` and `escape_for_rich_text()` convert `<a href="file:///etc/passwd">`, `<script>`, `<img onerror=...>`, and `&#x202e;` into inert HTML entities inside `<p>...</p>`. AST inspection of `backup.py` confirms its sole `os.system` call uses the constant literal `'systemctl poweroff'` with zero untrusted input (`PC_CONTROLLED = 0` pre & post).

---

## Verbatim Runner Telemetry Excerpt

```text
--- [gcc native -O2 PRE-FIX] ---
[c7a_stage3_domid0_parse_and_dom0_gate] exit=0 sig=0 pc=0x5559ed6944b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c7a_stage3_props_override_and_missing_qdb] exit=0 sig=0 pc=0x5559ed6944b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c7a_local_in_qube_spa_source_teardown_uaf] exit=0 sig=0 pc=0x5559ed6944b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=1
[c7b_receiver_rgba_metachar_and_overflow_headers] exit=0 sig=0 pc=0x5559ed6944b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c7c_guid_p401_icccm_override_redirect_chain] exit=0 sig=0 pc=0x5559ed6944b0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
LANE25_C_PRE_FIX_VERIFIED: 4/4 cross-boundary cases PC_CONTROLLED=0 (dom0 audio closed) + 1/1 local Class B spa_source UAF calibrated.
--- [gcc native -O2 POST-FIX (-DFIX_APPLIED)] ---
[c7a_stage3_domid0_parse_and_dom0_gate] exit=0 sig=0 pc=0x5661adf19380 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c7a_stage3_props_override_and_missing_qdb] exit=0 sig=0 pc=0x5661adf19380 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c7a_local_in_qube_spa_source_teardown_uaf] exit=0 sig=0 pc=0x5661adf19380 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c7b_receiver_rgba_metachar_and_overflow_headers] exit=0 sig=0 pc=0x5661adf19380 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c7c_guid_p401_icccm_override_redirect_chain] exit=0 sig=0 pc=0x5661adf19380 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
LANE25_C_POST_FIX_PASS: 5/5 cases exited 0 with msg_valid=1 pc_unknown=0 canary_hits=0 PC_CONTROLLED=0.
```

---

## Reproduction Commands

```bash
# 1. Full lab cross-check mode (requires /srv/qubes-lab/repos and verified patches):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-25-chain-preload-policy-audio-converters/tests/run_test.py --require-lab

# 2. Mount-isolated clean-clone standalone mode (empty tmpfs over /srv/qubes-lab):
CLONE="$(mktemp -d /tmp/pc_lane25_clone_XXXXXX)"
cp -a reproducers/pc-control-proofs/common "$CLONE/common"
cp -a reproducers/pc-control-proofs/lane-25-chain-preload-policy-audio-converters "$CLONE/lane-25-chain-preload-policy-audio-converters"
sudo -n unshare -m bash -c "mount -t tmpfs -o size=4M tmpfs /srv/qubes-lab && runuser -u ubuntu -- env PYTHONDONTWRITEBYTECODE=1 python3 -B '$CLONE/lane-25-chain-preload-policy-audio-converters/tests/run_test.py'"
rm -rf -- "$CLONE"
```
