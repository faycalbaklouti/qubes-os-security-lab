# MOVED OUT OF QSB FOLDER: user-created VPN-qube forwarding observation

> **Moved on 12 December 2026** from `advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md` to this `retracted/` folder, so that the ranked advisory folders list only active reports. The text below is unchanged. See the [retracted pages index](README.md).

**No default-install Qubes Security Bulletin or real VPN/IP/DNS leak was demonstrated.** This historical URL remains only so existing issue links lead to the corrected, bounded [user-VPN-qube report](../03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md), including the manual 3→0 dummy-tunnel observation, narrow *host-kernel* candidate tests, group-0/IPv6-only exclusions, and the split `iifgroup 1` forward fix [`11320-qubes-core-agent-linux-nft-uplink-forward-{main,r43}.patch`](../../patches/verified/core-python/README.md) ([Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)). The old combined [patch 05 is WITHDRAWN](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch). Do not treat this relocation as an approved QSB or a production workaround.

**Verified standalone `iifgroup 1` forward-chain patches (`main` & `release4.3`, preserving `group 0` containers/hotspots and virtual-DNS rules):** [`11320-qubes-core-agent-linux-nft-uplink-forward-main.patch`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch) and [`r43`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch) ([index & netns logs](../../patches/verified/core-python/README.md)).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3, fixed-argv scripts, & declarative kernel `nf_tables` virtual registers — structurally `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: firewall, `conntrack`, IPv6 RDNSS, and VPN kill-switch bugs can let unwanted network packets through when unpatched, but they never execute attacker code or control `RIP`. `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` confirms **`0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls** (`nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays). Isolated-namespace `nft --debug=netlink -c` verification against Linux 6.18 `nft_do_chain()` proves all emitted rules write solely to virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4` with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts (`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) (JSON verdict: [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
  ```

