# EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver: adversarial verification summary

Independent cross-family verification of audit lane `EXP-INPUT-DIV-DOM0-TOOLS-20261218` (finder: `anthropic/claude-opus-5-5`, 71/71 assistant turns). All completed verification work in this lane ran on Google Gemini 4 (`ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon`; see Model Attribution below).

No security vulnerability meeting the Qubes OS threat-model claim bar was confirmed. No `JUDGE-QUEUE` item was created (non-security submissions are stopped per the 14 Dec 2026 user rule, and Gemini sessions never author submitted code, proof READMEs, or public prose).

## Verdicts

| finding | verdict | evidence tier | kind:priority | where it should go | proof folder |
|---|---|---|---|---|---|
| `INPDIV-01`: `qubes-device-agent` passes untrusted `device_name` to `Gtk.Label.set_markup()` (`qui/tools/qubes_device_agent.py:162`) | confirmed (with two factual corrections to finder; see below) | Live bare-metal Qubes OS 4.3.2 (`perf2bm`, KSM off, untouched RPMs `qubes-desktop-linux-manager-4.3.26-1`, `qubes-usb-proxy-dom0-4.3.6-1`, `gtk3-3.24.43-2`) + live temp-copy `set_text()` test (`logs/run.log`, `logs/devagent-shipped.err`, `logs/devagent-patched.err`, `shots/V-G1..V-G3*.png`) + source audit (`5c645d0`, `9d4e53d`) | `bug:low` | tracker only (recommend Claude writer folds 1-line `set_text()` fix + unit test into open `QubesOS/qubes-desktop-linux-manager#366` if revised) | none (not queued; internal evidence in `logs/` and `shots/`) |
| Area 1: `qrexec-policy-agent` without overlays (`FocusStealingHelper`, stacked prompts `R1`, key paths) | confirmed clean (finder test `R1` had a 1.5 s `shot.sh` timing bug; independently re-verified live) | Live bare-metal Qubes OS 4.3.2 (`perf2bm`, `qubes-core-qrexec-4.3.15-1`, `logs/run.log` `V-P1`/`V-P2`) + source audit (`af10573`) | clean | tracker only | none (`logs/run.log`) |
| Area 2: other dom0 UI tools (`policy.Notify`, `qui-domains`, `qui-updates`, `qui-disk-space`, `qui-clipboard`, `qui/utils.py`, `qubes-manager`, `qubes-disk-password-gui`) | confirmed clean for focus stealing / input diversion (note sibling unescaped `set_markup()` in user-opened `qubes_config/global_config/device_attachments.py:747-753,869`) | Source audit on upstream `main` (`af10573`, `5c645d0`, `a12e503`, `c04aa92`) | clean (sibling `device_attachments.py` is `bug:low`, same class as `#366`) | tracker only | none |
| Area 3: `qubes-app-linux-input-proxy` (`qubes.InputMouse` and `qubes.InputTablet`) | confirmed clean (extended finder's `--mouse`-only test to live `--mouse --tablet` and X11 EOF release proof) | Live bare-metal Qubes OS 4.3.2 (`perf2bm`, `qubes-input-proxy-receiver-1.0.47-1`, `logs/run.log` `V-H`, `logs/run_vh2b.log` `V-H2b-mouse`/`V-H2b-tablet`) + source audit (`6a517c4`) | clean | tracker only | none (`logs/run_vh2b.log`, `logs/VH2b-*.log`) |
| Area 4: R4.4 Wayland / VirtIO-GPU (`qubes-gui-agent-wayland`, `qubes-gui-rust`, `qubes-virtgpu-host`) | confirmed clean | Source audit on upstream `main` (`f1d8c10`, `d5fa72c`, `b81683f`) | clean | tracker only | none |

## Key verification findings and corrections to the finder lane

### 1. `INPDIV-01` (`qui/tools/qubes_device_agent.py:162`): confirmed as `bug:low`, with two factual errors in the finder's report corrected

1. **Precondition understated by finder (refuted):** The finder wrote that `[dom0] Device attachment` appears *"only when the user gave two or more qubes an assignment for that device"*. Source audit (`qubesusbproxy/core3ext.py:579-585` `attach_and_notify` and `qubes/ext/block.py:627-633` `attach_and_notify`) and live test `V-G1` (`logs/run.log`, `shots/V-G1-shipped-single-amp-crop.png`) prove it also opens for a **single running qube** with an `--ask` (`ask-to-attach`) assignment, preselecting `default_target=front_names[0]` (`qubes/ext/utils.py:241`).
2. **Markup rendering missed by finder (refuted):** The finder wrote that *"Markup tags in the name were not shown to render in the prompt: dom0 built the test device's description from other fields"* (`"Evil SER123"`). That happened solely because shipped `qubes-usb-proxy-dom0-4.3.6-1` has a typo at `core3ext.py:302` (`self._name = result["serial"] = self._sanitize(untrusted_serial)`, fixed upstream in `b59e15d` / `4.3.8`) which overwrote `self._name` with `untrusted_serial`. Placing markup in field 2 (`manufacturer` / `ID_VENDOR_ENC`) on shipped `4.3.6-1` — or field 2 or field 3 (`name`) on upstream `4.3.8` — passes `USBDevice._sanitize()` (which allows all `string.punctuation + " "` and hex-decodes `\x20`) and `DeviceSerializer.ALLOWED_CHARS_PARAM` directly into `self._device_label.set_markup(device_name)`. Note that `qubes-linux-utils/udev/udev-usb-add-change:19` writes `ID_VENDOR_ENC` and `ID_MODEL_ENC` directly from physical USB string descriptors into `/qubes-usb-devices/*/desc`, so even an uncompromised `sys-usb` forwards a USB device's `iManufacturer`/`iProduct` strings.
3. **Live bare-metal observation (`V-G1`, `V-G2`, `V-G2b`, `V-G3`):**
   - `V-G1` (shipped `4.3.26-1`, single-qube `--ask --port`, `046a:002a`): prompt opened in `+0.350 s` with `e2e-inpdivv-vault` preselected, logged two `Gtk-WARNING` errors (`logs/devagent-shipped.err`), and displayed `Device: qubes.MyOperation` (`shots/V-G1-shipped-single-amp-crop.png`). `Return` at `+0.30 s` was blocked by `FocusStealingHelper` (`prompts open: 1`).
   - `V-G2` (shipped `4.3.26-1`, single-qube `--ask --port`, field 2 `manufacturer` containing `<span foreground="red" size="xx-large"><b>SPOOFED</b></span>&#10;<a href="file:///tmp">Open Details</a>`): rendered large red bold `SPOOFED` (741 red pixels), decoded XML entity `&#10;` into a real newline (growing dialog height from 241 px to 273 px despite `\n` being excluded from `ALLOWED_CHARS_PARAM`), and rendered a clickable blue underlined hyperlink `Open Details` (350 blue pixels, `shots/V-G2-shipped-markup-href-crop.png`). Clicking the link at `(426, 434)` invoked GTK3's default `activate-link` / `gtk_show_uri_on_window()` in dom0 and opened `tmp - Thunar` (`pid=2506`, window `23068679`, `shots/V-G2b-after-link-click.png`).
   - `V-G3` (temp copy `/tmp/e2e-inpdivv-devagent-patched.py` with `set_markup` -> `set_text`, zero RPM edits): both `046a:002a` and the markup/`&#10;`/`<a href>` string rendered as literal single-line plain text (height 241 px) with zero `Gtk-WARNING` (`logs/devagent-patched.err`, `shots/V-G3-patched-amp-crop.png`, `shots/V-G3-patched-markup-crop.png`).
   - Finder's 1-line patch applies cleanly to `qubes-desktop-linux-manager` `main` `5c645d0` (`git apply --check` passed).
4. **Why `INPDIV-01` remains `bug:low` (not `sec`):**
   - `sys-usb` cannot write files to dom0 or read data back from dom0 apps. Auditing every `.desktop` MIME/URI handler in stock Qubes 4.3.2 dom0 (`perf2bm`) shows `file://` links can only open existing dom0 paths in `thunar` (`inode/directory`), `gcr-viewer` (certificates), or `xfce4-panel --add=launcher %u` (`application/x-desktop` confirmation dialog), while `http`/`https`/`mailto` invoke `exo-open` with no browser/mailer configured in dom0.
   - No arbitrary code execution, privilege escalation, or cross-qube confidentiality/integrity breach is demonstrated. `Source:` and `Target:` remain separate sanitized GTK controls, and `Device:` is already attacker-supplied text even when escaped.
   - This matches Qubes maintainers' classification of sibling `QubesOS/qubes-issues#11384` (`P: minor`, `[bug:low]`) and `QubesOS/qubes-desktop-linux-manager#366` (`[bug:low]`).
   - **Duplicate & follow-up recommendation:** Not covered by `#366`'s current diff (`actionable_widgets.py` and `device_widget.py` only). Because non-security submissions are stopped and opening a separate PR in the same repo for the same root cause would fragment review, nothing is queued. If `#366` receives another revision, a **Claude writer lane** should add the 1-line `set_text()` change at `qui/tools/qubes_device_agent.py:162` (plus a unit test in `qui/tests/`, and consider sibling `qubes_config/global_config/device_attachments.py:747-753` which embeds `device.long_name` into `set_markup()`). Verified `qui/decorators.py:324` (`device_hbox`) is unused dead code.

### 2. `qrexec-policy-agent` without overlays: finder `R1` timing bug caught and re-verified clean

- In finder `evidence/run.sh:165-166`, `shot.sh` executed `sleep 1.5` before `at $PT 0.3; k Return`. In finder `evidence/run.log:134-137`, Prompt B focused at `1797582115.31` and `Return#1` fired at `1797582117.144` (`+1.83 s`, immediately approving B and dropping `nopen` from 2 to 1), so the finder never actually tested `Enter` at `+0.3 s` on Prompt B over Prompt A.
- Our independent test `V-P1` (`logs/run.log`) removed `shot.sh` from the critical path and verified:
  - `Enter#1` at true `+0.313 s` after Prompt B focused -> **ignored** (`prompts open: 2`).
  - `Enter#2` at `+1.360 s` -> approved Prompt B (`ALLOWED-e2e-inpdivv-work rc=0`, `prompts open: 1`), returning focus to Prompt A (`PA=56675338`).
  - `Enter#3` at `+0.091 s` after Prompt A regained focus -> **ignored** by Prompt A's restarted 1 s guard (`prompts open: 1`).
  - `Escape` at `+1.463 s` -> cleanly denied Prompt A (`Request refused rc=126`, `prompts open: 0`).
- Also verified `V-P2`: `Down` + `Return` at `+0.455 s` on a no-default-target prompt is blocked by `FocusStealingHelper` (`prompts open: 1`, denied by Escape `rc=126`).

### 3. `qubes-app-linux-input-proxy` (`InputMouse` + `InputTablet`): confirmed clean with expanded live proof

- Source (`input-proxy-receiver.c:486-566`, `protocol.h`) confirms strict capability-bitmap ANDing and per-event filtering, plus disabling any `EV_ABS` axis with `minimum==0 && maximum==0` (`lines 166-170`).
- Live `V-H2b-mouse` (`logs/run_vh2b.log`, `sizeof(DeviceCapsMsg)=1840`): `EV=7`, `KEY=d0000 0 0 0 0`, `REL=3`; `KEY_LEFTCTRL`, `KEY_A`, `KEY_F1`, `ABS_X`, `MSC_SCAN`, `SW_HEADPHONE_INSERT`, `LED_CAPSL` all dropped; zero characters in dom0 sink terminal. `BTN_LEFT` intentionally held at EOF (`XQueryPointer mask=0x100`) was auto-released by Linux uinput on stream close (`BTN_LEFT released, seat count: 0`, `XQueryPointer mask=0x0`), device removed.
- Live `V-H2b-tablet` (`logs/run_vh2b.log`, new coverage beyond finder): `EV=f`, `KEY=c01 d0000 0 0 0 0`, `REL=3`, `ABS=3` (`ABS_X`/`ABS_Y` enabled; `ABS_Z` with `0..0` limits cleanly disabled); `KEY_LEFTMETA`, `KEY_A`, `KEY_ENTER`, `ABS_Z`, `MSC_SCAN`, `SW_HEADPHONE_INSERT`, `LED_CAPSL` all dropped; held `BTN_TOOL_PEN` (`0x140`) and `BTN_TOUCH` (`0x14a`) auto-released (`val=0`) on stream EOF (`XQueryPointer mask=0x0`), device removed. (An initial `V-H-tablet` run in `logs/run.log` used `name[80]` instead of `protocol.h`'s `name[128]`, which shifted `absinfo`; `V-H2b` corrected that to `name[128]` / 1840 bytes and confirmed `ABS=3`.)

### 4. Other dom0 UI tools and R4.4 Wayland / VirtIO-GPU: spot-checks confirm `covered-clean.md`

- Verified `qrexec_policy_agent.py:628-665` (`policy.Notify` escapes `rpc`, `source`, `target` with `GLib.markup_escape_text()`), `qui/utils.py:78-89` (`html.escape()` on exception text), `qubes-manager/qubesmanager/qube_manager.py:1322-1373` (`on_domain_*` handlers update cache/table only), `qubes-disk-password-gui` (user-launched only).
- Verified `qubes-gui-agent-wayland/cbits/qubes_input.c:283-325` (`XCB_FOCUS_OUT` deactivates toplevels, destroys focused popups with `wlr_xdg_popup_destroy`, and clears seat focus) and `cbits/qubes_wayland.c:394-404,481-488` (guest-only popup parenting). Verified `qubes-gui-rust` and `qubes-virtgpu-host` contain no cross-qube input routing.

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, `GITHUB-SNAPSHOT` (`QubesOS__qubes-desktop-linux-manager__366.json/.diff`, `QubesOS__qubes-issues__11384.json`), tracker `audit/tcb/historical-qsb-gap-components.md`, and prior exclusions (`#6768`, `#193`, `#3267`, `#2311`, `#6347`, `#8672`, `#10206`, `#10848`, `#4986`). `INPDIV-01` was noted in first-pass tracker notes (`audit/tcb/historical-qsb-gap-components.md:71`) as a sibling sink to `#366`, is not in `#366`'s diff, and has no open or closed duplicate PR/issue of its own.

## Host hygiene (`perf2bm`)

- Bare-metal Qubes OS 4.3.2 (`boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8`, kernel `6.18.66-2.qubes.fc41.x86_64`, Xen `4.19.6`, KSM `run=0`).
- Serialized under `/root/e2e/LOCK` and `/root/e2e/LOCK.display`; start/end entries logged in `/root/e2e/SWAP.log`; both locks verified free afterwards.
- Zero installed RPM files modified (`rpm -V qubes-desktop-linux-manager qubes-core-qrexec qubes-input-proxy-receiver qubes-usb-proxy-dom0` all clean).
- Temporary policy `/etc/qubes/policy.d/10-e2e-inpdivv.policy`, temp copy `/tmp/e2e-inpdivv-devagent-patched.py`, sink file, and all three throwaway qubes (`e2e-inpdivv-att`, `e2e-inpdivv-vault`, `e2e-inpdivv-work`) removed (`throwaway qubes left: 0`). Stock `/usr/bin/qubes-device-agent` restarted detached holding no locks; unrelated running qubes (`e2e-x11-obs`, `e2e-x11-vic`) untouched.

## Model attribution (from transcripts)

- **Finder lane (`EXP-INPUT-DIV-DOM0-TOOLS-20261218`):** `anthropic/claude-opus-5-5` (71/71 assistant messages; 0 refusal fallbacks).
- **Verifier lane (`EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver`):**
  - Source audit, duplicate checks, live test execution (`V-G1..V-G3`, `V-P1..V-P2`, `V-H`, `V-H2b`), screenshot inspection, and report writing: `ai-gateway/gemini/gemini-4-neon` (primary; 51+ completed assistant turns, 1 turn stopped by `content_filter`).
  - Intermediate socket/screenshot helper checks and live-prep turn during retry fallback: `ai-gateway/gemini/gemini-4-carbon` (2 assistant tool turns; 1 turn stopped by `content_filter`).
  - `ai-gateway-anthropic/claude-opus-5-5`: 0 completed turns (1 fallback attempt rejected immediately with provider ToS error before returning any content or tool call; control returned to `ai-gateway/gemini/gemini-4-neon`).
  - Cross-family independence verified: 100% of completed verifier work ran on Google Gemini 4 vs 100% of finder work on Anthropic Claude Opus 5.5.
