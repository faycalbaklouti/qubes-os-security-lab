# XL-033B Live Lab Verification (`xen44` / r44)

Leads tested: `X44-0247-01`, `X44-0248-01`, `X44-0249-02`, `X44-0253-04` (source verdicts in `R/XV-026/VERIFY.md`).
No fixes were written in this lane.

## Common Lab Environment

- **Kit and VM**: `xenlab` nested Xen VM `XL-033B-1` (`xen44` release image, 4 vCPUs, 8191 MB RAM, QEMU `mem-merge=off`, `noreboot`).
- **Host (`aws` / `xenlab`)**: `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, `/sys/kernel/mm/ksm/run = 0`.
- **Nested dom0 (`xen44`)**: `dom0_boot_id=46279497-332c-4703-a5cb-bbf133a29da4`, `/sys/kernel/mm/ksm/run = 0`, kernel `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64 GNU/Linux`.
- **Xen version (`xl info`)**: `xen_version: 4.22.0`, `xen_scheduler: credit2`, `virt_caps: pv hvm hap gnttab-v1`, `cc_compiler: gcc (Debian 14.2.0-19) 14.2.0`, `build_id: 1732212c769a56f201d9028c8c9b09debda9d5bd`, `xen_commandline: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`.
- **Tree and image provenance**: `xen44` image (`image_sha512=78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`) built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` `d45d5687f1` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches, digest `8219423adab3086457d293f2c88645522627f4a9d2f067116358793bde67a528`). Note: `rpm -q xen-hypervisor` is not applicable on Debian 13 `xenlab` where Xen and tools are installed via `make install-tools` from r44.
- **Kit differences from bare-metal Qubes OS**: Xen runs nested under KVM on `aws` with a Debian 13.8 PV dom0, `xl`, XTF PVH64/HVM64/PV64 domains, stock C `xenstored`, and stock `vchan-socket-proxy` (instead of `qubesd` / Fedora dom0). For `X44-0247-01`, nested KVM tick preemption affects 1-vCPU producer continuity on an in-cache ring, which is reported separately alongside the 2-vCPU runs below.
- **Full environment and dmesg logs**: `logs/env-xl033b-1.log`, `logs/normal-baseline-xen44.log`, `logs/xenlab-dmesg-xl033b-1.log`.
- **Upstream XTF sanity baseline (`logs/normal-baseline-xen44.log`)**: `test-pv64-example` (`SUCCESS`) and `test-hvm64-selftest` (`SUCCESS`, including `Test: Xenstore read / Found domid 48`) both pass with `xenstored` healthy (`xenstored_pid=675 dom0_id=0`).

---

## X44-0247-01
LAB X44-0247-01: reproduced

