# ARCH-XORG26-20261218 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (read), qubes-maintainer-review (not needed: no posting) 2026-12-18T09:12:09.793Z
guide read: qubes-gui-agent-linux 2026-12-18T09:12:09.793Z
guide read: qubes-builder-archlinux 2026-12-18T09:12:09.793Z
model: anthropic/claude-opus-5-5 (PI_MODEL), writer gate: Fable unavailable at start
host: aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636)

## Duplicate check (09:12-09:19Z)
- Ours: tracker docs/submissions.md at 83bd2b05 (06:03Z), JUDGE-QUEUE items/claimed/done/held/parked, GITHUB-SNAPSHOT INDEX (taken 08:54Z): nothing about xorg-server 26 / X-ABI; our only gui-agent-linux item is the unrelated #280 (perf).
- GitHub (anonymous): #282 open, 0 comments, 0 reviews, no cross-references; no qubes-issues issue since 10 Dec mentions xorg; X-ABI hits are the closed #7048/#7166/#7098 and open #6333; qubes-gui-agent-linux since 10 Dec: #280 (ours), #281 (vulkan, unrelated), #282; qubes-builder-archlinux: none.
- Context found: QubesOS/openqa-tests-qubesos#69 (closed): marmarek saw the module ABI errors in openQA against Arch testing (16-17 Dec) and wrote that gui-agent-linux needs a rebuild; besendorf found 26.1.0-1 advertised old ABIs; Arch fixed that in 26.1.0-2 ("dynamically define ABI provides"), -4 reached [extra] 18 Dec 01:36Z.
- Verdict: not a duplicate; #282 is the packaging fix, no issue exists.
