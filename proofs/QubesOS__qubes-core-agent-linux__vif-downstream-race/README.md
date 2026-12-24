# vif-route-qubes deletes live IP from @downstream on overlapping offline event

In `qubes-core-agent-linux`, `network/vif-route-qubes:224-225` runs with no lock or reference count:

```bash
nft "$nftables_cmd element $ipt qubes allowed { \"$vif\" . $addr }
$nftables_cmd element $ipt qubes downstream { $addr }"
```

If a new `vif` for the same IP comes `online` before the old `vif` finishes `offline`, the delayed `offline` deletes `$addr` from `table ip qubes { set downstream }` even though the new `vif` is still in `@allowed`. That removes `ip saddr @downstream counter drop` (`network/qubes-antispoof.nft:14`) for the restarted qube.

Source: [https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/vif-route-qubes#L220-L227](https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/vif-route-qubes#L220-L227), [https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/qubes-antispoof.nft#L1-L20](https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/qubes-antispoof.nft#L1-L20)

## Isolated netns reproduction

```text
=== AFTER delayed vif10.0 offline ===
table ip qubes {
	set downstream {
		type ipv4_addr
	}
}
```

## Untested scope

- Reproduced the nftables set eviction in an isolated Linux network namespace against the unmodified `r43` `qubes-antispoof.nft`; did not trigger an overlapping Xen hotplug `online`/`offline` event on a live Qubes OS 4.3.2 `sys-firewall` qube.
- `grep` confirmed zero `flock`/locking inside `vif-route-qubes`.

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium ran the isolated netns check and wrote this proof note, and no human checked it by hand.