- **Defect**: Unbounded drain loop `while (libxenvchan_data_ready(ctrl))` in `tools/vchan/vchan-socket-proxy.c:286-291` (`discard_buffers()`) after peer disconnect (`srv_live = 0`).
- **Where it ran**: `XL-033B-1` (`xen44` release, `dom0_boot_id=46279497-332c-4703-a5cb-bbf133a29da4`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`).
- **Versions**: Xen `4.22.0` (r44), `/usr/bin/vchan-socket-proxy` (`sha256: d49b92e47e0d18dcf3841f98c9069328102bb3e847d43f37a14ad85c3d1047fb`), `libxenvchan.so.4.22` (r44).
- **KSM state**: `aws` host `ksm/run = 0`, QEMU `mem-merge=off`, nested `xen44` dom0 `ksm/run = 0`.
- **Setup and commands to reproduce / verify a fix**:
  Stock dom0 `/usr/bin/vchan-socket-proxy -v --state-path=... --reconnect-marker=1 <domid> /local/domain/<domid>/data/vc /tmp/<name>.sock` (same client-mode flags `libxl_dm.c:2421-2429` passes for Linux stub domains) connected to an unprivileged PVH64 XTF vchan server (`scripts/xl033b-vchan/`, 1 MiB right ring via `right_order=20`, 256 granted pages, `cli_notify=0` so zero notification hypercalls are requested).
  ```sh
  # On aws:
  xenlab start XL-FIX-1 xen44 release
  xenlab copy XL-FIX-1 /srv/qubes-lab/runs/completion-20261212/XL-033B/scripts/xl033b-vchan /opt/xtf/tests/
  xenlab copy XL-FIX-1 /srv/qubes-lab/runs/completion-20261212/XL-033B/scripts/run_0247_01.py /root/run_0247_01.py
  xenlab ssh XL-FIX-1 'make -C /opt/xtf -j4' < /dev/null
  xenlab ssh XL-FIX-1 'python3 /root/run_0247_01.py' < /dev/null
  xenlab stop XL-FIX-1
  ```
- **Decisive lines verbatim (`logs/x44-0247-01-xen44.log`)**:
  Control (peer only clears `srv_live=0` and sends 1 event, then rearms for a second connection):
  ```text
  === RUN control (mode=control, vcpus=1, cpus=any) ===
  sock1_greeting=b'HELLO-1\n'
  sock1_eof=True extra_bytes_before_eof=0
  control_during_2s: proxy_pid=9561 alive=True cpu_pct=0.0% cpu_s=0.000s dt=2.000s wchan=__skb_wait_for_more_packets
  sock2_greeting=b'HELLO-2\n'
  [2026-12-22 06:29:51] XL033B-VC control cli_live=0 after_ms=0
  ```
  1-vCPU unpinned guest (`cli_notify=0`, 4 pCPU VM shared with 4-vCPU dom0):
  ```text
  === RUN spin1-1vcpu-unpinned (mode=spin1, vcpus=1, cpus=any) ===
  sock1_greeting=b'HELLO-1\n'
  sock1_eof=True extra_bytes_before_eof=0
  [2026-12-22 06:29:58] XL033B-VC spin done elapsed_ms=4000 bsp_adv=9555 ap_adv=0 bytes_drained=80003072 cli_live_at_end=0 close_us=3818 post_stop_closed=1 after_ms=0
  ```
  3x reproduction with 2-vCPU guest (`cpus="2-3"`, dom0 `0-1`, `cli_notify=0`, eliminating nested-KVM single-vCPU tick gaps):
  ```text
  === RUN spin2-r1 (mode=spin2, vcpus=2, cpus=2-3) ===
  sock1_greeting=b'HELLO-1\n'
  sock1_eof=True extra_bytes_before_eof=0
  sock2_during_spin=TIMEOUT (no greeting; proxy stuck in discard_buffers)
  spin_during_window: proxy_pid=9682 alive=True cpu_pct=100.0% cpu_s=2.000s dt=2.000s
  --- gdb backtrace during spin ---
  0x00007f4c9c2e1472 in libxenvchan_read () from /lib/libxenvchan.so.4.22
  #0  0x00007f4c9c2e1472 in libxenvchan_read () from /lib/libxenvchan.so.4.22
  #1  0x000055c9544da4dd in data_loop ()
  #2  0x000055c9544d98a6 in main ()
  [2026-12-22 06:30:03] XL033B-VC spin done elapsed_ms=4000 bsp_adv=5000779 ap_adv=2919682 bytes_drained=64885178368 cli_live_at_end=1 close_us=0 post_stop_closed=1 after_ms=0

  === RUN spin2-r2 (mode=spin2, vcpus=2, cpus=2-3) ===
  sock2_during_spin=TIMEOUT (no greeting; proxy stuck in discard_buffers)
  spin_during_window: proxy_pid=9762 alive=True cpu_pct=100.0% cpu_s=2.000s dt=2.000s
  #0  0x00007f5d8d4fcb34 in ?? () from /lib/x86_64-linux-gnu/libc.so.6
  #1  0x00007f5d8d5acdb2 in do_recv () from /lib/libxenvchan.so.4.22
  #2  0x0000563e47a424dd in data_loop ()
  [2026-12-22 06:30:07] XL033B-VC spin done elapsed_ms=4000 bsp_adv=6626782 ap_adv=2521795 bytes_drained=74951827456 cli_live_at_end=1 close_us=0 post_stop_closed=1 after_ms=0

  === RUN spin2-r3 (mode=spin2, vcpus=2, cpus=2-3) ===
  sock2_during_spin=TIMEOUT (no greeting; proxy stuck in discard_buffers)
  spin_during_window: proxy_pid=9842 alive=True cpu_pct=100.0% cpu_s=2.000s dt=2.000s
  #0  0x00007f99eeb67f32 in libxenvchan_data_ready () from /lib/libxenvchan.so.4.22
  #1  0x00005619e1ae54c5 in data_loop ()
  [2026-12-22 06:30:12] XL033B-VC spin done elapsed_ms=4000 bsp_adv=6773266 ap_adv=2776529 bytes_drained=78237302784 cli_live_at_end=1 close_us=0 post_stop_closed=1 after_ms=0

  === RUN spin2-destroy (mode=spin2_long, vcpus=2, cpus=2-3) ===
  sock2_during_spin=TIMEOUT (no greeting; proxy stuck in discard_buffers)
  spin_during_window: proxy_pid=9920 alive=True cpu_pct=100.0% cpu_s=2.000s dt=2.000s
  #0  0x00007fc899b70dc4 in do_recv () from /lib/libxenvchan.so.4.22
  #1  0x000055d6d11fa4dd in data_loop ()
  destroying spinning guest via xl destroy...
  post_stop: proxy exited rc=0
  ```
- **Observation notes**:
  - In all three `spin2` runs, `vchan-socket-proxy` stayed pinned at `100.0%` of one dom0 vCPU (`2.000s` CPU in `2.000s` wall time) inside `discard_buffers()` (inlined into `data_loop()`, sampled by `gdb` inside `libxenvchan_read`, `do_recv`, and `libxenvchan_data_ready`), draining 64.9 GB, 75.0 GB, and 78.2 GB after `srv_live=0` with `cli_notify=0`, while blocking the next UNIX socket connection (`sock2_during_spin=TIMEOUT`).
  - Once the guest stopped advancing `right.prod` (or was destroyed via `xl destroy`), `discard_buffers()` exited immediately (`post_stop_closed=1 after_ms=0`). Because `sock2` had connected into the listen backlog while `srv_live` was still `0`, `accept()` then picked up `sock2`, attempted `--reconnect-marker=1` on the closed vchan, printed `failed to send reconnect marker`, and exited `rc=0`.
  - With a single unpinned vCPU (`spin1-1vcpu-unpinned`) on this nested 4-pCPU VM, `discard_buffers()` still drained `80,003,072` bytes (76x the 1 MiB ring) past `srv_live=0` in `3.818 ms` (~21 GB/s), until a ~40-100 us nested-KVM / credit2 preemption gap on the single guest vCPU let `vchan-socket-proxy` empty the 1 MiB ring and exit the loop.
- **Normal-use check**: `control` run verified `HELLO-1\n` delivery, clean disconnect (`cli_live=0 after_ms=0`), `0.0%` proxy CPU over 2.0s (`wchan=__skb_wait_for_more_packets` in `accept()`), and clean second connection receiving `HELLO-2\n`.
- **Evidence tier**: Live pre-fix effect (nested `xen44` release VM, stock dom0 `/usr/bin/vchan-socket-proxy` + unprivileged PVH64 XTF vchan server, 3x reproduced + `xl destroy` recovery + 1-vCPU observation + normal disconnect/reconnect control).

---

## X44-0248-01
LAB X44-0248-01: blocked safety-policy-no-crash-poc

- **Defect**: `domain_memory_add()` (`tools/xenstored/domain.c:2084-2085`), `db_write()` (`tools/xenstored/core.c:621-629`), and `write_node_raw()` (`tools/xenstored/core.c:854-856`) return an error code on `ACC_MEM` quota failure without setting `errno`, while `do_set_perms()` (`core.c:1867-1868`, right after `acc_add_changed_dom()` zeros `errno` at `domain.c:1057`) and `do_write()` (`core.c:1621-1622`) return `errno`, allowing a `0` return without a reply and hitting `assert(conn->in == NULL)` (`core.c:2158`).
- **Why blocked**: Executing or writing a guest-side PoC crash input that fills `ACC_MEM` to trigger an unpatched `SIGABRT` crash of dom0 `xenstored` is withheld under safety policy against generating functional crash PoCs for unpatched vulnerabilities.
- **Where runtime/build checks ran**: `XL-033B-1` (`xen44` release, `dom0_boot_id=46279497-332c-4703-a5cb-bbf133a29da4`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`).
- **Versions**: Xen `4.22.0` (r44), `/usr/sbin/xenstored` (`sha256: 56fa46efa64de4d75eeb4f5b64c865044c4d5bbe82fdbbf0ce9c35779a00872a`).
- **KSM state**: `aws` host `ksm/run = 0`, QEMU `mem-merge=off`, nested `xen44` dom0 `ksm/run = 0`.
- **Commands run (non-crashing build/config/baseline verification only)**:
  ```sh
  xenlab ssh XL-033B-1 'sha256sum /usr/sbin/xenstored; strings /usr/sbin/xenstored | grep -E "^(conn->in == NULL|__assert_fail)$"; cat /usr/lib/systemd/system/xenstored.service; xenstore-control quota' < /dev/null
  ```
