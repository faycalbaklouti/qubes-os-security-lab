# XL-056 lab results: X44-0248R-03

## X44-0248R-03 (`tools/xenstored/core.c:1172`, `tools/xenstored/watch.c:59-60, 147-181, 236-246`)

LAB X44-0248R-03: blocked safety-policy-no-dos-poc (benign live environment, quota parameters, watch-depth defaults, and normal-use XTF baselines verified on `xen44` and `xen43`; active cross-domain quota-exhaustion / event-drop DoS trigger code not generated due to defensive safety policy and upstream provider safety stops)

### Summary of findings

1. **Live benign configuration & quota verification (`xen44`, `xen43`, and read-only `perf3bm`/`perf2bm`):**
   - Both `xen44` (`r44`, Xen `4.22.0`) and `xen43` (`r43`, Xen `4.19.6`), as well as bare-metal Qubes OS 4.3.2 (`perf3bm`, `xen-hypervisor-4.19.6-7.fc41`, and `perf2bm`, `xen-hypervisor-4.19.6-9.fc41`), run the C `xenstored` daemon with identical default quotas:
     - `nodes`: `1000`
     - `watches`: `128`
     - `outstanding`: `20`
     - `memory` (hard / error level): `2621440` bytes (`2.5 MiB`)
     - `memory` (soft / warning level): `2097152` bytes (`2.0 MiB`)
     - `transactions`: `10`
     - `transaction-nodes`: `1024`
     - `node-permissions`: `5`
     - `path-max`: `2048`
     - `node-size`: `2048`
   - Read-only inspection of running domains on `perf3bm` (`logs/perf3bm_readonly.log`) confirms that normal unprivileged Qubes domains use only `5,789` to `9,579` bytes of XenStore `ACC_MEM` (`max` `8,395` to `11,348` bytes) and `64` to `107` nodes, leaving ~`2.49 MiB` of headroom below the `2,621,440`-byte hard quota.

