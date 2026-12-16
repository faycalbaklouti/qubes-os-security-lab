# Retracted as a bulletin candidate: forwarding into a user-created VPN qube

**Retracted from the folder of Qubes isolation reports. The test showed no real VPN, IP or DNS leak and did not establish a security issue on default installations.** The [report on user-created VPN qubes](../03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md) now describes what the dummy-tunnel test showed. This retracted page keeps its old file name after `RETRACTED-`, so a search for the old name finds it and its link to the corrected report. Don't treat the move as an approved bulletin or as a production workaround.

The page moved here on 12 December 2026 from `advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md`, so that the ranked advisory folders list only active reports. The [retracted pages index](README.md) lists the others.

## What the corrected report contains

- the manual observation with a dummy tunnel, where a packet counter went from 3 to 0
- narrow candidate tests on a host kernel
- the exclusions for group 0 and for IPv6-only uplinks
- the split forward fix for `iifgroup 1`

## Patches

The old combined [patch 05 is withdrawn](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch), and the file under that name is now a placeholder without a diff.

The split fix adds an `iifgroup 1` rule to the forward chains. It exists for `main` and for `release4.3`:

- [`11320-qubes-core-agent-linux-nft-uplink-forward-main.patch`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch)
- [`11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch)

Both are standalone and verified. They keep the rules for `group 0` containers and hotspots and the virtual-DNS rules as they are. The [patch index](../../patches/verified/core-python/README.md) has the logs of the network namespace runs. [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt) shows the IPv4 rule loaded in a live net qube. It records no traffic test of that rule.

## Code execution: what was checked

The analysis covers bugs in the firewall, in `conntrack` handling, in IPv6 RDNSS and in VPN kill switches. Unpatched, they can let unwanted network packets through. The analysis found that they don't execute attacker code or control the instruction pointer. It classifies them as Class A2, where `PC_CONTROLLED = 0` holds by construction before and after a fix. The class covers memory-safe Python 3, scripts with fixed arguments and the declarative virtual registers of `nf_tables` in the kernel.

<details>
<summary>How the code-execution checks were run</summary>

`py_ast_boundary_check.py --assert-clean` ran on `qubesagent/firewall.py` and on `qubes-setup-dnat-to-ns`. It confirms `0` uses of `ctypes`, `eval` or `exec` and `0` calls with `shell=True`. `nft` receives its rules strictly over `stdin` with `shell=False`. `conntrack` receives discrete argument arrays.

The emitted rules were also checked in an isolated network namespace with `nft --debug=netlink -c`, against `nft_do_chain()` of Linux 6.18. All of them write only to the virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4`. Their verdicts are bounded to `NF_ACCEPT`, `NF_DROP` and `NFT_JUMP`.

`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
```

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. Text by Claude Fable 5.2, with edits by Claude Opus 5.5.