- **Decisive lines verbatim (`logs/x44-0248-01-check.log`)**:
  ```text
  56fa46efa64de4d75eeb4f5b64c865044c4d5bbe82fdbbf0ce9c35779a00872a  /usr/sbin/xenstored
  __assert_fail
  conn->in == NULL
  ```
  ```text
  [Service]
  Type=notify
  NotifyAccess=all
  RemainAfterExit=true
  ExecStartPre=/bin/grep -q control_d /proc/xen/capabilities
  ExecStart=/etc/xen/scripts/launch-xenstore
  ```
  ```text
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
  ```
- **Normal-use check**: Benign below-quota `XS_WRITE` and `XS_SET_PERMS` from an unprivileged PVH64 guest succeeded cleanly (`logs/x44-0249-02-xen44.log`, `RUN normal`: `XL033B-RM normal set_perms norm_p -> type=14 (OK)`), and upstream `test-pv64-example` / `test-hvm64-selftest` passed (`logs/normal-baseline-xen44.log`) with `xenstored_pid=675 dom0_id=0`.
- **Evidence tier**: Live binary/config inspection + static source verification + normal-use baseline only (NOT a live crash reproduction). Shipped `/usr/sbin/xenstored` has assertions enabled (`__assert_fail` + `conn->in == NULL` present), default quotas (`memory=2621440`, `nodes=1000`, `node-permissions=5`, `path-max=2048`, `node-size=2048`), and `xenstored.service` has no `Restart=` directive.

