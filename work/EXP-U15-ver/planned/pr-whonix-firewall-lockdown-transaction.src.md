# Title
`enable-firewall: apply the lockdown in one transaction when possible [bug:low]`

# Target
- Repository: `Whonix/whonix-firewall`, base branch `master` (`919cbd69`, tag `19.6-1`)
- Commit: branch `u15-lockdown-transaction` (`f6357bcd`) in
  `/srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/src/whonix-firewall`, author
  `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned (the judge signs it)
- Patch: `/srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-01/patch/0001-enable-firewall-apply-the-lockdown-in-one-transactio.patch`
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e4a2e2abd9d90267f664e0a43eb05e6a851203ee/proofs/Whonix__whonix-firewall__lockdown-transaction/README.md
- The report this PR answers: https://forums.whonix.org/t/23583 (a user's report from September 2026; a Whonix
  developer replied in posts 2 and 4)

# PR Body

When `systemctl restart whonix-firewall` fails on a running gateway, `firewall_lockdown()` deletes the loaded ruleset with one `nft` command and adds the drop policies with later ones. Until then the gateway filters nothing. viajred reported this in https://forums.whonix.org/t/23583, and the reply there was that for a firewall that is already loaded "applying atomically would be the better option".

This PR feeds the same nine statements to a single `nft --file -` call first. If `nft` refuses that transaction, the existing commands run as before, so the lockdown still applies as much as it can.

I measured it on a Qubes-Whonix 18 gateway that was connected to Tor, with `whonix-firewall` 3:19.5-1 and with the same package plus this commit. A process of `user` on the gateway sends test packets to 192.0.2.0/24 while a typo in `50_user.conf` makes the restart fail. Three failed restarts each:

| | 3:19.5-1 | with this PR |
|---|---|---|
| test packets seen on the sys-net uplink | 59, 95, 62 | 0, 0, 0 |
| time with no output filter | 456, 508, 129 ms | none, it is one transaction |
| ruleset after the failed restart | 3 drop chains | the same 3 drop chains |
| restart after fixing the typo, then a fetch through Tor from the workstation | works | works |

The impact is small, which is why the title says low. Only traffic that starts on the gateway is exposed, and a default gateway sends none. Workstation traffic did not leave the gateway in any run, because IP forwarding is off there.

Two concerns came up in the thread. The first was speed. Called on its own, the function took 131 to 147 ms with the nine commands and 30 to 72 ms with the transaction. The second was that an atomic lockdown must not fail as a whole. With an `nft` stand-in that refuses `--file`, the old commands ran and left the same three drop chains. A gateway that was booted with the typo in place came up locked down and sent no packet, with and without this change.

The thread also asked whether a failed restart should lock down at all, or keep the old ruleset. This PR does not change that. `whonix_firewall` run directly, as the menu entry does, already keeps the old ruleset when the new one fails to load; only the service path locks down. If you would rather have the service behave that way too, tell me and I will rework or close this.

Not tested: Non-Qubes-Whonix, the host firewall, a gateway with IPv6 enabled, and the fallback on a live gateway. The fallback ran in a separate network namespace on the gateway, with the real `nft` behind the stand-in. The numbers come from a nested test system, so the gap will have a different length on real hardware.

Logs, packet captures and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e4a2e2abd9d90267f664e0a43eb05e6a851203ee/proofs/Whonix__whonix-firewall__lockdown-transaction/README.md

<details>
<summary>Before: 3:19.5-1, third failed restart (output of the test script)</summary>

```text
@@X|B-stock-19.5-1/run.log|trial 3: the failing restart|/run/anon-firewall/failed.status@@
@@X|B-stock-19.5-1/run.log|trial 3: stop the probes>>^\{"label": "GW"|+0@@
@@X|B-stock-19.5-1/run.log|trial 3: stop the probes>>^\{"label": "WS"|+0@@
@@X|B-stock-19.5-1/run.log|trial 3: stop the probes>>^--- nft ruleset events|^--- generations \(one per nft transaction\)@@
@@X|B-stock-19.5-1/run.log|trial 3: stop the probes>>^--- probe packets that left sys-whonix|+0@@
@@X|B-stock-19.5-1/run.log|trial 3: stop the probes>>^first \d+\.\d+ last|+0@@
@@X|B-stock-19.5-1/run.log|trial 3: stop the probes>>^sys-net uplink \(eth0\)|+0@@
```

</details>

<details>
<summary>After: with this PR, first failed restart, then the restart with the typo fixed</summary>

```text
@@X|C-fix-19.5-1/run.log|trial 1: the failing restart|/run/anon-firewall/failed.status@@
@@X|C-fix-19.5-1/run.log|trial 1: stop the probes>>^\{"label": "GW"|+0@@
@@X|C-fix-19.5-1/run.log|trial 1: stop the probes>>^\{"label": "WS"|+0@@
@@X|C-fix-19.5-1/run.log|trial 1: stop the probes>>^--- nft ruleset events|# new generation@@
@@X|C-fix-19.5-1/run.log|trial 1: stop the probes>>^--- probe packets that left sys-whonix|+0@@
@@X|C-fix-19.5-1/run.log|trial 1: stop the probes>>^sys-net uplink \(eth0\)|+0@@
@@X|C-fix-19.5-1/run.log|trial 1: fix the typo|^\{"IsTor":true@@
```

</details>

<details>
<summary>The function on its own, and a boot with the typo in place</summary>

`firewall_lockdown()` from the installed file, called in a new network namespace after loading a small ruleset there. 3:19.5-1:

```text
@@X|B-stock-19.5-1/lockdown-fn-test.log|^--- nftables_cmd=nft \(run 1\)|+2@@
@@X|B-stock-19.5-1/lockdown-fn-test.log|^--- nftables_cmd=nft \(run 2\)|+1@@
@@X|B-stock-19.5-1/lockdown-fn-test.log|^--- nftables_cmd=nft \(run 3\)|+1@@
```

With this PR, first with the real `nft`, then with `nftables_cmd` set to a stand-in that refuses `--file` and passes everything else to the real `nft`:

```text
@@X|C-fix-19.5-1/lockdown-fn-test.log|^--- nftables_cmd=nft \(run 1\)|+2@@
@@X|C-fix-19.5-1/lockdown-fn-test.log|^--- nftables_cmd=nft \(run 2\)|+1@@
@@X|C-fix-19.5-1/lockdown-fn-test.log|^--- nftables_cmd=nft \(run 3\)|+1@@
@@X|C-fix-19.5-1/lockdown-fn-test.log|^--- nftables_cmd=/run/u15/nft-nofile \(run 1\)|^--- nftables_cmd=/run/u15/nft-nofile \(run 2\)|x@@
```

Gateway booted with the typo in place, with this PR (`3:19.5-1+expu15fix2` is the version string of my test build). The capture ran in sys-firewall from before the gateway started; the last three lines are the same capture started again after the typo was fixed and Tor had connected:

```text
@@X|C3-fix-19.5-1-boot/boot-lockdown.log|^whonix-firewall 3:|+3@@
@@X|C3-fix-19.5-1-boot/boot-lockdown.log|^table inet nat \{|^\}$@@
@@X|C3-fix-19.5-1-boot/boot-lockdown.log|^table inet nat \{>>^table inet filter \{|^\}$@@
@@X|C3-fix-19.5-1-boot/boot-lockdown.log|stop the capture>>frames in total|+2@@
@@X|C3-fix-19.5-1-boot/boot-lockdown.log|control: the same capture>>frames in total|+2@@
```

</details>

Written with AI assistance.
