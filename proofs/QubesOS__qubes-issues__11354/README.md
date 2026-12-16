# qubes-issues#11354: with the PR, a failed domain creation no longer leaves the Xen domctl lock held

The Xen hypervisor of Qubes OS 4.3.2 keeps a lock after it fails to create a domain in one of two ways. The next domain-control request that needs that lock did not return within 20 s in this test. With the fix from the pull request, the request returns, and later ones work. The test ran again on 12 December 2026. Each hypervisor booted in a throwaway QEMU/KVM guest with a minimal Linux dom0. The key lines are below, and the full logs are in [`logs/`](logs/).

Issue: [QubesOS/qubes-issues#11354](https://github.com/QubesOS/qubes-issues/issues/11354). Fix: [QubesOS/qubes-vmm-xen#226](https://github.com/QubesOS/qubes-vmm-xen/pull/226). The test used its head `efc337f0f399a4e03fb4512f8fa8554d9cdbcef3`.

## Result

The shipped hypervisor is `xen-hypervisor-4.19.6-7.fc41`. It leaves `domctl_lock` held when `XEN_DOMCTL_createdomain` fails in one of two ways. An explicit domain ID gives `-EINVAL`, and running out of domain IDs gives `-ENOMEM`.

Each case makes the creation fail, then sends a domctl that takes the lock. Three hypervisors were booted in QEMU/KVM:

- Shipped: the Qubes OS `xen-4.19.6.gz`, from `xen-hypervisor-4.19.6-7.fc41`. It is a signed RPM, and `rpm -V` is clean.
- Stock build: built from the 4.19.6-7 tree (release4.3 `9a0e6ec`).
- PR build: the same tree + PR #226.

### Explicit domain ID

| Hypervisor | Create, then a locked domctl |
|---|---|
| Shipped | `-22`, then **no return in 20 s** |
| Stock build | `-22`, then no return in 20 s |
| PR build | `-22`, then create `0 (d1)` and destroy `0` |

### After 32,752 domain creations

| Hypervisor | 32,752nd create, then a locked domctl |
|---|---|
| Shipped | `-12`, then **no return in 20 s** |
| Stock build | `-12`, then no return in 20 s |
| PR build | `-12`, then create `-12` again (returns) |

### Key lines

From `logs/before-shipped-4.19.6-7-*.log` and `logs/built-pr226-*.log`:

```text
# shipped 4.19.6-7
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
# 4.19.6-7 + PR #226
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: locked XEN_DOMCTL_createdomain -> 0 (d1)
[probe] after explicit-domid create: XEN_DOMCTL_destroydomain(d1) -> 0
[probe] after explicit-domid create: RESULT domctl lock free (locked domctl completed)
[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)
[probe] after domid exhaustion: RESULT domctl lock free (locked domctl completed)
```

## How the test was run

1. A throwaway QEMU/KVM guest boots the hypervisor under test with `dom0_mem=768M`. QEMU 8.2.2 runs the guest with `-smp 2 -m 2048`, and the guest has no disks or network.
2. dom0 is a minimal PV Linux: an Ubuntu kernel plus a busybox initramfs. The first boot lines of each log name the kernel.
3. dom0 runs `probe/domctl-probe`. It sends the domctls directly through `/dev/xen/privcmd`, so the Qubes toolstack (libxl, qubesd) is not involved.
4. The probe builds against the Xen 4.19.6 public headers: `ln -s <xen-4.19.6>/xen/include/public xenpub`, then `gcc -O2 -Wall -static -o domctl-probe domctl-probe.c`. This build was checked again on 16 Dec 2026 with gcc 13 and gave no warnings.
5. The command is `probe/nested-run.sh <hypervisor> explicit|exhaust <log>`. The initramfs `/init` is [`probe/init`](probe/init).

## Hypervisors under test

- Shipped binary: `/boot/xen-4.19.6.gz`, copied from the Qubes OS 4.3.2 test machine on physical hardware and gunzipped. `rpm -qf` names its package, `xen-hypervisor-4.19.6-7.fc41.x86_64`. The signature key ID of the package is `1c3d9b627f3fada4`. The hashes are in [`BINARIES.sha256`](BINARIES.sha256).
- Source builds: Xen 4.19.6 with every patch of `qubes-vmm-xen` release4.3 `9a0e6ec` applied. This is 4.19.6-7, the PR base.
- Only the hypervisor was built, by [`build-hypervisor.sh`](build-hypervisor.sh). It uses the Qubes OS `config` as `xen/.config`. Then it runs `make prefix=/usr xen`.
- The build ran in a Fedora 41 container with `gcc-14.3.1-4.fc41`, the compiler that the shipped binary reports. The build log is [`logs/build.log`](logs/build.log).
- For the PR build, patch 1011 was swapped for the PR version: [`1011-stock.patch`](1011-stock.patch) became [`1011-pr226.patch`](1011-pr226.patch). The resulting source change is [`pr226-effective-domctl.c.diff`](pr226-effective-domctl.c.diff).

## Environment

- Kernel samepage merging (KSM) was on in the host that ran QEMU.
- The only timing in this test is the 20 s wait in the probe.

## Files

- [`logs/before-shipped-4.19.6-7-explicit.log`](logs/before-shipped-4.19.6-7-explicit.log) and [`logs/before-shipped-4.19.6-7-exhaust.log`](logs/before-shipped-4.19.6-7-exhaust.log): the shipped hypervisor.
- [`logs/built-stock-explicit.log`](logs/built-stock-explicit.log) and [`logs/built-stock-exhaust.log`](logs/built-stock-exhaust.log): the stock build.
- [`logs/built-pr226-explicit.log`](logs/built-pr226-explicit.log) and [`logs/built-pr226-exhaust.log`](logs/built-pr226-exhaust.log): the PR build.
- [`probe/domctl-probe.c`](probe/domctl-probe.c): the test program.
- [`probe/nested-run.sh`](probe/nested-run.sh) and [`probe/init`](probe/init): how each guest boots.

## In a Qubes OS dom0

The [test record of QubesOS/qubes-vmm-xen#226](../QubesOS__qubes-vmm-xen__226/README.md) built the Xen RPMs from the PR base, release4.3 `9a0e6ec386ae`, and from the PR head, `efc337f0f399`. The separate Qubes OS test booted both RPM sets in a Qubes OS 4.3.2 dom0 inside QEMU/KVM and ran the explicit-domain-ID case:

| RPMs | Explicit ID, then a locked create | Then a normal qube |
|---|---|---|
| PR base | `errno=22`, then **no return within 90 s** | blocked |
| PR head | `errno=22`, then create `ret=0` (d1) and destroy `ret=0` | `qvm-start` booted a PVH qube (d2), `qvm-run` worked, `qvm-shutdown --wait` was clean |

## Not affected: main

qubes-vmm-xen `main` carries Xen 4.22.0. There, [patch 1011](https://github.com/QubesOS/qubes-vmm-xen/blob/9b0525df4bcc56954bce94730ff4021fa9b9393a/1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch) changes only the domain ID allocator and its test harness. It doesn't touch the error paths of domain creation. In Xen 4.22.0, [the domain creation code](https://github.com/xen-project/xen/blob/d45d5687f1441495f4ee20d5e9940066c5fa5beb/xen/common/domctl.c#L678-L683) ends a failed allocation with `break`, which reaches the unlock. This is a source check. Nothing was run on main.

## Not covered

- The minimal Linux dom0 tests used standalone hypervisors, with no RPM and no Qubes OS system. The hypervisor-side behavior does not depend on the dom0 userland. The record above covers the Qubes dom0, for the explicit-ID case only.
- The domctls come from a test program, not from `xl`/libxl. The two triggers from the issue are 32,752 domain creations since boot, or a toolstack request with an explicit domain ID. Neither was produced through the Qubes toolstack.

Models used: finding by an unknown model, because no record ties the finding to its session. Claude Opus 5.5 verified the results, including these runs, and wrote the fix in #226. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the tests. Gemini 4 Carbon reviewed the fix. Claude Opus 5.5 wrote the 16 Dec issue text and this page, and GPT 6.3 Astra cut the issue text.

Written with AI assistance: AI models found the bug, wrote the fix, ran the tests and wrote this page, with no step done by hand.

<!-- models: QubesOS/qubes-issues#11354 -->
## Models used for each step of QubesOS/qubes-issues#11354

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no record ties the finding to its session) |
| verification | Claude Opus 5.5 |
| review | Claude Opus 5.5 (earlier); text review GPT 6.3 Astra (council rounds 1 to 4) |
| text | Claude Opus 5.5 (prose_writer.py writer, plus lane edits by Claude Opus 5.5 after each council round, rounds 1 to 4) |
| plan | Claude Opus 5.5 (PLAN.md); plan critique GPT 6.3 Astra (council round 2 and 3) |
| cuts | GPT 6.3 Astra (council cut passes) |
| fix | Claude Opus 5.5 (QubesOS/qubes-vmm-xen#226) |
| priority | Claude Opus 5.5 (pre-judge) and the skeptical priority judge (R/PRIORITY-qubes-issues-11354) |
| proof page | Claude Opus 5.5 (this lane, 16 Dec revision) |
| round4 | council round 4 (--kind issue, 16 Dec): cut and reader critics GPT 6.3 Astra (openai/gpt-6.3-astra) on body and title; RESPONSES.md and the one revert by Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-issues#11354 -->
