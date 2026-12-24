# qubes.GetDate passes unfiltered clockvm stdout across dom0 to offline qubes

Under default `/etc/qubes/policy.d/90-default.policy:35`, any non-`anon-vm` qube (including a `netvm=None` vault) can call `qubes.GetDate` on `dom0`. In `/etc/qubes-rpc/qubes.GetDate`, `dom0` runs `clockvm.run_service("qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL)` and waits with no regex validation, byte limit, or timeout.

A compromised `clockvm` (typically `sys-net`) can therefore send arbitrary binary data straight through `dom0` to any offline qube that invokes `qubes.GetDate`, bypassing the UTC timestamp validation enforced in `qvm-sync-clock`.

## Live inspection (Qubes OS 4.3.2, `qubes-core-dom0-4.3.51-1.fc41.noarch`, `KSM=0`)

![Live Qubes OS 4.3.2 dom0 showing 90-default.policy:35 and unfiltered /etc/qubes-rpc/qubes.GetDate](getdate-passthrough-live-4.3.2.png)

```text
34:qubes.GetDate  *  @tag:anon-vm  @anyvm  deny
35:qubes.GetDate  *  @anyvm        @anyvm  allow target=dom0
```

```python
# passthrough request to the clockvm
p = clockvm.run_service("qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL)
p.wait()
```

## Untested scope

- Did not replace `qubes.GetDate` inside a live `sys-net` clockvm to transmit a binary payload end to end into a `netvm=None` AppVM.
- Did not boot-test Qubes OS 4.4 (same passthrough exists in `r44`).

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium inspected live Qubes OS 4.3.2 dom0 and wrote this proof note, and no human checked it by hand.
