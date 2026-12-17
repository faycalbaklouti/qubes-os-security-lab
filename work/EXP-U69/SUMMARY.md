# EXP-U69 summary: Linux Xen back ends after XSA-544 to 547 (6.18.68 and 7.3.9)

Status: done. This resume (17 Dec, 14:27 to about 16:45 UTC) ran the dynamic part that the first pass had left open. It ran on Claude Opus 5.5; the first pass, which did the source audit, ran on Gemini 4 Neon.

The main result is a new xen-netback teardown race (finding-01). A zerocopy completion can call `wake_up()` on a queue that the sender's disconnect has already freed. The completion runs unprotected only when a net qube forwards traffic between qubes, which in Qubes is opt-in (the documented inter-qube rule). There, on the shipped kernel, it runs in the receiving vif's RX thread with preemption enabled. With a test-only delay holding the two-statement gap open, the freed queue is written to and the net qube panics, both on bare-metal Qubes OS 4.3.2 and in a Xen test system. The proposed fix (an RCU read-side section around the decrement and the wake-up) stops it under the same delay. Unmodified code did not crash. A planned bug report for the Xen security team is ready in `finding-01/planned/`; it is not queued (see Next steps).

Finding-05 (RX threads spinning at full CPU after a frontend is disabled) reproduced in three arms; it is DoS only and stays in the tracker. Finding-02 (pciback) is downgraded from `sec:mid` to `bug:low`, because no memory is freed under the racing work item on the default path. The other findings were re-read; they are tracker notes, rewritten by Claude.

## Findings

