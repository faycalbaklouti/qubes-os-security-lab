# qubes-vmm-xen#226: a failed domain creation leaves the domctl lock held

On R4.3, one failed domain creation can hang every later qube start until dom0 reboots. With the hypervisor as shipped and with `release4.3` built as is, the next domain creation after a failed one didn't return within 20 seconds. On `release4.3`, `qvm-start` then didn't start a qube within 120 seconds. With the commit of this PR, the next creation returned at once, and the qube started. The runs used Qubes OS 4.3.2 in a virtual machine, and the full output is in [traces/](traces/).

The cause is in patch 1011, which makes Xen hand out domain IDs in sequence. Its createdomain code in `do_domctl()` has three error exits: an explicit domain ID, no domain IDs left, and a domain ID that is still in use. Each returns before the function releases `domctl_lock`. Once one of them runs, every later domctl that needs the lock waits forever. The commit sets `ret` and leaves with `break` on those three exits, so the normal unlock runs.

The pull request is [QubesOS/qubes-vmm-xen#226](https://github.com/QubesOS/qubes-vmm-xen/pull/226), for [QubesOS/qubes-issues#11354](https://github.com/QubesOS/qubes-issues/issues/11354). The branch is one commit on `release4.3` `b65c59ed05bc` (4.19.6-8), tree `4e0ce03140b6cd7158336905a6c688f6b7093753`, and the PR's head `d685ce4c` has that tree. On 18 December 2026 the PR was open, with no review. The patch 1011 file used for the fixed build, [build/1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch](build/1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch), is byte for byte the version of the branch.

`release4.3` has since moved to 4.19.6-9 (`60777e871b5a`), which adds only the XSA-552 patches 0513 and 0514. They don't touch `xen/common/domctl.c`, and the branch merges into 4.19.6-9 without conflicts. That merge wasn't built or booted.

## Result

| Check | stock | as is | fix |
|---|---|---|---|
| explicit domain ID 5, then a locked creation | -22, no return in 20 s | -22, no return in 20 s | -22, then create 0 and destroy 0 |
| domain IDs used up, then a locked creation | -12, no return in 20 s | -12, no return in 20 s | -12, then -12 again at once |
| `qvm-start` after the explicit trigger | not run | exit 124, not started after 120 s | exit 0, the qube runs |

The columns are the xen-hypervisor package in dom0: "stock" is the shipped `4.19.6-7.fc41`, "as is" is `release4.3` `b65c59ed` built without changes, and "fix" is `release4.3` built with this commit. The locked creation is a plain `XEN_DOMCTL_createdomain`. No return within 20 seconds means the lock is still held. The fixed build also passed a full qube lifecycle (create, start, `qvm-run`, shutdown, remove) after the trigger. The unpatched 4.19.6-8 build passed the same lifecycle before its trigger.

### The decisive lines

`release4.3` built as is ([traces/run-reverted8-explicit.log](traces/run-reverted8-explicit.log), [traces/run-reverted8-qvm-start.log](traces/run-reverted8-qvm-start.log), [traces/run-reverted8-exhaust.log](traces/run-reverted8-exhaust.log)):

```
-- xen-hypervisor-4.19.6-8.fc41.rcw2stock8.x86_64; /boot/xen-4.19.6.gz sha256 79c2605c4a3f696a; rpm -V xen-hypervisor: clean
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
qvm-start exit=124 (124 = still not started after 120 s)
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (5s)
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
```

`release4.3` with this commit ([traces/run-after8-explicit.log](traces/run-after8-explicit.log), [traces/run-after8-qvm-start.log](traces/run-after8-qvm-start.log), [traces/run-after8-lifecycle.log](traces/run-after8-lifecycle.log), [traces/run-after8fresh-exhaust.log](traces/run-after8fresh-exhaust.log)):

```
-- xen-hypervisor-4.19.6-8.fc41.rcw2merge8.x86_64; /boot/xen-4.19.6.gz sha256 1f48b865fd95a6b7; rpm -V xen-hypervisor: clean
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: locked XEN_DOMCTL_createdomain -> 0 (d1)
[probe] after explicit-domid create: XEN_DOMCTL_destroydomain(d1) -> 0
qvm-start exit=0 (124 = still not started after 120 s)
lifecycle: OK
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (5s)
[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)
[probe] after domid exhaustion: RESULT domctl lock free (locked domctl completed)
```

The shipped 4.19.6-7 hypervisor fails the same way ([traces/run-before-explicit.log](traces/run-before-explicit.log), [traces/run-before-exhaust.log](traces/run-before-exhaust.log)). The same pair of builds on the earlier base of the PR, 4.19.6-7 rebuilt without and with the change, gives the same results (`traces/run-reverted7-*`, `traces/run-after7-*`).

## How it was tested

Every run is on Qubes OS 4.3.2 installed in a QEMU/KVM virtual machine, with dom0 on kernel 6.18.64-1.qubes.fc41. KSM was on in the host. The only timing in these tests is the 20-second wait of the probe, so KSM doesn't change a result.

[scripts/domctl-probe.c](scripts/domctl-probe.c) calls domctls through `/dev/xen/privcmd` (binary hash in [scripts/domctl-probe.sha256](scripts/domctl-probe.sha256)). `explicit` mode asks for domain ID 5. `exhaust` mode creates and destroys domains until creation fails. After the failure the probe makes one call that doesn't take the lock, `XEN_DOMCTL_getdomaininfo(0)`, which works in every run. A child process then tries a plain `XEN_DOMCTL_createdomain`, which does take it. The probe waits up to 20 seconds for that call to return.

[scripts/t226.sh](scripts/t226.sh) runs the probe and records the package, the hypervisor hash, `rpm -V` and `xl info` at the top of each trace. [scripts/t226hang.sh](scripts/t226hang.sh) creates `test-qube2` and runs `timeout 120 qvm-start` after a trigger. [scripts/t226life.sh](scripts/t226life.sh) runs the qube lifecycle check.

The 4.19.6-7 builds ([scripts/build-4.19.6-7.sh](scripts/build-4.19.6-7.sh)) come from the official xen-4.19.6-7.fc41 source RPM, built with rpmbuild in a Fedora 41 container, once as is and once with patch 1011 replaced. [scripts/build-4.19.6-8.sh](scripts/build-4.19.6-8.sh) built `release4.3` at `b65c59ed` once as is and once with the commit merged. The two commits built are in [build/stock8-qubes-vmm-xen-commit.txt](build/stock8-qubes-vmm-xen-commit.txt) and [build/merge8-qubes-vmm-xen-commit.txt](build/merge8-qubes-vmm-xen-commit.txt). [scripts/swap.sh](scripts/swap.sh) installed each set of xen, xen-hypervisor, xen-libs, xen-licenses, xen-runtime and python3-xen packages. `rpm -V xen-hypervisor` was clean on every boot.

Each trigger ran on a fresh dom0 boot, with the boot ID at the top of each trace. Two exhaust runs on fixed builds are the exceptions: [traces/run-after8-exhaust.log](traces/run-after8-exhaust.log) and [traces/run-after7-exhaust.log](traces/run-after7-exhaust.log) ran in the same boot as their explicit test. So domain IDs ran out at creation 32,749 and 32,750 instead of 32,752. [traces/run-after8fresh-exhaust.log](traces/run-after8fresh-exhaust.log) repeats the 4.19.6-8 run on a fresh boot. With the lock held, dom0 can't shut its qubes down, so the boots after a failing run were forced with sysrq after `sync`.

In [traces/run-after8-qvm-start.log](traces/run-after8-qvm-start.log), `qvm-create` reports that `test-qube2` already exists. The unpatched boot had created it before its start hung.

## Not covered

- No bare-metal machine ran the changed hypervisor.
- The 32,752 creations came from the probe, not from qubes started through qubesd.
- The third exit, a domain ID that is still in use (-EEXIST), gets the same change but wasn't triggered: sequential allocation never hands out such an ID.

## Files

| Folder | What it holds |
|---|---|
| [traces/](traces/) | the full output of every run |
| [scripts/](scripts/) | the probe source and hash, the three test scripts, the package swap and both container builds |
| [build/](build/) | patch 1011 as built, the `release4.3` commits built, the RPM hashes and the build log lines that show patch 1011 being used |

<!-- models: QubesOS/qubes-vmm-xen#226 -->
## Models used for each step of QubesOS/qubes-vmm-xen#226

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: no record ties the finding to its session) |
| verification | Claude Opus 5.5 (L8-e2e-build-boot and TR2a, 12 Dec, first version); Claude Opus 5.5 (RESUBMIT-CODE-vmm-xen-w2, 15 Dec: builds and boots of tree 4e0ce031, reused here; its transcript on the host then reached as aws4 couldn't be read on 16 Dec) |
| code | Claude Opus 5.5 (this lane, 16 Dec: the three-exit edit of patch 1011 and the commit message written again; writer gate pick while Fable 5.2 access is constrained; transcript /srv/lanes/RESUBMIT-V3-vmm-xen-2/out.jsonl on aws2). The PR's first version: Claude Opus 5.5 (session 'Prepare & CI-verify all remaining QubesOS PR branches on aws'). No code of the w2 lane is taken over. |
| tests | none added: the repository has no unit tests; verified by building and booting the package |
| review | Gemini 4 Carbon and Claude Opus 5.5: pre-posting reviews of the first version (attribution.json), GPT 6.3 Astra: plan round 1, 16 Dec (blocking, 5 points answered), Gemini 4 Neon (ai-gateway/gemini/gemini-4-neon): patch round 2, 16 Dec, clean (GPT 6.3 Astra failed with an empty answer), GPT 6.3 Astra: shape round 3, 16 Dec, VERDICT ship, tree 4e0ce031, GPT 6.3 Astra: prose round (cut and reader), body item round 1, clean |
| text | Claude Opus 5.5 (prose_writer.py, clean context, WRITER-OUT model=claude-opus-5-5), lane edits for style-check warnings and trimming by Claude Opus 5.5, cut-only edits by GPT 6.3 Astra, one whitespace fix and the disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 (skeptical priority judge, PRIORITY-qubes-issues-11354, 16 Dec: [bug:low], shared with QubesOS/qubes-issues#11354) |
<!-- /models: QubesOS/qubes-vmm-xen#226 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the builds and tests, with no step checked by hand.
