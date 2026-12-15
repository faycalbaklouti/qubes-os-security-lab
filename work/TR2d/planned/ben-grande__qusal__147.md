# Planned in-place edit: ben-grande/qusal#147

Lane TR2d. Live body read 2026-12-12 ~12:05 UTC (updated_at 08:21:09Z, no comments).
Do NOT touch item 4 or the sentence after it: lane T2 is editing item 4 (invalid `:` in policy lines).
This edit only changes item 3's sentence and adds one paragraph after `Fix for 1, 3 and 4: #148.`
Apply on the then-current body (re-read first; T2's item 4 text may have changed).

Proof (published): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/34b6a0f0ca61f423a3c5e4470459e5c09a329c68/proofs/ben-grande__qusal__147/README.md
Tier: live, bare-metal Qubes OS 4.3.2 dom0 (KSM off), throwaway qubes, real `qvm-wireguard` / `qvm-firewall`,
real `50-sys-wireguard-var` + `55` + `60` nft files in a `provides_network` qube; dummy `wg0` instead of a real tunnel.
The run agrees with the body (nothing to retract). Item 2 was not run (it comes from reading `qusal.SshAgent`).

## Change 1 (item 3: say what the drop does; meaning unchanged)

Replace:

```
3. `50-sys-wireguard-var` inserts an unqualified `drop` into `prerouting` `custom-dnat` when `DNS=` is absent.
```

with:

```
3. `50-sys-wireguard-var` inserts an unqualified `drop` into `prerouting` `custom-dnat` when `DNS=` is absent, so every new connection from client qubes is dropped, not only DNS.
```

## Change 2 (insert after the line `Fix for 1, 3 and 4: #148.`)

```
Items 1 and 3 were run on bare-metal Qubes OS 4.3.2 with `main` (`ec65bd82`) and with #148 (`5d329b7`), using throwaway qubes and a dummy interface in place of the tunnel. Item 2 is from reading the code.

| Check | `main` | #148 |
|---|---|---|
| `Endpoint = 0.0.0.0/0:1-65535` | `accept` any host, udp and tcp `1-65535` | `Invalid Endpoint host/IPv4 address: 0.0.0.0/0` |
| `Endpoint = [2001:db8::1]:51820` | `line 55: ip: unbound variable` | `accept 2001:db8::1/128` udp/tcp 51820 |
| No `DNS=`: client ping / TCP 443 / UDP 53 packets that leave the qube | 0 / 0 / 0 | 3 / 3 / 0 |

<details><summary>qvm-firewall output on main for the 0.0.0.0/0 endpoint</summary>

```text
----- [stock] sys-wireguard returns: Endpoint = 0.0.0.0/0:1-65535
$ qvm-wireguard e2e-tr2d-wg   (stock)
Running 'test' on e2e-tr2d-wg
Running 'cp' on e2e-tr2d-wg
Firewalling e2e-tr2d-wg to reach only '0.0.0.0/0:1-65535'
$ qvm-firewall e2e-tr2d-wg list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     udp       1-65535  -               -          -       -
1   accept  -     tcp       1-65535  -               -          -       -
2   drop    -     -         -        -               -          -       -
```

</details>

Commands, full output and what wasn't covered: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/34b6a0f0ca61f423a3c5e4470459e5c09a329c68/proofs/ben-grande__qusal__147/README.md
```

Notes for the judge:
- The fold is trimmed from `run.log` lines 27-37 (the later "Running 'systemctl restart ...' / command failed with code: 127"
  lines are left out of the fold because the test qube has no `wg-quick`; the README explains them).
- `Written with AI assistance.` stays the last line (ben-grande/qusal is not a QubesOS repo, but the body already has it).
- A second, independent run of #148 (incl. the audiovm part) is at `proofs/ben-grande__qusal__148/` (tracker 51103dc);
  if the #148 PR body links that one, this issue can keep linking its own record above.
