# EXP-U37-04-KIND: Classification review of EXP-U37-04 (SecureDrop Workstation composite USB attach)

skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, qubes-maintainer-review 2026-12-15T04:29:12Z

## Verdict

`KIND: [sec:mid]` (written to `KIND.md`).

EXP-U37-04 meets all four security grounds under SecureDrop Workstation's documented threat model and Qubes OS's USB isolation assumptions, with `mid` priority. The finder (`EXP-U37`) had rated it `[bug:low]` only because `sd-devices` timed out before starting and no keystrokes were seen inside `sd-devices`. The verifier (`EXP-U37-ver`) closed that gap live, showing unprompted auto-attach from `sys-usb` to `sd-devices`, blank-password login on `getty@tty1` as `user`, and passwordless `sudo -n id` producing `uid=0(root)`.

## Independent checks performed

- Read `EXP-U37-ver/SUMMARY.md`, `proof-for-publish/freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/README.md`, `planned/sdw-usb-attach-composite-keyboard.mail.txt`, `tracker-notes/qubes-core-agent-getty-tty1-gate.md`, `JUDGE-QUEUE/items/EXP-U37-ver-sdw-usb-composite-keyboard.json`, all `logs/lab/f04*`, `setup.log`, `final.log`, `grsec-kernel-package-offline.log`, `template-debian-13-minimal-offline.log`, and the gadget/typing scripts (`gadget.sh`, `hidtype.py`, `hidtype2.py`, `f04b.sh`, `f04d.sh`).
- Read `EXP-U37/SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-04/report.md`, `finding-04/poc/*`, `finding-04/patch/04-usb-attach-reject-composite.patch`, and `live-logs/07-attacker-sd-devices.log`.
- Cloned and read `freedomofpress/securedrop-workstation` (`README.md#threat-model`, `SECURITY.md`, `files/securedrop-usb-attach.py`, `files/31/32/36-securedrop-*.policy`, `securedrop_salt/sd-base-template*.sls`, `fpf-apt-repo.sls`, `sd-devices*.sls`, `sd-printers.sls`, `sd-viewer-files.sls`, `sd-workstation.top`, `securedrop_manage/usb.py`, `tests/test_vm_sd_devices*.py`) and `freedomofpress/securedrop-workstation-docs` (`workstation_architecture.rst`, `securing_workstation.rst`, `provisioning_usb.rst`, `hardware.rst`, `prepare.rst`, `submissions.rst`, `backup.rst`, `upgrade_to_qubes_4.3.rst`, `faq.rst`, `known_issues.rst`).
- Fetched and read SecureDrop's core threat model (`https://docs.securedrop.org/en/stable/threat_model/threat_model.html`), SecureDrop Workstation whitepaper (`https://securedrop.org/whitepaper.pdf`), SecureDrop's `GHSA-mp93-xwqc-7rm5` advisory (`https://securedrop.org/news/advisory-compromised-qube-could-attach-any-device/`), release notes (`1.7.0`, `1.9.1`), Qubes OS `usb-qubes.html` and `device-handling-security.html`, commit `4e17228f2077996dc7e516d753cd3ba58b6c0436`, and saved upstream threads `#1481`, `#1317`, `#1503`, `#1238`, `#1921`, and `#1994`.
- Unpacked and inspected live packages from `https://apt.freedom.press` (`securedrop-workstation-config` `1.8.0+trixie`, `securedrop-workstation-viewer` `1.8.0+trixie`, `securedrop-export` `1.8.0+trixie`, `securedrop-workstation-grsec` `6.18.59-1-grsec-workstation-1`, and `/boot/config-6.18.59-1-grsec-workstation` from `linux-image-6.18.59-1-grsec-workstation`), confirming no package or Salt state masks `getty@tty1`, locks `user`, or disables `usbhid`, and confirming `securedrop_export/archive.py` passes `encryption_key` in `metadata.json` to `sd-devices`.
- Checked `/srv/qubes-lab/repos/qubes-core-agent-linux` directly on `aws` (`vm-systemd/getty@tty.service.d/30_qubes.conf` and `debian/qubes-core-agent.preinst`), confirming both the systemd drop-in name mismatch and the `upgrade` `passwd --delete` step (`QubesOS/qubes-issues#1130`).

