### Software version

qusal main at `ec65bd82` (5 Oct 2025), Qubes OS 4.3.2.

### Brief summary

Client qubes of `sys-wireguard` lose every new connection when the WireGuard config has no `DNS=` line (item 3). 

1. `qvm-wireguard` uses the unchecked endpoint from `sys-wireguard` in a dom0 firewall rule. `Endpoint = 0.0.0.0/0:1-65535` becomes a rule that accepts every host on UDP and TCP ports 1-65535. An IPv6 endpoint triggers `line 55: ip: unbound variable`. As Ben noted in #148, a check limits the rule to one host and one port but can't stop `sys-wireguard` from choosing another endpoint. [Cause](https://github.com/ben-grande/qusal/blob/ec65bd82b62600d336563e4462609b6831d3f84b/salt/sys-wireguard/files/admin/bin/qvm-wireguard#L53-L77)
2. `qusal.SshAgent` passes the raw ssh-agent protocol to client qubes. A client can send any agent request, such as adding, removing or locking keys for every client, or loading a PKCS#11 provider. Code review only. #148 omits this because Ben recommended a filtering proxy in Debian and Fedora instead.
3. Without a `DNS=` line, the firewall hook `50-sys-wireguard-var` adds an unconditional `drop` to the `custom-dnat` chain. This drops all new client connections, not just DNS. Adding a `DNS=` line works around it. [Cause](https://github.com/ben-grande/qusal/blob/ec65bd82b62600d336563e4462609b6831d3f84b/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var#L33-L34)
4. The `sys-audio` and `sys-usb` policies block the audio qube from receiving `audiovm` change events.

#148 fixes items 1, 3 and 4. Item 2 stays open here. Only items 1 and 3 were tested. The steps cover item 3.

### Steps to reproduce

Use a throwaway qube with `provides_network` set in place of `sys-wireguard`, and a client qube behind it. The proof page's `run.sh` has every command.

1. As root in the WireGuard qube, create a dummy `wg0` and route 10.201.0.0/24 through it.
   ```
   ip link add wg0 type dummy; ip addr add 10.200.0.1/24 dev wg0; ip link set wg0 up
   ip route replace 10.201.0.0/24 dev wg0
   ```
2. Write a WireGuard config without a `DNS=` line (this replaces any existing one):
   ```
   printf '[Interface]\nAddress = 10.66.0.2/32\n' > /etc/wireguard/wireguard.conf
   ```
3. Run `50-sys-wireguard-var` from `salt/sys-wireguard/files/server/qubes-firewall.d/`.
4. Load `55-sys-wireguard-tunnel` and `60-sys-wireguard-nat` from the same folder with `nft -f`.
5. In the WireGuard qube, add nft postrouting counters for client packets leaving through `wg0`.
6. In the client qube, send 3 pings and one TCP connection attempt to port 443:
   ```
   ping -c3 -W1 10.201.0.5
   timeout 3 bash -c 'echo > /dev/tcp/10.201.0.5/443'
   ```

### Expected behavior

The WireGuard qube drops client DNS requests and forwards other traffic.

### Actual behavior

No pings or TCP packets leave through `wg0`. Without qusal rules, 3 of each leave.

<details><summary><strong>Decisive lines</strong></summary>

The bare-metal Qubes OS 4.3.2 run used a dummy `wg0` instead of a real tunnel. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/ben-grande__qusal__147/README.md).

Item 1 on main: `sys-wireguard` returns `Endpoint = 0.0.0.0/0:1-65535`, then `qvm-firewall <qube> list` shows:
```
0   accept  -     udp       1-65535  -               -          -       -
1   accept  -     tcp       1-65535  -               -          -       -
```

Item 3 on main with no `DNS=`: client packets that left through `wg0`:
```
  oifname "wg0" ip saddr 10.137.0.23 icmp type echo-request counter packets 0 bytes 0
  oifname "wg0" ip saddr 10.137.0.23 tcp dport 443 counter packets 0 bytes 0
```

Baseline with no qusal rules loaded:
```
  oifname "wg0" ip saddr 10.137.0.23 icmp type echo-request counter packets 3 bytes 252
  oifname "wg0" ip saddr 10.137.0.23 tcp dport 443 counter packets 3 bytes 156
```

</details>

Written with AI assistance: AI models found these bugs, ran items 1 and 3 on Qubes OS 4.3.2 and wrote this text, without a manual re-run.