---

## X44-0249-02
LAB X44-0249-02: reproduced

- **Defect**: `rm_node()` (`tools/xenstored/core.c:1735-1749`) treats `WALK_TREE_ERROR_STOP` from `walk_node_tree()` as store corruption and invokes `corrupt()` -> `check_store()` (`core.c:2502-2521`), reachable by any single unprivileged guest inside an open transaction via either (a) the 2-node cached-parent / non-tx-deleted-child sequence (`ENOENT` with `funcs->enoent == NULL`) or (b) exhausting `ACC_TRANSNODES` (1024) during `walk_node_tree()`'s `read_node()` (`ENOSPC`). Repeated `XS_RM` in the same transaction re-triggers `corrupt()` + `check_store()` each time.
- **Where it ran**: `XL-033B-1` (`xen44` release, `dom0_boot_id=46279497-332c-4703-a5cb-bbf133a29da4`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`).
- **Versions**: Xen `4.22.0` (r44), `/usr/sbin/xenstored` (`sha256: 56fa46efa64de4d75eeb4f5b64c865044c4d5bbe82fdbbf0ce9c35779a00872a`), default quotas (`transaction-nodes: 1024`).
- **KSM state**: `aws` host `ksm/run = 0`, QEMU `mem-merge=off`, nested `xen44` dom0 `ksm/run = 0`.
- **Commands to reproduce / verify a fix**:
  ```sh
  # On aws:
  xenlab start XL-FIX-1 xen44 release
  xenlab copy XL-FIX-1 /srv/qubes-lab/runs/completion-20261212/XL-033B/scripts/xl033b-xs-rm /opt/xtf/tests/
  xenlab copy XL-FIX-1 /srv/qubes-lab/runs/completion-20261212/XL-033B/scripts/run_0249_02.sh /root/run_0249_02.sh
  xenlab ssh XL-FIX-1 'make -C /opt/xtf -j4' < /dev/null
  xenlab ssh XL-FIX-1 'bash /root/run_0249_02.sh' < /dev/null
  xenlab stop XL-FIX-1
  ```
- **Decisive lines verbatim (`logs/x44-0249-02-xen44.log`)**:
  Path A — 2-node cached parent / non-tx deleted child (reproduced 3/3 times: `twonode-r1` domid 5, `twonode-r2` domid 6, `twonode-r3` domid 7):
  ```text
  === RUN twonode-r1 (mode=twonode) ===
  [2026-12-22 05:13:12] XL033B-RM twonode tx_start -> type=6 tx=1
  [2026-12-22 05:13:12] XL033B-RM twonode tx read data/p2 -> type=2 (root)
  [2026-12-22 05:13:12] XL033B-RM twonode non-tx rm data/p2/c -> type=13 (OK)
  [2026-12-22 05:13:12] XL033B-RM twonode tx rm #1 data/p2 -> type=16 (EIO)
  [2026-12-22 05:13:12] XL033B-RM twonode tx rm #2 data/p2 -> type=16 (EIO)
  [2026-12-22 05:13:12] XL033B-RM twonode tx_end(F) -> type=7 (OK)
  --- journalctl -t xenstored since 2026-12-22 05:13:12 ---
  Dec 22 05:13:12 xen44 xenstored[675]: corruption detected by connection 5: err No such file or directory: error when deleting sub-nodes of /local/domain/5/data/p2
  Dec 22 05:13:12 xen44 xenstored[675]: Checking store ...
  Dec 22 05:13:12 xen44 xenstored[675]: Checking store complete.
  Dec 22 05:13:12 xen44 xenstored[675]: corruption detected by connection 5: err No such file or directory: error when deleting sub-nodes of /local/domain/5/data/p2
  Dec 22 05:13:12 xen44 xenstored[675]: Checking store ...
  Dec 22 05:13:12 xen44 xenstored[675]: Checking store complete.
  ```
  (Identical double `corrupt()` + `check_store()` output for connection 6 in `twonode-r2` and connection 7 in `twonode-r3`.)
  Path B — `ACC_TRANSNODES` (1021 nonexistent `XS_READ`s + `XS_RM` on directory with children; reproduced 3/3 times: `transnodes-r1` domid 8, `transnodes-r2` domid 9, `transnodes-r3` domid 10):
  ```text
  === RUN transnodes-r1 (mode=transnodes) ===
  [2026-12-22 05:13:13] XL033B-RM transnodes tx_start -> type=6 tx=1
  [2026-12-22 05:13:13] XL033B-RM transnodes 1021 reads ENOENT=1021
  [2026-12-22 05:13:13] XL033B-RM transnodes tx rm #1 data/p1 -> type=16 (EIO)
  [2026-12-22 05:13:13] XL033B-RM transnodes tx rm #2 data/p1 -> type=16 (EIO)
  [2026-12-22 05:13:13] XL033B-RM transnodes tx_end(F) -> type=7 (OK)
  Dec 22 05:13:13 xen44 xenstored[675]: corruption detected by connection 8: err No space left on device: error when deleting sub-nodes of /local/domain/8/data/p1
  Dec 22 05:13:13 xen44 xenstored[675]: Checking store ...
  Dec 22 05:13:13 xen44 xenstored[675]: Checking store complete.
  Dec 22 05:13:13 xen44 xenstored[675]: corruption detected by connection 8: err No space left on device: error when deleting sub-nodes of /local/domain/8/data/p1
  Dec 22 05:13:13 xen44 xenstored[675]: Checking store ...
  Dec 22 05:13:13 xen44 xenstored[675]: Checking store complete.
  ```
  (Identical double `corrupt()` + `check_store()` output for connection 9 in `transnodes-r2` and connection 10 in `transnodes-r3`; `xenstored` remained alive at PID 675 throughout.)
- **Normal-use check**: `RUN normal` (`domid=4`) created `data/norm_p` and `data/norm_p/c`, ran `XS_SET_PERMS`, read `data/norm_p/c`, opened a transaction, read and removed `data/norm_p`, and committed (`tx_end(T) -> type=7 (OK)`) with `-- No entries --` in `journalctl -t xenstored` and `xenstored_pid=675 dom0_id=0`.
- **Evidence tier**: Live pre-fix effect (nested `xen44` release VM, stock dom0 `xenstored` + unprivileged PVH64 XTF guest, 3x reproduced on both `twonode` and `transnodes` paths + normal baseline).

---

## X44-0253-04
LAB X44-0253-04: reproduced

- **Defect**: `domain_acc_add()` (`tools/xenstored/domain.c:1884-1890`), called from `delnode_sub()` -> `domain_nbentry_dec()` (`core.c:1704`) with `no_dom_alloc = true`, calls `corrupt(conn, "Missing domain %u\n", domid)` -> `check_store()` and returns `WALK_TREE_ERROR_STOP`, causing `rm_node()` (`core.c:1744`) to trigger a second `corrupt()` -> `check_store()` in the same `XS_RM` request when Guest A deletes a transaction-cached subtree containing a child node owned by a since-destroyed Guest B.
- **Where it ran**: `XL-033B-1` (`xen44` release, `dom0_boot_id=46279497-332c-4703-a5cb-bbf133a29da4`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`).
- **Versions**: Xen `4.22.0` (r44), `/usr/sbin/xenstored` (`sha256: 56fa46efa64de4d75eeb4f5b64c865044c4d5bbe82fdbbf0ce9c35779a00872a`).
- **KSM state**: `aws` host `ksm/run = 0`, QEMU `mem-merge=off`, nested `xen44` dom0 `ksm/run = 0`.
- **Commands to reproduce / verify a fix**:
  ```sh
  # On aws:
  xenlab start XL-FIX-1 xen44 release
  xenlab copy XL-FIX-1 /srv/qubes-lab/runs/completion-20261212/XL-033B/scripts/xl033b-xs-dom /opt/xtf/tests/
  xenlab copy XL-FIX-1 /srv/qubes-lab/runs/completion-20261212/XL-033B/scripts/run_0253_04.py /root/run_0253_04.py
  xenlab ssh XL-FIX-1 'make -C /opt/xtf -j4' < /dev/null
  xenlab ssh XL-FIX-1 'python3 /root/run_0253_04.py' < /dev/null
  xenlab stop XL-FIX-1
  ```