## Caveats and pre-submission recommendation

- Before emailing `security@freedom.press` (still held under `JUDGE-QUEUE/items/EXP-U37-ver-sdw-usb-composite-keyboard.json`), booting `linux-image-6.18.59-1-grsec-workstation` live on a full `sdw-admin --apply` `sd-devices` qube would eliminate the residual offline-only check on `GRKERNSEC_MODHARDEN` and `paxctld`.
- Note on fix scope: whole-device USB passthrough (`devices["usb"].attach`) lets a malicious USB device or compromised `sys-usb` switch descriptors on re-enumeration after attach, so a durable fix needs both composite-device rejection in `securedrop-usb-attach.py` and in-guest hardening (masking `getty@tty1`, locking `user`, or blacklisting `usbhid` in `sd-devices`/`sd-printers`) or moving away from whole-device USB auto-attach (`#1481`).

## Models and cross-family attribution

Checked directly from session transcripts on `aws2`:

- **This lane (`EXP-U37-04-KIND`, `/srv/lanes/EXP-U37-04-KIND/out.jsonl`, `lane.conf`: `openai/gpt-6.3-astra max`, `exclude_family: anthropic`):**
  - Initial skill/rule loading and first log reads: `openai/gpt-6.3-astra` (12 assistant messages: 11 `toolUse`, 1 `error` usage-policy refusal).
  - Refusal-fallback evidence audit, upstream docs/package/grsec-config inspection, transcript check, classification verdict (`KIND.md`), and this `SUMMARY.md`: `ai-gateway/gemini/gemini-4-neon` (thinking xhigh; 20+ assistant messages through completion).
  - No code, patch, public prose, tracker advisory, proof README, or queue item was written or modified; only internal lane verdict notes (`KIND.md`, `SUMMARY.md`, `STATUS`) were created.
- **Verifier (`EXP-U37-ver`, `/srv/lanes/EXP-U37-ver/out.jsonl` and `/root/.omo/agent/sessions/--srv-lanes-EXP-U37-ver--/`):**
  - 244 assistant messages exclusively on `anthropic/claude-opus-5-5` (100% Anthropic family; an earlier 4-minute session had 11 `anthropic/claude-fable-5-2` + 9 `ai-gateway-anthropic/claude-fable-5-2` 503 errors with no work done).
- **Finder (`EXP-U37`, `/srv/lanes/EXP-U37/out.jsonl` and `/root/.omo/agent/sessions/--srv-lanes-EXP-U37--/`):**
  - Across both session files: 323 assistant messages on `ai-gateway/gemini/gemini-4-neon`, 105 on `ai-gateway/gemini/gemini-4-carbon`, and 290 on `ai-gateway-anthropic/claude-opus-5-5` (`out.jsonl`: 143 / 105 / 290). For `finding-04`, initial exploration ran on Gemini 4 Neon/Carbon and the write-up (`[bug:low]`) ran on Claude Opus 5.5.
- **Independence assessment:** This review (`ai-gateway/gemini/gemini-4-neon`, Google family) is cross-family relative to `EXP-U37-ver` (`anthropic/claude-opus-5-5`, Anthropic family), which discovered the `getty@tty1` + blank-password + `sudo` root chain and upgraded EXP-U37-04 to `[sec:mid]`, satisfying `exclude_family: anthropic`. Because Google Gemini also took part in the earlier finder lane `EXP-U37` (which had rated 04 `[bug:low]`) and OpenAI (`gpt-6.3-astra`) declined before rendering a verdict, this overlap is recorded explicitly here.

## Cleanup

No labs, VMs, or other lanes' files were touched. Local scratch clones, downloaded `.deb` packages, and temporary copies under `/srv/lanes/EXP-U37-04-KIND/tmp/` are removed before writing `STATUS`.
