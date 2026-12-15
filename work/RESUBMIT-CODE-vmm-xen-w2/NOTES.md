# Lane notes: RESUBMIT-CODE-vmm-xen-w2

Session model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; family.note: the writer gate replaced Fable 5.2 with Opus 5.5 at 2026-12-15T14:13:24Z).
Host check: aws2 hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330.

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T14:18:54Z
guide read: qubes-vmm-xen (references/repos/qubes-vmm-xen.md 3ccb278c, families/packaging-system.md 21ae902a) 2026-12-15T14:18:54Z

2026-12-15T14:32:00Z route change: the retry engine moved this session from anthropic/claude-opus-5-5 to ai-gateway-anthropic/claude-opus-5-5 (same model, Anthropic family).
2026-12-15T14:47:08Z host check: this lane host ("aws2" in the brief) is the same machine as ssh aws4 (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330, 32 vCPU, /dev/kvm), so CPU-heavy work here counts against aws4's capacity.
2026-12-15T15:11:49Z lab: booting private nested Qubes OS 4.3.2 lab rcvxw2 on aws3 (CAPACITY OK 4/5 labs, load 11.3/24, need 13G); remove it before stopping.
2026-12-15T16:52:58Z lab: private lab rcvxw2 on aws3 stopped (QEMU killed, dom0 was wedged by the last stock run) and deleted with my runs dir; no VM, container or qube of this lane is left.

## Duplicates (checked 2026-12-15 14:2x UTC)
- tracker docs/submissions.md lists #224 and #226 once each, plus qubes-issues#11354; JUDGE-QUEUE (items, claimed, done, held, held-archive, held-released, prejudge, verdicts) has no item for either PR. Not duplicates; work continues on the open PRs.

## One place per idea (C3.7)
- PR 224: malloc()/calloc() of struct libxenvchan: 2 places on base, 2 on head; unmap guards in libxenvchan_close(): 0 on base, 0 on head (the PR had 2).
- PR 226: "return" exits inside the locked switch of the createdomain case: 3 on base, 0 on head; "ret = <err>; ... break;" exits there: 1 on base, 4 on head (the do_domctl() idiom, not a copy).

## Size (C3.1, C6.4)
- PR 224 git diff --shortstat origin/main: PR head 2 files changed, 82 insertions(+); revision 2 files changed, 48 insertions(+) (47 of them are the format-patch file; its code change is 1 line).
- PR 226 git diff --shortstat <base>: PR head 1 file changed, 15 insertions(+), 12 deletions(-); revision 1 file changed, 7 insertions(+), 4 deletions(-).

## Warnings answered
- proof README 224, W11 on "Branch tested: tree ...": the line exists to name the tree hash and base commit exactly.
- proof README 224, W11 on "It runs qrexec-client -d work user:true ...": the exact command is what a reader needs to repeat the run.
- commit-msg 226 (rev226b): 0 warnings. commit-msg 224 (rev224): 0 failures; the "libxenvchan:" prefix warning of the old subject is gone with the new subject.

## Runs (private lab rcvxw2 on aws3, removed at 16:52 UTC)
- 10 dom0 boots: official 4.19.6-7 (explicit, exhaust), 224 arms on boot 3, rev226 on -7 (explicit, lifecycle, exhaust), stock rebuild -7 (explicit, exhaust), stock8 (lifecycle, explicit, qvm-start), merge8 (explicit, qvm-start, lifecycle, exhaust), merge8 fresh (exhaust), stock8 fresh (exhaust).
- Council: the first plan rounds were killed at 15:58 UTC by my monitor deadline (a monitor deadline kills the watched command) while they waited for critic slots; only the 226 GPT 6.3 Astra critique had finished (saved in council/RESUBMIT-CODE-vmm-xen-w2-226/round-1-killed/). Restarted at 16:20 UTC as background sessions.
