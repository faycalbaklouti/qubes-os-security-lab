# ENTRY-XEN-20261217-ver2 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T22:03:55Z
model: anthropic/claude-opus-5-5 (PI_MODEL / PI_PROVIDER=anthropic), Claude family
host: aws2 (qubes-lab-aws2)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-17T22:03Z (no repository code edited, so no repo guide needed)
hosts and boot_ids:
- aws2 lane host (qubes-lab-aws2)
- aws lab host boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 (lane dir, private R4.4 overlay)
- perf2bm boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8 (cleanup, R4.3 control, XTF reruns; KSM off)
- nested R4.4 dom0 boot_id 2a470b50-5cf6-4b01-8848-acf6ae3e5d7a (Qubes 4.4.1 Rdevel, xen 4.22.0-1.18; KSM off)
aws3, aws4, e2e1: SSH timed out at 22:08Z, so no lab-capacity.sh run there; aws has no lab-capacity.sh, manual check: 62 GB available, 32 vCPU, load 5-8
perf3bm busy (Windows HVM and other lanes' qubes), amd1bm busy (another lane's reboots): not used
model: every assistant message anthropic/claude-opus-5-5, no refusal fallback
