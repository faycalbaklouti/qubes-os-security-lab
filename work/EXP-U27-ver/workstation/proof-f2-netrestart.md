Starting or restarting `qubes-network` by hand while an enabled `qubes-firewall` is stopped no longer turns
forwarding on. With the stock files `systemctl restart qubes-network` succeeds in that state and the forbidden
packets keep passing (`f2-stock-netrestart`, step 2). With the change the command fails, the journal says why,
forwarding goes off and `qubes-network` retries every 5 s. In `f2-reviewed-netrestart` it had enabled forwarding
again 0.3 s after `systemctl start qubes-firewall`, with the rules enforced:

```
06:57:24.777970 network-proxy-setup.sh[1027]: qubes-firewall is enabled but not running, not enabling IP forwarding
06:57:24.780156 systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
06:57:35.268007 systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
06:57:35.279699 systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
06:57:35.592895 systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
```
