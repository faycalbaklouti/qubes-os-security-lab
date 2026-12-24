# qubes.GetDate passthrough code and default policy on Qubes OS 4.3.2

Inspection of a live Qubes OS 4.3.2 `dom0` (`qubes-core-dom0-4.3.51-1.fc41.noarch`) showed that the default policy allows `qubes.GetDate` calls to `dom0`, and that `/etc/qubes-rpc/qubes.GetDate` contains a passthrough to the `clockvm`. No payload was sent through this path.

## Observed

These are lines 34 and 35 of `/etc/qubes/policy.d/90-default.policy`:

```text
34:qubes.GetDate  *  @tag:anon-vm  @anyvm  deny
35:qubes.GetDate  *  @anyvm        @anyvm  allow target=dom0
```

This is the passthrough code in `/etc/qubes-rpc/qubes.GetDate`:

```python
# passthrough request to the clockvm
p = clockvm.run_service("qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL)
p.wait()
```

## Inferred from the policy and code

Line 34 denies the call for `anon-vm` qubes, and line 35 allows it for other qubes with `dom0` as the target. By this reading, a qube with `netvm=None`, such as a vault, can make the call.

The excerpt passes `stdout=None` to `run_service` and calls `p.wait()` without a timeout. It shows no format validation or byte limit on the `clockvm` output. This suggests that a compromised `clockvm` (typically `sys-net`) could return arbitrary data to a calling qube, without the UTC timestamp validation done in `qvm-sync-clock`. This behavior was not demonstrated.

The same passthrough exists in the `r44` code.

## Scope and limits

`qubes.GetDate` was not replaced inside a live `sys-net` `clockvm`, and no binary payload was transmitted to a `netvm=None` AppVM. Qubes OS 4.4 was not boot-tested. No end-to-end security impact was demonstrated.

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium inspected live Qubes OS 4.3.2 `dom0` and wrote the original proof note, Claude Sonnet 5.6 rewrote this proof note, and no human checked it by hand.