2. **Source-verified mechanics and quantitative refinement of `XV-R07/VERIFY.md` (`r44` and `r43`):**
   - **Unlimited default watch depth (`watch.c:236-246`, `59-60`):** Standard 2-argument `XS_WATCH` requests (`n_pars == 2`, used by Linux kernel `xs_watch()` / `xenbus_watch_pathfmt()`, including `watch_otherend()` on `/local/domain/<fe>/device/vif/<id>/state`) initialize `watch->depth = -1` in `r44` (and in `r43`, `is_child()` has no depth parameter at all and matches every sub-path unconditionally). Because `watch_permitted()` (`watch.c:84-121`) allows a watch to fire whenever the node or its parent is readable by the watcher and `construct_node()` inherits parent permissions, any child path created by `<fe>` beneath `device/vif/<id>/state/...` fires `send_event()` on the backend connection.
   - **Receiver-side quota accounting and silent drop (`core.c:1172-1175`):** `send_event()` charges `len + sizeof(bdata->hdr)` against `conn->id` (the watcher, per XSA-326 commit `f6d0013364`) and silently frees `bdata` without queueing the event once `domain_memory_add_chk()` reaches `2,621,440` bytes (`domain_quota_val_exceeds()` uses `val >= quota` at `domain.c:422`), logging `"Domain %u exceeds hard memory quota, Xenstore interface to domain stalled"` (`domain.c:2036`).
   - **Single-commit ceiling vs multi-commit / multi-watch requirement (refining `VERIFY.md`):** `XV-R07/VERIFY.md` hypothesized that *one* transaction commit creating ~1,000 child nodes of ~2 KiB under `.../device/vif/0/state` queues enough events to hit a backend's `2.5 MiB` hard quota. Exact accounting shows that with **one** matching watch on the backend:
     - `canonicalize()` (`core.c:1265-1277`) enforces `strlen(name) - local_off < 2048` (`ACC_PATHLEN = 2048`), bounding canonical path length to at most `strlen("/local/domain/<id>/") + 2047` (~`2,063`–`2,067` bytes).
     - Each `XS_WATCH_EVENT` charges `len + sizeof(struct xsd_sockmsg)` = `(strlen(path) + 1 + strlen(token) + 1) + 16` ≈ `2,096`–`2,100` bytes.
     - One transaction can access at most `ACC_TRANSNODES = 1024` nodes (`transaction.c:251`), so **one** transaction commit with **one** matching watch queues at most `1024 * ~2,100 B ≈ 2,150,400 B` (~`2.05 MiB`). Combined with a typical driver domain's baseline `ACC_MEM` (~`10`–`50 KiB`), a single commit crosses the `2.0 MiB` (`2,097,152` B) **soft** quota (`"Domain %u exceeds soft memory quota"`), **not** the `2.5 MiB` (`2,621,440` B) hard quota.
     - Reaching the `2,621,440`-byte hard quota requires either (a) at least two matching backend watches on the modified subtree (e.g., multiple devices attached to the same backend domain) or (b) two or more back-to-back transaction commits within `ACC_OUTST = 20` (because `XENSTORE_RING_SIZE` is `1,024` bytes, each `poll()` iteration drains at most `1,024` bytes from the backend's `out_list` while each queued max-length node write prepares ~`2,096` bytes).

3. **Reason for `blocked` status (no live DoS trigger run) and defensive remediation notes:**
   - Writing and executing an active cross-domain quota-exhaustion / event-drop DoS trigger script was blocked by defensive safety policy (prohibiting functional DoS/exploit PoC code generation) and triggered repeated upstream provider safety stops on `ai-gateway/gemini/gemini-4-neon` and `ai-gateway-anthropic/claude-opus-5-5`. Per strict evidence-tier discipline, no live DoS reproduction is claimed.
   - **Defensive remediation directions (conceptual only; this lane writes no fix):**
     1. In Linux `drivers/xen/xenbus/xenbus_probe_backend.c` (`watch_otherend`), negotiate `XENSTORE_SERVER_FEATURE_WATCHDEPTH` and register the backend state watch with `depth = 0` (exact leaf match on `/local/domain/<fe>/device/<type>/<id>/state`) so child paths under `state/...` cannot trigger backend watch events.
     2. In `xenstored` (`send_event()`), cap the memory of queued `XS_WATCH_EVENT` buffers attributable to any single originating `req->pend.ref.domid` on a receiver's `conn->out_list` to a fraction of the receiver's `ACC_MEM` hard quota so one noisy sender cannot exhaust the receiver's remaining event headroom for unrelated domains.

### Where it ran

1. Nested KVM lab host `xenlab` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Linux `6.8.0-155-generic`, KSM `0`), using two throwaway `xenlab` VMs that were stopped and deleted immediately after baseline collection (`logs/host_env.log`, `logs/cleanup_check.log`):
   - `XL-056-r44` (`xen44 release`, dom0 `boot_id=73d45362-8466-4167-96b1-f479ffefa6a2`, `logs/xen44_baseline.log`)
   - `XL-056-r43` (`xen43 release`, dom0 `boot_id=32b4f76f-9bdb-4791-9297-d1dff5c9c7ca`, `logs/xen43_baseline.log`)
2. Read-only bare-metal Qubes OS 4.3.2 reference check on `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `logs/perf3bm_readonly.log`) and `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`). No active test or modification ran on bare metal.
3. Relevant differences between `xenlab` and a full Qubes OS system:
   - `xenlab` runs nested Xen with a Debian 13.8 PV dom0 (`gcc 14.2.0`) and `xl` toolstack rather than Fedora 41 dom0 with `qubesd`/libvirt and dedicated `sys-net`/`sys-usb` service qubes. However, the C `xenstored` daemon binary and default quota table (`domain.c:95-110`) match the Qubes `qubes-vmm-xen` `r44` and `r43` patch queues identically.

### Versions

- **`XL-056-r44` (`logs/xen44_baseline.log`):**
  - `xenlab` image `xen44.qcow2` SHA-512: `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`
  - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
  - dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
- **`XL-056-r43` (`logs/xen43_baseline.log`):**
  - `xenlab` image `xen43.qcow2` SHA-512: `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`
  - `xl info`: `xen_version : 4.19.6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
  - dom0 kernel: `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
- **Read-only Qubes OS 4.3.2 bare-metal references (`logs/perf3bm_readonly.log`):**
  - `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64`, `xen-runtime-4.19.6-7.fc41.x86_64`
  - `perf2bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`

### KSM state

- `xenlab` KVM host (`/sys/kernel/mm/ksm/run`): `0` (and QEMU `mem_merge=off` in `run/XL-056-r44/info` and `run/XL-056-r43/info`)
- `XL-056-r44` dom0 (`/sys/kernel/mm/ksm/run`): `0`
- `XL-056-r43` dom0 (`/sys/kernel/mm/ksm/run`): `0`
- `perf3bm` and `perf2bm` dom0 (`/sys/kernel/mm/ksm/run`): `0`

### Commands

```bash
# On aws (xenlab host):
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-056-r44 xen44 release
xenlab ssh XL-056-r44 'cat /sys/kernel/mm/ksm/run; xl info; xenstore-control quota; xenstore-control quota-soft' < /dev/null
xenlab xtf XL-056-r44 test-pv64-example
xenlab stop XL-056-r44

