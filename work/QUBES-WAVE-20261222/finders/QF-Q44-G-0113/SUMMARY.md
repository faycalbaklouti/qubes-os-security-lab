# Audit Summary — Chunk Q44-G-0113

- **Chunk**: `Q44-G-0113` (`tree: r44`, `class: G`, 432 lines across 3 files)
- **Files**:
  - `qubes-core-admin/qubes/ext/utils.py` (lines 1–263, 6 functions)
  - `qubes-core-admin/qubes/ext/vm_config.py` (lines 1–85, 3 functions)
  - `qubes-core-admin/qubes/ext/windows.py` (lines 1–84, 2 functions)
- **Comparison tree (`r43`)**: All three files are byte-identical in `r43` and `r44`.
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0113 LEDGER.tsv` -> `OK Q44-G-0113 rows=11` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions**: `11`
- **clean**: `6` (`detach_attached_devices_on_shutdown`, `compare_device_cache`, `confirm_device_attachment`, `VMConfig.on_domain_qdb_create`, `VMConfig.on_domain_feature_set`, `VMConfig.on_domain_feature_delete`)
- **lead**: `5` (`device_list_change`, `resolve_conflicts_and_attach`, `_do_confirm_device_attachment`, `WindowsFeatures.qubes_features_request`, `WindowsFeatures.on_domain_create_on_disk`)
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence (`FINDINGS.md`, 4 leads across 5 lead functions)

### High Confidence (2)
- **`LEAD Q44-G-0113-01`** (`qubes-core-admin/qubes/ext/utils.py:110`, also `:154-174`, `:250-257`; sibling in `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py`): Unbounded concurrent device confirmation prompt flood, 10 Hz indefinite polling / FD exhaustion in dom0/GuiVM, missing cancel-on-remove, and `autoattach_locks` bypass / TOCTOU race triggered by rapid QubesDB device toggles from a compromised USBVM or block backend VM.
- **`LEAD Q44-G-0113-03`** (`qubes-core-admin/qubes/ext/windows.py:27`): Compromised StandaloneVM or TemplateVM can abuse default-allowed `qubes.FeaturesRequest`/`qubes.NotifyTools` (`os=Windows`, `qrexec=1`) to unilaterally enable `stubdom-qrexec` and `audio-model=ich6` (switching HVM stubdom to full QEMU with Intel HDA/PulseAudio/libusb), set `timezone=localtime` (leaking dom0 local timezone despite `anon-timezone`), force `rpc-clipboard=True`, set `qrexec_timeout=6000` (inherited by child AppVMs/DispVMs), and disable `maxmem=0` (or raise `QubesVMNotHaltedError` mid-handler on running non-hotplug VMs).

### Medium Confidence (2)
- **`LEAD Q44-G-0113-02`** (`qubes-core-admin/qubes/ext/utils.py:49`, also `:71-79`; root input in `qubesusbproxy/core3ext.py:363-391`, sibling in `qubesusbproxy/utils.py`): Any running qube can write `/qubes-usb-devices/<port>/connected-to` in its own QubesDB to spoof `device-attach:usb` and `device-detach:usb` events onto arbitrary victim VMs (including `dom0` and `vault`) in `qubesd` and `admin.Events` listeners (`qui-devices`).
- **`LEAD Q44-G-0113-04`** (`qubes-core-admin/qubes/ext/windows.py:66`): A compromised TemplateVM can flip `features["os"] = "Windows"` via default-allowed `qubes.FeaturesRequest` so `on_domain_create_on_disk` silently clones the TemplateVM's `private` volume into every newly created AppVM's persistent `private` volume at creation time (persisting attacker `/rw` payloads even before boot or across template changes) and directly calls `Volume.import_volume` bypassing `Storage.import_volume`'s running-source safeguard.

### Low Confidence (0)
- None.
