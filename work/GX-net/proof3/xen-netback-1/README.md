# xen-netback: check the control ring producer index

`xenvif_ctrl_action()` handles control-ring requests until `req_cons` reaches the `req_prod` value the frontend
wrote in the shared ring. Unlike the TX path, it never checks that `req_prod` is within one ring size, so a
frontend can make the backend handle billions of bogus requests (the index just wraps around the small ring)
with a single event. The patch rejects such a producer index with `RING_REQUEST_PROD_OVERFLOW()` and skips the
late EOI, so that frontend's control event channel stays masked until it reconnects.

## Result

| Kernel | `req_prod - req_cons` | Requests handled after one event | Control IRQ thread CPU | Ping through the backend afterwards |
|---|---|---|---|---|
| stock (`c7e6e95444f8`) | 100000000 | all 100000000, done before the 1 s sample | (under 1 s) | 3/3 |
| stock | 4294000000 | all 4294000000 after ~29 s | 2633 ticks = 26.3 s (USER_HZ 100) | 3/3 |
| patched | 100000000 | 0 (`shared_rsp_prod=1`) | 0 | 3/3 |
| patched | 4294000000 | 0 (`shared_rsp_prod=1`) | 0 ticks | 3/3 |

Stock backend, one event with `req_prod = req_cons + 4294000000` (`logs/netbackbig-netbackbig-stock/transcript.txt`):

```
ctrl_irq_thread_pid=1301
pid 1301's current scheduling policy: SCHED_FIFO
pid 1301's current scheduling priority: 50
t=6s shared_rsp_prod=854434322 ctrl_thread_cpu_ticks=559 netvm_loadavg=0.41 0.12 0.04 2/218 1510
t=11s shared_rsp_prod=1775558493 ctrl_thread_cpu_ticks=1122 netvm_loadavg=0.58 0.16 0.06 2/218 1576
t=17s shared_rsp_prod=2701607535 ctrl_thread_cpu_ticks=1696 netvm_loadavg=0.61 0.18 0.06 2/218 1642
t=23s shared_rsp_prod=3615114922 ctrl_thread_cpu_ticks=2272 netvm_loadavg=0.72 0.21 0.07 2/218 1708
t=29s shared_rsp_prod=4294000001 ctrl_thread_cpu_ticks=2633 netvm_loadavg=0.75 0.22 0.08 2/218 1774
ctrl_thread_cpu_ticks_after=2633 delta_ticks=2633 completed_after_s=29
```

Patched backend, same event (`logs/netbackbig-netbackbig-patched/`):

```
t=6s shared_rsp_prod=1 ctrl_thread_cpu_ticks=0 ...
t=17s shared_rsp_prod=1 ctrl_thread_cpu_ticks=0 ...
vif vif-1939-0 vif1939.0: Impossible number of control requests: req_prod 4294000001, req_cons 1
```

While the stock backend was looping, pings every 0.2 s from the frontend through the same backend kept working
(icmp_seq 1 to 151 all answered, slowest 1.30 ms against about 0.25 ms normally). The backend guest has 2 vCPUs; the looping
thread is bound to one of them. So this run shows CPU time burnt in the backend guest, at real-time priority,
from one event; it does not show other traffic through the backend being disrupted. The frontend can repeat it
with every new event.

## How it was run

Dom0: Qubes OS 4.3.2, Xen 4.19.6, KSM off. Guests `e2e-gx-nb` (backend, `provides_network=True`) and `e2e-gx-nf`
(frontend), PVH, 2 vCPUs, 2000 MB, freshly booted for each case on the kernel under test.

Linux xen-netfront never sets up the optional control ring (Windows PV drivers do), so the frontend side was
simulated with a test module, `nf_ctrl_fault.ko`, in the frontend guest. It allocates and grants a control
ring page, writes `ctrl-ring-ref` and `event-channel-ctrl` under its own `device/vif/0`, and the vif is then
unbound and bound again so the real xen-netback connects the control ring. Commands are written to debugfs:

- `normal` sends one valid `XEN_NETIF_CTRL_TYPE_SET_HASH_ALGORITHM` (Toeplitz) request. Both kernels answered
  `type=7, status=0`.
- `fault N` sets the shared `req_prod` to `req_cons + N` and sends one event.

`scripts/gx-net.sh netback <variant>` uses N = 100000000 and samples for 21 s; `scripts/gx-net.sh netbackbig
<variant>` uses N = 4294000000, samples every 5 s up to 130 s, reads the control IRQ thread's utime+stime from
`/proc/<pid>/stat` in the backend, and runs pings through the backend during the test.

## Normal use

Valid control request before the fault on both kernels (status 0); vif unbind/bind to connect the control ring
on both kernels; ping through the backend after the fault on both kernels. Plus the shared regression runs
(`logs/regression-*`, `logs/reload-*`: ping, 8000-byte pings, 100 MiB HTTP with sha256, guest restart, vif
unbind/bind), which passed on both kernels with no BUG/WARNING/Oops lines.

## Not covered

A real Windows frontend using the control ring for hashing after the fix (the test module only sends one
valid request). Whether the masked control event channel recovers after a frontend reconnect was not tested.
More than one vCPU worth of load (several vifs at once) was not tried.

## Earlier attempts (kept for completeness)

`logs/netback-stock/`: run in a frontend that had just run the netfront case in the same boot. The vif unbind
hit `WARNING: include/linux/mm.h:2318 at xennet_disconnect_backend+0x1e9` in the frontend and the device did
not come back; that boot also had out-of-page fragments from the netfront case, so the warning is not
attributed to anything here. Since then every case starts from freshly booted guests, and no other run showed a
warning. `logs/netback-stock-2/`: the valid request was `GET_HASH_FLAGS`, which returns
`XEN_NETIF_CTRL_STATUS_NOT_SUPPORTED` (status 1) while no hash algorithm is set, so the run stopped at its own
check; the valid request was changed to `SET_HASH_ALGORITHM`.