- **Decisive lines verbatim (`logs/x44-0253-04-xen44.log`)**:
  Reproduced 3/3 times (`missing-r1` domA=39/domB=40, `missing-r2` domA=41/domB=42, `missing-r3` domA=43/domB=44):
  ```text
  === RUN missing-r1 (mode=missing) ===
  domA=39 domB=40
  --- xenstore-ls -p /local/domain/39/data/shared ---
  bnode = "fromB"  . . . . . . . . . . . . . . . . . . . . . .  (n40,b39)
  domB=40 destroyed before A XS_RM
  [2026-12-22 06:46:33] XL033B-DOM A tx read data/shared -> type=2 (dir)
  [2026-12-22 06:46:33] XL033B-DOM A tx read data/shared/bnode -> type=2 (fromB)
  [2026-12-22 06:46:34] XL033B-DOM A missing tx rm #1 data/shared -> type=16 (EIO)
  [2026-12-22 06:46:34] XL033B-DOM A missing tx rm #2 data/shared -> type=16 (EIO)
  [2026-12-22 06:46:34] XL033B-DOM A missing tx_end(F) -> type=7 (OK)
  --- journalctl -t xenstored (isolated to this run) ---
  Dec 22 06:46:34 xen44 xenstored[675]: corruption detected by connection 39: err No such file or directory: Missing domain 40
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store ...
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store complete.
  Dec 22 06:46:34 xen44 xenstored[675]: corruption detected by connection 39: err No such file or directory: error when deleting sub-nodes of /local/domain/39/data/shared
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store ...
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store complete.
  Dec 22 06:46:34 xen44 xenstored[675]: corruption detected by connection 39: err No such file or directory: Missing domain 40
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store ...
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store complete.
  Dec 22 06:46:34 xen44 xenstored[675]: corruption detected by connection 39: err No such file or directory: error when deleting sub-nodes of /local/domain/39/data/shared
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store ...
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store complete.
  ```
  Run 2 (`domA=41, domB=42`) and Run 3 (`domA=43, domB=44`) reproduced the exact same double `Missing domain <B>` + `error when deleting sub-nodes` sequence on BOTH `XS_RM #1` and `XS_RM #2` (4 full `check_store()` passes per 2 `XS_RM` calls, even stronger than the verifier's expectation that only `XS_RM #1` would trigger `Missing domain`), and additionally revealed a side effect in `check_store()`:
  ```text
  Dec 22 06:46:34 xen44 xenstored[675]: corruption detected by connection 41: err No such file or directory: Missing domain 42
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store ...
  Dec 22 06:46:34 xen44 xenstored[675]: clean_store: '15313' is orphaned!
  Dec 22 06:46:34 xen44 xenstored[675]: Checking store complete.
  ```
  and in `missing-r3` (`domA=43, domB=44`):
  ```text
  Dec 22 06:46:35 xen44 xenstored[675]: clean_store: '15313' is orphaned!
  Dec 22 06:46:35 xen44 xenstored[675]: clean_store: '16109' is orphaned!
  ```
  (`15313` and `16109` are leaked generation-prefixed transaction entries left orphaned in the store across subsequent `check_store()` scans after `missing-r1` and `missing-r2` aborted their transactions.)
- **Normal-use check**: `RUN normal` (`domA=37, domB=38`, Guest B stayed alive while Guest A ran `XS_RM(tx, "data/shared")` and committed `XS_TRANSACTION_END(T)`) returned `type=13 (OK)` and `type=7 (OK)` with `-- No entries --` in `journalctl -t xenstored` and `xenstored_pid=675 dom0_id=0`.
- **Evidence tier**: Live pre-fix effect (nested `xen44` release VM, stock dom0 `xenstored` + two unprivileged PVH64 XTF domains, 3x reproduced + normal two-domain baseline).

---

## Cleanup Verification

- `xenlab stop XL-033B-1` stopped QEMU and deleted its overlay disk (`xenlab: XL-033B-1 stopped, overlay deleted; serial log kept in /srv/qubes-lab/xenlab/run/XL-033B-1`).
- `xenlab list --running`: `running 0/8; MemAvailable 116 GB; 805 GB free disk; ksm/run 0`.
- `pgrep -af XL-033B`: no processes remaining.
