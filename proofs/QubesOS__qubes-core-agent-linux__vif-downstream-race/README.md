# `@downstream` address eviction by `vif-route-qubes` offline logic, reproduced in an isolated netns

In `qubes-core-agent-linux`, `network/vif-route-qubes:224-225` runs the following, and reading the code shows no lock or reference count around it:

```bash
nft "$nftables_cmd element $ipt qubes allowed { \"$vif\" . $addr }
$nftables_cmd element $ipt qubes downstream { $addr }"
```

`@allowed` entries are keyed on the `vif` name and address, while `@downstream` entries are keyed on the address alone. From this, we infer that if a new `vif` with the same IP comes `online` before the old `vif` finishes `offline`, the delayed `offline` would delete `$addr` from `set downstream` in `table ip qubes` while the new `vif` remains in `@allowed`. The rule `ip saddr @downstream counter drop` (`network/qubes-antispoof.nft:14`) would then no longer match that address.

Source: [`network/vif-route-qubes` lines 220-227](https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/vif-route-qubes#L220-L227), [`network/qubes-antispoof.nft` lines 1-20](https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/qubes-antispoof.nft#L1-L20)

## Isolated netns reproduction

The set eviction was reproduced in an isolated Linux network namespace using the unmodified `r43` `qubes-antispoof.nft`. This output shows `set downstream` after the delayed `offline` for `vif10.0`:

```text
=== AFTER delayed vif10.0 offline ===
table ip qubes {
	set downstream {
		type ipv4_addr
	}
}
```

A `grep` of `vif-route-qubes` found no `flock` or other locking inside the script.

## Scope and limits

No end-to-end security impact was demonstrated.

An overlapping Xen hotplug `online`/`offline` event was not triggered on a live Qubes OS 4.3.2 `sys-firewall` qube, so it is not established that this ordering occurs in practice. No packets were sent to test whether spoofed traffic gets through. Locking or serialization outside `vif-route-qubes` was not tested.

The output above shows only `set downstream`. It does not show the contents of `@allowed`, and this note does not record the full commands used to set up the namespace and replay the events.

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium ran the isolated netns check and wrote the original proof note, Claude Sonnet 5.6 rewrote this proof note, and no human checked it by hand.
