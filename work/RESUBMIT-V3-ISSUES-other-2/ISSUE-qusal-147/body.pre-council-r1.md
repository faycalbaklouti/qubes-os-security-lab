### Software version

qusal main at `ec65bd82` (5 Oct 2025), Qubes OS 4.3.2.

### Brief summary

There are four problems. #148 fixes items 1, 3 and 4, and item 2 stays open here.

1. `qvm-wireguard` copies the `Endpoint` that `sys-wireguard` returns into `qvm-firewall add accept` without checking it. `Endpoint = 0.0.0.0/0:1-65535` becomes a rule that accepts every host on UDP and TCP ports 1-65535. An IPv6 endpoint makes the script fail with `line 55: ip: unbound variable`. As you noted in #148, a check can't stop `sys-wireguard` from naming a different single endpoint. It only keeps the rule to one host and one port. [Cause](https://github.com/ben-grande/qusal/blob/ec65bd82b62600d336563e4462609b6831d3f84b/salt/sys-wireguard/files/admin/bin/qvm-wireguard#L53-L77)
2. `qusal.SshAgent` passes the raw ssh-agent protocol to client qubes. A client can send any agent request, such as adding, removing or locking keys for every client, or loading a PKCS#11 provider. I found this by reading the code. It is not in #148 because you recommended a filtering proxy in Debian and Fedora instead.
3. When the WireGuard config has no `DNS=` line, `50-sys-wireguard-var` inserts a bare `drop` into the `custom-dnat` prerouting chain. This drops every new connection from client qubes, not only DNS. Adding a `DNS=` line works around it. [Cause](https://github.com/ben-grande/qusal/blob/ec65bd82b62600d336563e4462609b6831d3f84b/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var#L33-L34)
4. The `sys-audio` and `sys-usb` policies don't allow the `admin.Events` for the `audiovm` property (`property-pre-set`, `property-set`, `property-pre-reset`, `property-reset`). So the audio qube doesn't get them.

I ran only items 1 and 3. The steps below are for item 3.

### Steps to reproduce

1. In `sys-wireguard`, as root, write a WireGuard config without a `DNS=` line:
   ```
   printf '[Interface]\nAddress = 10.66.0.2/32\n' > /etc/wireguard/wireguard.conf
   ```
2. Run `50-sys-wireguard-var` from `salt/sys-wireguard/files/server/qubes-firewall.d/`, then load `55-sys-wireguard-tunnel` and `60-sys-wireguard-nat` from the same folder with `nft -f`.
3. In a client qube, ping an address behind the tunnel and open a TCP connection to port 443:
   ```
   ping -c3 -W1 <address behind the tunnel>
   timeout 3 bash -c 'echo > /dev/tcp/<address behind the tunnel>/443'
   ```

### Expected behavior

Only DNS from client qubes is dropped, because there is no DNS server to forward it to.

### Actual behavior

None of the pings or TCP packets leave through the tunnel interface. With no qusal rules loaded, 3 of each leave.

<details><summary><strong>Decisive lines</strong></summary>

These come from a bare-metal Qubes OS 4.3.2 run that used a dummy `wg0` instead of a real tunnel. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/ben-grande__qusal__147/README.md).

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
