# Whonix/whonix-firewall#23: the lockdown in one nft transaction

When a restart of the Whonix firewall service fails on a running Whonix-Gateway, the lockdown deletes the loaded
ruleset first and adds the drop policies a moment later. In between, packets that the gateway itself sends leave
unfiltered. With this change the lockdown is one nft transaction, and no test packet left the gateway in any failed
restart.

PR: [Whonix/whonix-firewall#23](https://github.com/Whonix/whonix-firewall/pull/23). Base: master `919cbd69` (tag
`19.6-1`). Change: one commit, tree `1d3272632fc8c6efa5de4444a84ae520116e4954`, `enable-firewall` sha256
`a2e3169a2557d728...`. User report: [forum topic 23583](https://forums.whonix.org/t/23583).

## Failed restarts on a Qubes-Whonix gateway

A throwaway Whonix-Gateway 18 (`test-gw`) was connected to Tor, with a Whonix-Workstation 18 (`test-ws`) behind it.
On both, a process of `user` sent UDP datagrams and TCP SYNs to 192.0.2.0/24, a block that is never routed on the
Internet and that the firewall never lets out. A typo in `50_user.conf` (`INTERNAL_OPEN_PORTS+=" 91800 "`) made each
restart fail. Captures ran on the gateway's link in sys-firewall and on the uplink in sys-net.

| run | package in test-gw | failed restarts | nft transactions in the lockdown | time with no output filter | probe packets from the gateway on the uplink |
|---|---|---|---|---|---|
| stock (template) | 3:18.9-1 | 2 | 7, 7 | 339, 744 ms | 95, 73 |
| this change | 3:19.6-1 + this commit | 3 | 1, 1, 1 | none | 0, 0, 0 |
| master build | 3:19.6-1 | 2 | 7, 7 | 253, 346 ms | 55, 56 |

The master build and the build with this change differ only in `/usr/libexec/whonix-firewall/enable-firewall`
(`build/sums-*.txt`). The template's 3:18.9-1 has the same nine lockdown statements as master. Only the spelling
differs: `$nftables_cmd` there, `${nftables_cmd}` on master.

After every failed restart, the restart with the typo removed loaded the firewall, and a page loaded over Tor from
the gateway and from the workstation. In every trial, thousands of workstation probes reached the gateway's vif and
none left the gateway: every probe packet in the captures came from the gateway's address (`10.137.0.22`).

Stock, first trial (`logs/1-gateway-stock/run.log`):

```text
window with no output filter: 338.6 ms (delete table inet filter -> add chain inet filter output, 5 transactions apart)
--- generations (one per nft transaction) during the restart: 7
--- probe packets that left test-gw (dst 192.0.2.0/24): 95
sys-net uplink (eth0): probe packets seen: 95
```

This change, first trial (`logs/2-gateway-change/run.log`):

```text
'delete table inet filter' and 'add chain inet filter output' are in the same nft transaction: no time without an output filter
--- generations (one per nft transaction) during the restart: 1
--- probe packets that left test-gw (dst 192.0.2.0/24): 0
sys-net uplink (eth0): probe packets seen: 0
```

Master build, first trial (`logs/4-gateway-master-build/run.log`):

```text
window with no output filter: 253.0 ms (delete table inet filter -> add chain inet filter output, 5 transactions apart)
--- generations (one per nft transaction) during the restart: 7
--- probe packets that left test-gw (dst 192.0.2.0/24): 55
sys-net uplink (eth0): probe packets seen: 55
```

## Failed restart on the workstation

The lockdown is the same on a workstation. An invalid address in `outgoing_allow_ip_list` made the restart fail
(`logs/0-workstation-stock/run.log`, `logs/3-workstation-change/run.log`):

| package in test-ws | nft transactions in the lockdown | ruleset afterwards | restart with the config fixed, Tor |
|---|---|---|---|
| 3:18.9-1 (template) | 7 | 3 chains with policy drop | works |
| 3:19.6-1 + this commit | 1 | the same 3 chains | works |

## The function on its own

`enable-firewall` ran in a network namespace on an Ubuntu 24.04 host with nftables 1.0.9, with a small two-table
ruleset loaded first unless noted (`function/function-arms.log`). Without a Whonix marker file it runs only the
lockdown.

| tree | nft transactions | ruleset afterwards |
|---|---|---|
| master | 7 | 3 chains with policy drop |
| this change | 1 | the same 3 chains |
| this change reverted | 7 | the same 3 chains |
| this change, `nft` stand-in that rejects `--file` | 7 (the commands one by one) | the same 3 chains |
| this change, nothing loaded first (as at boot) | 1 | the same 3 chains |

A real `nft` accepts the transaction, so the fallback was checked only with the stand-in (`function/nft-nofile`).

How long the lockdown takes, five runs each (`function/timing.log`). The host was shared, so only the comparison counts.

| tree | nothing loaded first | ruleset loaded first |
|---|---|---|
| master | 52-64 ms | 59-63 ms |
| this change | 19-30 ms | 20-33 ms |
| this change, transaction rejected (fallback) | 70-79 ms | 74-86 ms |

## Repository checks and build

- The dry-run suite passed 95 checks with 0 failures on master and on this commit. All 14 generated rulesets are
  byte-identical (`ci/suite-results.txt`, `ci/rulesets-master-vs-change.txt`). `tests/test_reloadfirewall_errexit.sh`
  passes on both. They ran in a Debian 13 container with `CAP_NET_ADMIN`, as the CI job needs for `nft --check`.
- shellcheck 0.9.0: no findings on the changed file, the same as on master.
- `dpkg-buildpackage -b -us -uc` in Debian 13 (debhelper 13.24.2): `build/debs.sha256`, file sums in `build/`.

## Environment

- Qubes OS 4.3.2 in a KVM guest: `qubes-core-dom0` 4.3.53, Xen 4.19.6-7, dom0 kernel 6.18.66-2. KSM was on at the
  outer host and off in dom0. The gap lengths are timing numbers from this nested, CPU-loaded setup and will differ on
  real hardware. Whether probe packets leave doesn't depend on them.
- AppVMs of the installed `whonix-gateway-18` and `whonix-workstation-18` templates: Debian 13.5, VM kernel 6.18.66-2,
  nftables 1.1.3-1, helper-scripts 3:52.6-1, qubes-whonix 1:25.0-1, tor 0.4.9.11. The gateway sat behind
  sys-firewall, and the workstation used it as its net qube. Each build went into the running qube with `dpkg -i`,
  then the service was restarted. The templates stayed unchanged. IP forwarding was off on the gateway.
- Failed restarts took 16 to 162 s here. That time goes to building and checking the new ruleset before the lockdown.
- A first attempt on another lab didn't get the gateway to boot for lack of memory (`logs/lab2-attempt-setup.log`).
  It tested nothing. On this lab the workstation needed a longer qrexec timeout to boot (`logs/resume.log`).

## Not covered

- Non-Qubes-Whonix (KVM, VirtualBox), the host firewall, and a gateway with IPv6 enabled.
- A boot with the typo in place on a live gateway. The boot path runs the same lockdown with nothing loaded, which
  the function arm above covers.
- The probes' own counters (`probe-*.json`) weren't saved, because the probe runs as `user` and couldn't write into
  the kit's root-owned output folder. The packet counts above come from the captures, and the same probe produced
  packets in the stock and master-build trials before and after the change.

## Files

- `logs/0-workstation-stock/`, `logs/3-workstation-change/`: the workstation checks.
- `logs/1-gateway-stock/`, `logs/2-gateway-change/`, `logs/4-gateway-master-build/`: the gateway trials (`run.log`),
  the nft monitor trace of each trial, and the captures of probe packets on the gateway's link (`*-probes.pcap`) and
  the uplink (`*-uplink.pcap`). The `*-install.log` folders are the package swaps.
- `logs/setup.log`, `logs/resume.log`, `logs/driver.log`: creating the qubes and the order of the steps.
- `function/`: the function-level runs, the timing runs and the nft stand-in.
- `ci/`, `build/`: the repository's tests and the package build.
- `kit/`: the dom0 scripts and the scripts that ran in the qubes.

Written with AI assistance: an AI model wrote the change, ran every test on this page and wrote the page, and the results are the logged command output.

<!-- models: Whonix/whonix-firewall#23 -->
## Models used for each step of Whonix/whonix-firewall#23

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon (lane EXP-U15, RESUBMIT-ATTRIB attribution.json, session counts); the bug was first reported by the user viajred on the Whonix forum (https://forums.whonix.org/t/23583) |
| verification | Claude Fable 5.2 (lane EXP-U15-ver, 13 Dec live proof; attribution.json: self-report, no session record), Claude Opus 5.5 (this lane: dry-run suite, function-level arms, timing, .deb builds, live run on Qubes OS 4.3.2 on 16 Dec; 439 assistant messages, all anthropic/claude-opus-5-5, no refusal fallback) |
| code | Claude Opus 5.5 (this lane wrote every changed line and the commit message in this session). Replaces 2b646a40, whose patch attribution.json records as Claude Fable 5.2 (lane EXP-U15-ver, self-report, no session record). The earlier rework RESUBMIT-CODE-Whonix-whonix-firewall-w2 left no transcript on aws2, so none of its code was reused; only its test-kit scripts (harness, not submitted) were adapted. |
| review | Claude Opus 5.5 (judge JQ-EXP-U15-ver before the 13 Dec post, attribution.json session counts), GPT 6.3 Astra (council RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23: round 1 plan, round 2 patch, round 3 shape on tree 1d327263 = ship), GPT 6.3 Astra (council RESUBMIT-V3-Whonix-whonix-firewall-2-PR-23-body round 1: cut-only prose round and reader test on body and title, clean) |
| text | PR body: Claude Opus 5.5 in the clean-context prose_writer.py session (FACTS.md, final diff, merged Whonix/whonix-firewall #10, #9, #8 as examples), then this lane (Claude Opus 5.5) replaced the template checklist and the testing folds with a five-sentence fold and three decisive-line folds and added the disclosure; cut-only round by GPT 6.3 Astra, all cuts taken. Commit message and title: Claude Opus 5.5 (this lane). Proof README: Claude Opus 5.5 (this lane). |
| kind judgement | [bug:low], kept from the skeptical verifier of lane EXP-U15-ver (Claude Fable 5.2, self-report); confirmed by this lane (Claude Opus 5.5) and by the round-1 plan critic GPT 6.3 Astra |
<!-- /models: Whonix/whonix-firewall#23 -->
