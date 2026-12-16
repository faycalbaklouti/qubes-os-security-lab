# Facts for QubesOS/qubes-core-admin#1029

Input for the prose step, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the final branch (base 54618967, two commits, tree 655b64f80aa12ca887177435cf811490ce41c748), the shape round on that tree and the live proof of its code. Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The PR description, rewritten from scratch. It replaces the whole current body. The title becomes `Refuse netvm change while the stubdomain has a vif [sec:mid]` (the fix commit's subject plus the tag). End the body with the line `Related to QubesOS/qubes-issues#6829` (not `Fixes`: this is a stopgap, the issue stays open until the stubdomain's interface follows a change). Write no AI-disclosure line: that sentence is added after the text is written. Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

The first paragraph gives the security grounds in the project's form. Its first sentence names the attacker with one of the words "untrusted", "malicious" or "attacker" (for example: "Untrusted software in an HVM whose guest has no Xen PV network driver ..."), says what it controls and which boundary it crosses. The same paragraph says what was shown with the word "shown" or "showed" (for example "On Qubes OS 4.3.2 I showed ..."). Don't open with code names. Don't make the PR or the change the subject of a sentence ("The PR is two commits"): say "The first commit is the fix; the second adds its test." instead.

## Security grounds (V, first)

- Attacker: software in a qube that runs as an HVM whose guest uses the emulated network card, because it has no Xen PV network driver (Windows without the Qubes Windows Tools network driver is the common case). It controls only its own traffic.
- Boundary: the user's choice of net qube. After the user sets netvm to another qube or to none while the qube runs, `qvm-prefs`, `qvm-ls` and Qube Manager show the new value, but the traffic still leaves through the old net qube. That matters when the change is meant to cut the qube off or to route it through sys-whonix or a VPN qube.
- Precondition: an HVM without a PV network driver, and a netvm change while it runs. Default settings otherwise. The issue is reported by users (QubesOS/qubes-issues#6829, labelled `security` by the maintainers).
- Shown on Qubes OS 4.3.2 with the Linux reproducer from the issue: after `qvm-prefs <hvm> netvm <other>` (exit 0), 19 of its packets in 20 s still arrived in the old net qube and none in the new one; with netvm set to none they kept arriving too. With this change both commands are refused.

## The problem and the change

- [V] Cause: the stubdomain backs the emulated card with a network interface of its own, and a netvm change moves only the guest's interface.
- [V] Change: until the toolstack moves the stubdomain's interface too, qubesd refuses a netvm change while the qube's stubdomain has a network interface, with an error that says to shut the qube down first. The Linux stubdomain removes its interface when the guest's PV drivers unplug the emulated card, so an HVM with PV network drivers still switches while running. A `default_netvm` change checks every qube that uses the default before it detaches any of them.
- [V, one clause] Why this and not more: it is the stopgap andrewdavidwong suggested on #10459 (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171); the real fix belongs in libxl and the stubdomain.
- [V, one clause] Why the stubdomain's interface and not `virt_mode`: ben-grande wrote that "checking for HVM virt_mode is not enough reason" (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181), and the interface tells the affected qubes from the others.
- [V, one sentence each, the behaviour changes a reviewer must know] A `default_netvm` change or reset is refused as long as one affected HVM runs on the default net qube, and the error names that qube. A paused HVM on its emulated card is refused at once, where the change used to wait until it resumed (read from the code, not run).
- [V, one sentence] The PR is two commits: the fix, then its tests (one in each existing class). Don't list more.

## Testing and verification (T: at most five plain sentences in all; the proof page has the rest)

- Where: a nested Qubes OS 4.3.2 test system with the Linux stubdomain, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus this change, the signed package again; the HVM is the issue's Linux reproducer (`xen_emul_unplug=ide-disks module_blacklist=xen_netfront`).
- Before and after: with the signed package both changes (to another net qube and to none) exit 0 and the HVM's packets keep arriving in the old net qube (19 per 20 s); with the change both are refused with exit 1 and netvm stays.
- Normal use and tests, in one sentence: PV, PVH and PV-driver HVM qubes still change net qubes while running, a refused `default_netvm` change leaves the other qubes connected, and the two new unit tests and CI's commands give each commit the same results as `main`.
- Not tested, then the link: a Windows guest and the MiniOS stubdomain. Full logs: PROOF_URL

## Decisive lines (F: one plain fold, quote exactly)

Signed 4.3.55-1:

```
### 19:40:23 qvm-prefs test-hvm netvm test-fwb
    exit code 0
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4  
  19:40:55 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
```

With this change:

```
### 19:49:52 qvm-prefs test-hvm netvm test-fwb
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
```

## Proof page only (P)

- The full table (netvm to another net qube, to none, while halted, `default_netvm` change and reset), the must-keep-working list, the first live run that failed because an earlier form of the check read `vmm.is_xen` (which `release4.3` doesn't have), the tested tree before the last test-line change (same non-test blobs), unit arms, CI per commit, the models per step.
- 4.3 is affected (shown on 4.3.55-1); the change applies to `release4.3` without conflict.

## Leave out (X)

How the bug was found, the PR's earlier head, the lab's host names and versions beyond the release and the stubdomain, lane and audit names.