| ID | Finding | Tag | Boundary | Default or opt-in | Evidence tier | Result | Route |
|---|---|---|---|---|---|---|---|
| 01 | xen-netback: zerocopy completion wakes the dealloc thread of a freed queue | `sec:low` (Xen practice, XSA-544 class); Qubes view: net-qube crash, not a QSB | qube -> net qube kernel | opt-in (inter-qube forwarding or bridging) plus an unforced preemption | bare-metal trace on stock code; bare-metal three arms and Xen test system three arms with a test-only delay; stock arm | delay: write to freed queue, oops, panic (4 of 4 delayed runs); delay + fix: 0 of 60 cycles; fix alone: 0 of 30; stock: 0 of 30 | hold for EXP-U69-ver and a GPT 6.3 Astra cross-check, then mail security@xenproject.org alone, no embargo |
| 05 | xen-netback: after a frontend is disabled, the RX threads of its other queues spin | `bug:low` | DoS only | default multi-queue | Xen test system, three arms | stock 1,006 ticks per 10 s (one CPU), fix 0, stock again 1,006 | tracker note |
| 02 | xen-pciback: a PCI operation can still run on a device that dom0 is detaching | `bug:low` (was `sec:mid`) | none shown | dom0-initiated detach | source | not run | tracker note |
| 03 | xen-scsiback: completion can wake the teardown waitqueue after `kfree(info)` | `bug:low` | guest -> backend, non-Qubes hosts only | not used by Qubes | source | not run | tracker note |
| 04 | xen-netback: TCP GSO type on a UDP packet reads a stray header byte | `bug:low` | none | default | source | not run | tracker note |
| 06 | xen/privcmd: ioeventfd indexes past its single ioreq page | `bug:low` | none (same-domain root) | compiled out in Qubes | source | not run | tracker note; R4.4 virtio work is EXP-U70's |
| 07 | xen-blkback: rings share the barrier drain flag | `bug:low` | none (guest's own ordering) | default | source | not run | tracker note |
| 08 | smaller error-path defects (restore_pirqs and others) | `bug:low` | none | various | source (restore_pirqs re-checked) | not run | tracker note |

Reports: `finding-NN/report.md` (Claude rewrites; the Gemini versions are kept as `report.gemini.md`). Machine-readable: `findings.json`. Checks that held: `covered-clean.md` (section "Resume of 17 Dec 2026").

## Finding-01 evidence

| Tier | Run | Result |
|---|---|---|
| Bare metal, stock, trace | kprobe on `xenvif_zerocopy_callback()` in a throwaway net qube on the shipped VM kernel 6.18.66-2, 20,000 datagrams per phase | local delivery and default-firewall drop: 20,000 of 20,000 in softirq. Inter-qube rule: 20,000 of 20,000 in `vif4.0-q0-guest` (RX thread), preempt count 0 |
| Bare metal, three arms | same net qube kernel with only `xen-netback.ko` swapped for test builds (6.18.66 + shipped XSA-546 patch + 300 ms delay, and + fix); storm of 30 disconnect cycles | arm 1 delay: `Oops: 0002`, `Kernel panic` in cycle 1. Arm 2 delay + fix: 30 cycles, 1,500 delayed completions, clean. Arm 3 delay: same oops and panic in cycle 1 |
| Xen test system, three arms + stock + fix alone | Xen 4.19.6-9 in QEMU/KVM, PV dom0 on Linux 6.18.68 + Qubes stable-6.18 patches with KFENCE, lockdep, DEBUG_LIST, DEBUG_OBJECTS, DEBUG_VM; netback in dom0 routes between three PV guests | stock: 30 cycles clean. Delay: fault at the first disconnect. Delay + fix: 30 cycles, 1,829 delayed completions, clean. Delay again: fault at the third cycle. The proposed fix alone, no delay: 30 cycles, all bursts sent, no oops, BUG or WARNING |

A first lab run with a 10 ms delay (8 cycles, 2,597 delayed completions) hit nothing, because the queue is freed only after the last queue of the sender has drained and two grace periods have passed. Logs: `finding-01/poc/logs/` (lab), `finding-01/poc/bare-metal/` (bare metal), harness and builds in `finding-01/poc/harness/`, prototype fix in `finding-01/patch/fix.patch`. The proof folder for publication is `proof-for-publish/torvalds__linux__xen-netback-zerocopy-teardown/` (README by Claude Opus 5.5; qube names mapped to roles, no host names; the folder passes the tracker's check-ignore).

## Hosts and versions

| Host | Role | boot_id | Versions | KSM |
|---|---|---|---|---|
| aws (lab host) | kernel builds in a Fedora 41 container, Xen test system in QEMU/KVM | 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 | QEMU from Ubuntu, L1 Xen 4.19.6-9 (R4.3 security-testing), L1 dom0 boot_ids in each arm's `run.log` | off (`/sys/kernel/mm/ksm/run` = 0) |
| perf2bm (bare metal) | completion-context trace and three arms, throwaway qubes only | e9a577f1-113b-43c8-89f9-a1968ce39ff8 (unchanged before and after) | `xen-hypervisor-4.19.6-9.fc41`, dom0 kernel 6.18.66-2, `kernel-qubes-vm-6.18.66-2`, `qubes-core-dom0-4.3.53-1` | off |
| perf3bm | not used: still on `xen-hypervisor-4.19.6-7`, below the orchestrator's 4.19.6-9 bar; perf2bm was updated | 7824a2b8-eb42-41a8-83e8-a7c58072aefd | 4.19.6-7 | off |
| aws3, aws4, e2e1 | not used: ssh timed out at 14:33 UTC | - | - | - |

Kernel sources: `linux-6.18.68.tar.xz` sha256 9d7f704852de64d324b3583de3c639762895dfb4a00ef788a7109ac6591e340b, `linux-7.3.9.tar.xz` 0b4e36affa68dcfe85fee4575e1760060fbf5d47b1794d63f9509c1a5dcc34ae, `linux-6.18.66.tar.xz` ec20b4abccab56c0656ae93aa869d650b3436edb6a88cf557b66fb44911811a9; qubes-linux-kernel stable-6.18 bca48be27d32 (6.18.68-1, all 19 patches applied), 733174787f5f (6.18.66-2). The old BRIEF sends builds and nested VMs to aws3 or aws4; both were down, and the round-5 notes name the rebuilt aws as the KVM lab host, as EXP-U70 also used it.

## Next steps (for the orchestrator)

- Finding-01: the planned mail (`finding-01/planned/mail.txt`, plan and council record next to it) goes to security@xenproject.org alone once EXP-U69-ver confirms it. Because this resume and the verifier are both Claude, the judge rule asks for a cross-family check (GPT 6.3 Astra, or a `-XFAM` lane) of the dynamic evidence first. `finding-01/planned/queue-item-draft.json` is a ready `mail` item; it was not put into `JUDGE-QUEUE/items/`. `PROOF_URL` in the mail is the permalink of the proof folder once published.
- Tracker notes for 02 to 08 are ready to publish as they are.

## Model record

| Step | Model (from the transcripts) |
|---|---|
| Source audit, invariants, first verdicts and PATCH-SPEC files (first pass, 01:55 to 02:30 UTC) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`), 100% of turns per its own record |
| Source re-check of 01 to 08, completion-context analysis, downgrade of 02 | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; this resume's transcript `/srv/lanes/EXP-U69/out.jsonl` on aws2 has 707 of 707 assistant messages from it, no refusal fallback) |
| Bare-metal trace, lab, kernel builds, test builds, harnesses, all arms | Claude Opus 5.5 |
| Prototype fixes (finding-01 `fix.patch`, finding-05 `fix05.patch`) and test patches | Claude Opus 5.5 |
| Tracker notes, proof README, planned mail, this summary | Claude Opus 5.5 |
| Council on the mail plan and text | critic GPT 6.3 Astra (`openai/gpt-6.3-astra`) |

Independence: the scheduled verifier EXP-U69-ver is Claude Opus 5.5, the same family that did the dynamic work, the fixes and the texts in this resume. For finding-01 and finding-05 it is not an independent check; a GPT 6.3 Astra review of the evidence is the third-family check the rules name. For the source findings that Gemini made, a Claude verifier is independent of the finder, but this resume already re-read them on Claude.

## style-check

All texts pass with 0 FAIL (`--kind issue` for reports and README, `--kind mail` for the mail). The WARNs and the answer to each kind:

- W11 identifier density (finding-01 lines 13, 14, 53; 02, 03, 04, 05, 06, 07, 08 in their "Where it is" sections; README line 3): kept, because these lines exist to point a reader at the exact functions and they sit in the code-location section, not in the lead.
- S6 long sentence (finding-01 lines 19, 29, 53, 57; README lines 33, 37, 44, 45; 04, 05 and 06 single lines): the remaining ones each carry one cause-and-effect chain (for example "the queue is freed only after the last queue has drained and two grace periods have passed"); splitting them further would separate the cause from its effect.
- S6 on the disclosure lines (01, 04, 05 and README): the disclosure is one sentence by rule.
- W12 possessive and S11 parenthetical (a few lines): left where the alternative reads worse ("the RX thread of the receiving vif of the sender").

## Cleanup

- perf2bm: throwaway qubes `e2e-exp-u69-net/-a/-b` (trace) and `e2e-exp-u69-bn/-ba/-bb1/-bb2` (arms) removed, 0 left; START and END lines in `/root/e2e/SWAP.log`; `/root/e2e/EXP-U69` removed; no dom0 package, file, kernel or pref changed (no lock needed), dom0 boot_id unchanged. The first trace run aborted on a script error and the second run reused and then removed its qubes, so SWAP.log has two START lines and one END line.
- aws: the Xen test VM is stopped, the lane's podman images and `/srv/e2e/EXP-U69` (build trees, images, sources) removed at the end; sources, scripts, patches and logs needed to rerun are in the lane dir.
