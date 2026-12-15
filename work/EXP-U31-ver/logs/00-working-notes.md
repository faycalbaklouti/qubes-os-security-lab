# EXP-U31-ver working notes (local scratch; survives model switches)

Host: qubes-lab-aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lane started 2026-12-14T18:12:39Z.
Deliverable dir (not created yet at 19:45Z): aws:/srv/qubes-lab/runs/completion-20261212/EXP-U31-ver/

## Model attribution so far
- 18:12-19:39Z: only intake reading happened (several declined turns on opus-5-5, retries on fable-5-2 and gpt-6.3-astra). No lab resource was created, nothing with side effects ran.
- From 19:39Z: anthropic/claude-fable-5-2 (refusal fallback) does the work below unless noted.

## Inputs read (19:39-19:50Z, fable-5-2)
- prompt.md, family.note, finder SUMMARY.md, findings.json, 4 reports, covered-clean.md, INTERNAL-BUILD-SPEC.md
- rules: EXP-RULES, PROOF-RULES, CLARITY-RULES, BRIEF (hosts/labs), ISSUE-FIX-RULES section 3 (private lab recipe), JUDGE-QUEUE README
- JUDGE-QUEUE at aws:/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE (items/claimed/done/held)
- Related earlier items seen: qubes-issues#11329 (self-closed, kernel 6.18.64 usbip ISO bounds), #11326 (self-closed), queue items GX-net3-xen-netfront-rx-double-read, USBIP-YL-reply, IF4-usb-proxy-port-lock-11120, T6-live-stubdom-xen-pt-patch0005

## Helpers (js kernel; redefine after reset)
- sh(cmd, timeout) -> tool.bash text
- aws(cmd, timeout, host="aws") -> writes cmd to a temp script and pipes it to `ssh <host> bash -s`

## Progress log
