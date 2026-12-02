# Review-only candidate: block new forwarding from a Qubes-managed Xen uplink (#11320)

**Status: tested in isolated Linux network namespaces; NOT a live patched Qubes OS VPN qube or universal VPN leak fix.** [Trace 13](../../../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) recorded a live lab's **manual broad-rule** 3→0 dummy-tunnel packet result; that rule can break container/hotspot forwarding and is *not* this candidate. The old combined [patch 05 is WITHDRAWN](../../../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch). Live `sys-net` `qubes-core-agent-networking-4.3.48-1.fc44` freshness (`latest + security-testing`) and `nft -c` validation were confirmed on 2 December 2026, while no patched NetVM RPM or live post-fix traffic trace was captured before AWS host SSH went offline. Independent Fable review has not completed. Do not install this as an approved security update.

## Exact proposal and scope

The [`guard.patch`](guard.patch) adds exactly `iifgroup 1 counter drop` to `chain forward` in each of `network/qubes-ipv4.nft` and `network/qubes-ipv6.nft`, **after** the related/established accept. It does **not** change the DNS redirect/drop script or the intentionally permissive base forward policy for group-0 container/hotspot bridges. It blocks *new/untracked* forwarding from a Xen uplink that Qubes `setup-ip` assigned group 1, as tested on the host kernel.

**Not covered:** Physical NICs in `sys-net` are usually group 0; an IPv6-only uplink skipped by `setup-ip` is not assigned group 1; a runtime NetworkManager hotplug could have a group-0 window; group-0 tunnel→uplink forwarding is outside this rule. A user-created VPN qube may need a **site-specific** `custom-forward` exception for legitimate upstream→container port forwarding. No claim is made that the rule stops all VPN/IP/DNS leaks. Verify your interface groups before designing a custom policy.

| Branch | Upstream SHA checked 2 Dec 2026 16:53 UTC | Commit / patch |
|---|---|---|
| `main` | `573c5c057134b6966c2d507e671d7f55dfbd5e1b` | `b7be77091cc535c78dc44768d3f2d426247354ce`; [`guard.patch`](guard.patch), SHA-256 `e37ff1bc97996c400a3cc8c4694da50ef457f862f0c3d43939c5755010dff9c7` |
| `release4.3` | `e1cf5585c03149ec9e331983515b0431779f2da0` | The **same patch** applies cleanly, checked by `git am`; no release package built. |

## Reproduce the packet result on a throwaway Linux host, not in dom0

The included [`test_nft_forward_guard.py`](test_nft_forward_guard.py) loads the **actual** upstream `.nft` files, real `qubes-setup-dnat-to-ns` output, and (in full mode) real `qubesagent.firewall.NftablesWorker` tables and antispoof rules into disposable host-kernel namespaces. Only imports unavailable on a generic host are stubbed under [`stubs/`](stubs/). [`run-all.sh`](run-all.sh) requires root to create network namespaces; inspect it before running. Work in an AWS/isolated development copy with space for four source trees, never on a production Qubes host or `/tmp` of a Qubes dispVM.

```bash
# In a COPY of this review-packet directory on a throwaway Linux host:
git clone https://github.com/QubesOS/qubes-core-agent-linux.git upstream
git -C upstream worktree add --detach ../pre-main 573c5c057134b6966c2d507e671d7f55dfbd5e1b
git -C upstream worktree add --detach ../post-main 573c5c057134b6966c2d507e671d7f55dfbd5e1b
git -C upstream worktree add --detach ../pre-r43 e1cf5585c03149ec9e331983515b0431779f2da0
git -C upstream worktree add --detach ../post-r43 e1cf5585c03149ec9e331983515b0431779f2da0
git -C post-main am ../guard.patch
git -C post-r43 am ../guard.patch
sudo ./run-all.sh
```

**Expected on the AWS test host:** overall status `0` only if all four source trees have **14 tests, zero skipped** in each of three configurations. With a resolver, pre-fix is `11/14` in bare/full modes (upstream IPv4, IPv6 and virtual-DNS-to-nonlocal-resolver traffic reaches the tunnel); post-fix is `14/14` in all modes. With no resolver, pre-fix is `12/14` (DNS already drops), post-fix `14/14`. Both IPv4 and IPv6 client/container forwarding, virtual DNS, a custom-forward override, and the DNS helper's rerun exit code are tested. [Matrix stdout](logs/10-run-all.txt), [raw pytest](logs/), [tunnel packet captures](logs/), and the corresponding `junit` files retain **before and after observations**. These results are *host-kernel netns*, not a booted Qubes NetVM.

The AWS host used Ubuntu kernel `7.0.0-1018-aws`; Fedora 41/44 `nft` **userspace only** passed `nft -c` and DNS-helper idempotence under podman (see [`fedora-check.sh`](fedora-check.sh) and [logs](logs/)). Upstream `qubesagent/test_firewall.py` passed 22/22 before and after. The first broad v1 script was **rejected** for no-DNS/container regressions; it is not included. The unchanged DNS helper and group-0 behavior are part of the narrower v2 candidate's regression matrix.

The exported git-format patch and raw packet/test logs are **byte-for-byte** copies. A `git diff --check` against these *container files* may flag embedded diff context or terminal-command whitespace; do not rewrite those historical logs to hide it. The corresponding source-file `nft -c`, bash syntax, tests, and SHA-256 checks are separate evidence.

**Remaining gates:** current `latest` + `security-testing` package verification in the Qubes templates; a real patched `qubes-core-agent-networking` build and packet capture before/after in a disposable Qubes VPN/NetVM pair (including a real tunnel, legitimate clients/containers, local/nonlocal DNS and hotplug); and the outstanding independent Fable review. These gates prevent describing the candidate as an installed fix or seeking PR approval now. A physical `sys-net` NIC remains out of scope even if those tests later pass.
