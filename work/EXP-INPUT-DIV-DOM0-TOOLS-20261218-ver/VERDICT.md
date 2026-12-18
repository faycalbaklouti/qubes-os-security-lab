# VERDICT: EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver

- **Target lane:** `EXP-INPUT-DIV-DOM0-TOOLS-20261218` (Claude Opus 5.5, 71/71 turns)
- **Verifier family:** Google Gemini 4 (`ai-gateway/gemini/gemini-4-neon` + 2 fallback turns on `ai-gateway/gemini/gemini-4-carbon`; 0 completed Anthropic turns)
- **Overall security verdict:** No confirmed security vulnerability crossing a Qubes OS trust boundary. Nothing queued to `JUDGE-QUEUE`.

## Per-item verdict record

1. **`INPDIV-01` (`qui/tools/qubes_device_agent.py:162`, `self._device_label.set_markup(device_name)`):**
   - **Verdict:** `CONFIRMED` as `bug:low` (with two factual corrections to the finder lane).
   - **Correction 1 (reachability):** Prompt is NOT restricted to multi-qube conflicts; single-qube `--ask` (`AssignmentMode.ASK`) assignments invoke `utils.confirm_device_attachment()` with `default_target` preselected (`qubesusbproxy/core3ext.py:579-585`, `qubes/ext/block.py:627-633`, `qubes/ext/utils.py:241`; verified live in `logs/run.log` `V-G1` and `shots/V-G1-shipped-single-amp-crop.png`).
   - **Correction 2 (markup & hyperlink rendering):** Full Pango markup, XML newline entity `&#10;`, and clickable `<a href="file:///tmp">` hyperlinks DO render live in `[dom0] Device attachment` when placed in field 2 (`manufacturer` / `ID_VENDOR_ENC`) on shipped `qubes-usb-proxy-dom0-4.3.6-1` (where `core3ext.py:302` overwrote `self._name` with `untrusted_serial`, fixed upstream in `b59e15d` / `4.3.8`), and clicking the link launched `tmp - Thunar` (`pid=2506`, `wid=23068679`) in dom0 (`logs/run.log` `V-G2`, `shots/V-G2-shipped-markup-href-crop.png`, `shots/V-G2b-after-link-click.png`). Physical USB descriptors reach `/qubes-usb-devices/*/desc` via `qubes-linux-utils/udev/udev-usb-add-change:19`.
   - **Why `bug:low` instead of `sec`:** Stock dom0 MIME/URI handlers (`thunar`, `gcr-viewer`, `panel-desktop-handler.desktop`) only act on pre-existing dom0 files; `sys-usb` cannot write files to dom0, execute arbitrary commands, or read back data; `Source:` and `Target:` remain separate sanitized controls. Matches maintainer classification of sibling `QubesOS/qubes-issues#11384` and `QubesOS/qubes-desktop-linux-manager#366`.
   - **Fix verification:** Finder's 1-line `set_text()` patch applies cleanly to `main` `5c645d0` and was proven live via an unmodified-RPM temp copy (`logs/run.log` `V-G3`, `logs/devagent-patched.err`, `shots/V-G3-patched-amp-crop.png`, `shots/V-G3-patched-markup-crop.png`).
   - **Routing:** `tracker only` (non-security submissions stopped). If `#366` is revised again, recommend a Claude writer lane folds `qui/tools/qubes_device_agent.py:162` + unit test (and checks sibling `qubes_config/global_config/device_attachments.py:747-753,869`) into `#366`.

2. **`qrexec-policy-agent` without overlays:**
   - **Verdict:** `CONFIRMED CLEAN` (after independently fixing and re-running finder's broken `R1` timing test).
   - **Evidence:** Finder `run.sh:165-166` ran `shot.sh` (`sleep 1.5`) before `at $PT 0.3`, so finder's `Enter#1` fired at `+1.83 s`. Our clean `V-P1` (`logs/run.log`) confirmed `Enter#1` at `+0.313 s` ignored (`prompts open: 2`), `Enter#2` at `+1.360 s` approved B (`rc=0`), `Enter#3` at `+0.091 s` on A's focus regain ignored (`prompts open: 1`), `Escape` at `+1.463 s` denied A (`rc=126`); `V-P2` confirmed `Down` + `Return` at `+0.455 s` on a no-default-target prompt blocked (`rc=126`).

3. **`qubes-app-linux-input-proxy` (`InputMouse` + `InputTablet`):**
   - **Verdict:** `CONFIRMED CLEAN` (extended to live `qubes.InputTablet` and X11 EOF release).
   - **Evidence:** `logs/run_vh2b.log` (`sizeof(DeviceCapsMsg)=1840`): `--mouse` exposed `EV=7`, `KEY=d0000 0 0 0 0`, `REL=3`; `--mouse --tablet` exposed `EV=f`, `KEY=c01 d0000 0 0 0 0`, `REL=3`, `ABS=3` (disabling `ABS_Z` with `0..0` limits); all keyboard/MSC/SW/LED events dropped; held `BTN_LEFT` (`mask=0x100`), `BTN_TOOL_PEN`, and `BTN_TOUCH` auto-released by kernel uinput on stream EOF (`XQueryPointer mask=0x0`), device removed.

4. **Other dom0 UI tools & R4.4 Wayland / VirtIO-GPU:**
   - **Verdict:** `CONFIRMED CLEAN` for focus stealing / cross-qube input diversion (source-verified on upstream `main`: `af10573`, `5c645d0`, `a12e503`, `c04aa92`, `f1d8c10`, `d5fa72c`, `b81683f`; `qui/decorators.py:324` confirmed dead code; sibling `qubes_config/global_config/device_attachments.py:747-753` noted as `bug:low` same class as `#366`).