xenlab start XL-056-r43 xen43 release
xenlab ssh XL-056-r43 'cat /sys/kernel/mm/ksm/run; xl info; xenstore-control quota; xenstore-control quota-soft' < /dev/null
xenlab xtf XL-056-r43 test-pv64-example
xenlab stop XL-056-r43
xenlab list --running
```

### Decisive lines (verbatim)

From `logs/xen44_baseline.log` (`XL-056-r44`, Xen `4.22.0`):

```text
root         671       1  0 20:32 ?        00:00:00 /usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid
Quota settings:
nodes            :     1000 Nodes per domain
watches          :      128 Watches per domain
outstanding      :       20 Outstanding requests per domain
memory           :  2621440 Total Xenstore memory per domain
transactions     :       10 Active transactions per domain
transaction-nodes:     1024 Max. number of accessed nodes per transaction
node-permissions :        5 Max. number of permissions per node
path-max         :     2048 Max. length of a node path
node-size        :     2048 Max. size of a node

Quota settings:
memory           :  2097152 Total Xenstore memory per domain
```

From `logs/xen43_baseline.log` (`XL-056-r43`, Xen `4.19.6`):

```text
root         671       1  0 20:51 ?        00:00:00 /usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid
Quota settings:
nodes            :     1000 Nodes per domain
watches          :      128 Watches per domain
outstanding      :       20 Outstanding requests per domain
memory           :  2621440 Total Xenstore memory per domain (error level)
transactions     :       10 Active transactions per domain
transaction-nodes:     1024 Max. number of accessed nodes per transaction
node-permissions :        5 Max. number of permissions per node
path-max         :     2048 Max. length of a node path
node-size        :     2048 Max. size of a node

Quota settings:
memory           :  2097152 Total Xenstore memory per domain (warning level)
```

From `logs/perf3bm_readonly.log` (live Qubes OS 4.3.2 per-domain XenStore usage):

```text
=== DOM 13 ===
nodes            :      107 (max      127)
watches          :       11 (max       17)
outstanding      :        0 (max        2)
memory           :     9579 (max    11348)
transactions     :        0 (max        2)
transaction-nodes:        0 (max       10)
```

### Normal-use check

Both `XL-056-r44` (`logs/xen44_baseline.log`) and `XL-056-r43` (`logs/xen43_baseline.log`) executed `xenlab xtf <vm> test-pv64-example` cleanly before teardown:

```text
Using logfile '/var/log/xen/console/guest-test-pv64-example.log'
Executing 'xl create -F tests/example/test-pv64-example.cfg'
[2026-12-21 20:50:50] Logfile Opened
[2026-12-21 20:50:50] --- Xen Test Framework ---
[2026-12-21 20:50:50] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 20:50:50] Hello World
[2026-12-21 20:50:50] Test result: SUCCESS

Combined test results:
test-pv64-example                        SUCCESS
```

Post-cleanup check (`logs/cleanup_check.log`):

```text
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
running 0/8; MemAvailable 114 GB; 815 GB free disk; ksm/run 0
```

### Evidence tier

- **Live nested Xen (`xen44` and `xen43`) + read-only bare-metal Qubes OS 4.3.2 (`perf3bm`, `perf2bm`):** verified `xenstored` active binary, default hard/soft `ACC_MEM` and `ACC_TRANSNODES`/`ACC_PATHLEN`/`ACC_OUTST` quota values, real Qubes domain `ACC_MEM` baseline (~`5.8`–`11.3 KiB`), KSM-free environment, and normal-use XTF guest execution.
- **Source-only (`r44` and `r43` `tools/xenstored/`):** verified 2-argument `XS_WATCH` default `depth = -1`, subtree matching under `is_child()`, receiver-charged `ACC_MEM` accounting and silent drop at `2,621,440` bytes in `send_event()`, and the `~2.05 MiB` single-transaction / single-watch ceiling (`1024 * ~2,100 B`).
- **Not executed live (`blocked`):** active cross-domain `ACC_MEM` hard-quota exhaustion and concurrent peer watch-event drop were not run because functional DoS/quota-exhaustion PoC generation is prohibited by defensive safety policy and upstream provider safety stops.
