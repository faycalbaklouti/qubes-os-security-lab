# xen-netfront: do not read RX responses twice

`xennet_get_responses()` copies each RX response from the shared ring and checks that `offset + status` fits in
the granted page. For every slot after the first, `xennet_fill_frags()` copies the response from the ring a
second time and builds the fragment from that unchecked copy. A backend that changes the slot between the two
reads makes the frontend build a fragment that runs past the end of the granted page. The patch keeps the
checked values in the slot's fragment and uses them in `xennet_fill_frags()`.

## Result

| Kernel | Slots rewritten by the backend | Multi-frag SKBs | Fragments checked | Fragments past the page |
|---|---|---|---|---|
| stock `7.4.0-rc6-gxnkstock` (`c7e6e95444f8`) | 11790 | 8164 | 21319 | **27** |
| patched `7.4.0-rc6-gxnkpatched` | 9084 | 6985 | 19994 | **0** |

Unpatched frontend console (`logs/netfront-stock-3/console-e2e-gx-nf.log`):

```
nf_rx_probe: valid multi-frag sample frag[1/2] off=0 size=338 (off+size=338 <= PAGE_SIZE=4096) skb_len=4420
nf_rx_probe: OOB hit #1 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
nf_rx_probe: OOB hit #2 frag[1/2] off=4000 size=3000 (off+size=7000 > PAGE_SIZE=4096) skb_len=7082 data_len=6840
...
nf_rx_probe: summary ifname=eth0 total_skbs=88507 multi_frag_skbs=8164 total_frags_checked=21319 oob_hits=27 last_oob=(off=4000,size=3000)
```

Patched frontend (`logs/netfront-netfront-patched/console-e2e-gx-nf.log`):

```
nf_rx_probe: summary ifname=eth0 total_skbs=68237 multi_frag_skbs=6985 total_frags_checked=19994 oob_hits=0 last_oob=(off=0,size=0)
```

Backend side of the patched run: `nb_rx_racer:nb_rx_racer_exit: stopped: batches=35222 multi_frames=9979 raced_slots=9084`.

## How it was run

Dom0: Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, KSM off. Guests `e2e-gx-nb` (backend,
`provides_network=True`) and `e2e-gx-nf` (frontend, `netvm=e2e-gx-nb`), both PVH, 2 vCPUs, 2000 MB, both on the
kernel under test. Each case starts from freshly booted guests (`scripts/boot-variant.sh`).

`scripts/gx-net.sh netfront <variant>`:

1. Frontend: `insmod nf_rx_probe.ko ifname=eth0`. It is a read-only kprobe on `gro_receive_skb()` that checks
   `skb_frag_off() + skb_frag_size() > PAGE_SIZE` for every fragment of every SKB received on eth0.
2. Backend: `insmod nb_rx_racer.ko ifname=vif<N>.0 bad_offset=4000 bad_status=3000 delay_step_ns=250 max_delay_ns=30000`.
   It simulates a compromised backend: a kernel thread per queue watches `rsp_prod` of the real xen-netback RX
   ring and, right after a multi-slot packet is published, rewrites the continuation slot's `offset`/`status`
   to 4000/3000 with a varying delay, so that some rewrites land between the frontend's two reads.
3. Five rounds of `ping -c 240 -i 0.005 -s 6000` and a 100 MiB HTTP download from the backend.
4. Assertions: the backend rewrote at least one slot, the frontend saw multi-frag SKBs, and `oob_hits > 0` on
   stock, `oob_hits = 0` on patched.

The race is timing-dependent. The rewritten slots that the frontend had already read twice are harmless on both
kernels, so the comparison is "any fragment past the page or not", not a rate.

## Normal use

`scripts/gx-net.sh regression <variant>` on both kernels (`logs/regression-stock/`, `logs/regression-regression-patched/`):
5 pings, 20 pings of 8000 bytes (multi-slot RX), a 100 MiB HTTP download with matching sha256
(`e568ebdf...c9a4` on both sides), both guests restarted and the download repeated, `qvm-firewall` rules intact.
`scripts/reload-gxnet3.sh` (`logs/reload-*/`): vif unbind/bind in the frontend, then ping. All passed on both
kernels with no BUG/WARNING/Oops in either console. `rmmod xen_netfront` is refused in these guests ("in use")
on both kernels, so module reload was covered by the unbind/bind instead.

## Not covered

What the kernel does with the out-of-page data afterwards: no leak of frontend memory back to the backend and no
write past the page was shown. XDP was not enabled. Only `PAGE_SIZE` 4096 (x86_64).

## Earlier attempts (kept for completeness)

`logs/netfront-stock/`: the first probe version hooked `napi_gro_receive`, which no longer exists
(`register_kprobe(napi_gro_receive) failed: -2`). `logs/netfront-stock-2/` (probe on `gro_receive_skb`): pings alone
gave only 4 multi-slot packets and no multi-frag SKB reached the probe, so the run failed its own precondition.
The 100 MiB HTTP download was added to each round before `netfront-stock-3`, which is the stock result above. `logs/netback-stock/` is a
netback run in a frontend that had just run the netfront case in the same boot; it was discarded, and every case
since then starts from freshly booted guests.
