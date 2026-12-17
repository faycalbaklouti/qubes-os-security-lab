<details><summary>Throughput: 6 alternating rounds, stock vs #706 clients (bare metal, KSM off)</summary>

```
### s706fast: boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9, KSM run=0  [2026-12-12T19:53:50Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-runtime-4.19.6-7.fc41.x86_64
nr_cpus                : 6
xen_version            : 4.19.6
qubes-core-agent-networking-4.3.48-1.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
380d197238ddee2434f49c0f5807b94087d97dd860001264baf02803fe3cf380  /usr/bin/qvm-connect-tcp
gntalloc limit 1073741824
socat TCP-LISTEN:5001,reuseaddr,fork EXEC:qrexec-client-vm \'e2e-l4-ts\' qubes.ConnectTCP+5001
socat TCP-LISTEN:5002,reuseaddr,fork EXEC:qrexec-client-vm \'e2e-l4-ts\' qubes.ConnectTCP+5002
qubes-core-agent-networking-4.3.48-1.l4pr706.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
04cddb89743e56675c2923014508bedc1fcfd7bac7bc8980b08ed179026ce27b  /usr/bin/qvm-connect-tcp
gntalloc limit 1073741824
socat TCP-LISTEN:5001,reuseaddr,fork EXEC:qrexec-client-vm --buffer-size=262144 \'e2e-l4-ts\' qubes.ConnectTCP+5001
socat TCP-LISTEN:5002,reuseaddr,fork EXEC:qrexec-client-vm --buffer-size=262144 \'e2e-l4-ts\' qubes.ConnectTCP+5002
### rounds: Mbit/s per 1 GiB transfer (stock = e2e-l4-tcs on fedora-44-xfce, patched = e2e-l4-tcp on e2e-l4-t706)  [2026-12-12T19:54:18Z]
round  dir        stock    patched
1      send       10308      10881
1      recv       10450      12956
2      send       10602      11803
2      recv       10107      11946
3      send       11090      10080
3      recv       10158      10935
4      send       10458      10570
4      recv       10204      12359
5      send        9706      10582
5      recv        9098      10618
6      send       10534      10716
6      recv       10450      11882
### end s706fast  [2026-12-12T19:54:51Z]
```

Full log: `logs/throughput-abab.txt`
</details>

<details><summary>Integrity + buffer selection: stock</summary>

```
### run stock: client template fedora-44-xfce  [2026-12-12T18:17:34Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
qubes-core-agent-networking-4.3.48-1.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
socat-<public-ip>-1.fc44.x86_64
380d197238ddee2434f49c0f5807b94087d97dd860001264baf02803fe3cf380  /usr/bin/qvm-connect-tcp
gntalloc limit: 1073741824
ok
Binding TCP 'e2e-l4-ts:5001' to 'localhost:5001'...
[socat command line]
socat TCP-LISTEN:5001,reuseaddr,fork EXEC:qrexec-client-vm \'e2e-l4-ts\' qubes.ConnectTCP+5001
### send run 1  [2026-12-12T18:17:55Z]
client send 268435456 bytes 9367.5 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 0
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### send run 2  [2026-12-12T18:17:59Z]
client send 268435456 bytes 9220.5 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 0
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### send run 3  [2026-12-12T18:18:03Z]
client send 268435456 bytes 8749.9 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 0
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### recv run 1  [2026-12-12T18:18:06Z]
client recv 268435456 bytes 10468.0 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 0
server source 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### recv run 2  [2026-12-12T18:18:10Z]
client recv 268435456 bytes 10316.4 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 0
server source 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### recv run 3  [2026-12-12T18:18:14Z]
client recv 268435456 bytes 10607.3 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 0
server source 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### regression: gntalloc limit 1024 (headless qube) -> default buffers  [2026-12-12T18:18:16Z]
limit now 1024
socat TCP-LISTEN:5001,reuseaddr,fork EXEC:qrexec-client-vm \'e2e-l4-ts\' qubes.ConnectTCP+5001
client send 268435456 bytes 8577.9 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### end stock  [2026-12-12T18:18:26Z]
```

Full log: `logs/integrity-stock.txt`
</details>

<details><summary>Integrity + buffer selection + limit 1024 regression: #706</summary>

```
### run pr706: client template e2e-l4-t706  [2026-12-12T18:18:26Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-runtime-4.19.6-7.fc41.x86_64
xen_version            : 4.19.6
qubes-core-agent-networking-4.3.48-1.l4pr706.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
socat-<public-ip>-1.fc44.x86_64
04cddb89743e56675c2923014508bedc1fcfd7bac7bc8980b08ed179026ce27b  /usr/bin/qvm-connect-tcp
gntalloc limit: 1073741824
ok
Binding TCP 'e2e-l4-ts:5001' to 'localhost:5001'...
[socat command line]
socat TCP-LISTEN:5001,reuseaddr,fork EXEC:qrexec-client-vm --buffer-size=262144 \'e2e-l4-ts\' qubes.ConnectTCP+5001
### send run 1  [2026-12-12T18:18:47Z]
client send 268435456 bytes 9066.2 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 1
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### send run 2  [2026-12-12T18:18:51Z]
client send 268435456 bytes 10063.0 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 1
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### send run 3  [2026-12-12T18:18:55Z]
client send 268435456 bytes 9793.7 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 1
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### recv run 1  [2026-12-12T18:18:58Z]
client recv 268435456 bytes 9733.7 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 1
server source 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### recv run 2  [2026-12-12T18:19:02Z]
client recv 268435456 bytes 9741.1 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 1
server source 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### recv run 3  [2026-12-12T18:19:06Z]
client recv 268435456 bytes 10414.5 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
client processes with --buffer-size=262144 during run (0 after close): 1
server source 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### regression: gntalloc limit 1024 (headless qube) -> default buffers  [2026-12-12T18:19:08Z]
limit now 1024
socat TCP-LISTEN:5001,reuseaddr,fork EXEC:qrexec-client-vm \'e2e-l4-ts\' qubes.ConnectTCP+5001
client send 268435456 bytes 9736.6 Mbit/s sha 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
server sink 268435456 0457c4ab002a837fc39419a2ddeddd81e380453e508007e483774513a484b9a7
### end pr706  [2026-12-12T18:19:18Z]
```

Full log: `logs/integrity-pr706.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head dc20f23b: https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3166916229 (success).
</details>
