<details><summary>Environment and Arm 1 (stock policy on Qubes OS 4.3.2 with v0.2.3 relay-call and qubes-air-agent): direct GrpcProxy and SSHProxy calls bypass Section A</summary>

```text
=== ENVIRONMENT ===
date_utc=2026-12-14T12:50:44Z
hostname=dom0 boot_id=<redacted>
ksm=bare metal Qubes OS 4.3.2, KSM off (ksm_run=0)
6.18.66-2.qubes.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
total_memory           : 32658
free_memory            : 28249
xen_version            : 4.19.6
54110a19ad34bb1c65f732df296d6ef1665ca5e8be5061347807277a4747b388  <stage>/relay-call
ce4a7cc0ef11408595579cf80ba1b17088e490a1751debd2daa1b2c7f2127dab  <stage>/qubes-air-agent
36f4e2e17c36acb63a0845990b4a4a8251ca6aabc7f3dd7d296c38f236c244d5  <stage>/qubesair.GrpcProxy
a59c6503a41dd57a161dbd1708e88850b22a3e9f5341cea2e85f9350ad6f5250  <stage>/qubesair.SSHProxy
b385dc0f3ddc83a57bcd47b04fb8134d80cb10c65ad7a2e589af6b9ee4503b8d  <stage>/qubesair.ConnectDesktop
=== CREATE THROWAWAY QUBES ===
=== STAGE SHIPPED v0.2.3 BINARIES & START REAL AGENTS IN relay-vm ===
Running as unit: air-rev.service; invocation ID: 73575d8a9f6745a087774a7c6280cf1b
Running as unit: air-xpra.service; invocation ID: 2932810c50d241ef861a6c5bcaee227b
Running as unit: air-agent-dev1.service; invocation ID: 9fcc0825b1124ad6be3a86ceea1f6c51
Running as unit: air-agent-secret2.service; invocation ID: a833831bc0d649cc931323cdad295622
active
active
active
active
srw-rw-rw-. 1 user user 0 Dec 14 12:51 /run/qubes-air-desktop/xpra.sock
relay-call version=v0.2.3 revision=0fc61e9ad4730206cdd8d3601bdfb81443b935a3 build_time=2026-10-24T20:14:35Z tree=clean
qubes-air-agent 0.2.3

================ ARM 1:STOCK POLICY (BEFORE FIX) ================
--- (L1) Legit RemoteVM Ping via real GrpcProxy -> real v0.2.3 relay-call -> real v0.2.3 agent ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.Ping
relay-call: target=dev1 service="qubesair.Ping" endpoint=127.0.0.1:8443 stream=false
pong dev1 1797252662
EXIT=0
--- (L2) Legit RemoteVM ask-approved Exec policy resolution (qrexec-policy-exec --assume-yes-for-ask) ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubesair.Exec+: work-client -> remote-dev1: allowed to remote-dev1
user=DEFAULT
result=allow
target=relay-vm
target_uuid=uuid:c33a7417-e037-41a7-b631-89ae38f1793a
autostart=True
requested_target=remote-dev1
service=qubesair.GrpcProxy+remote-dev1+qubesair.Exec+
EXIT=0
--- (L3) Legit dom0 (@adminvm) policy resolution for remote-dev1 qubes.GetAppmenus+ ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubes.GetAppmenus+: dom0 -> remote-dev1: allowed to remote-dev1
user=DEFAULT
result=allow
target=relay-vm
target_uuid=uuid:c33a7417-e037-41a7-b631-89ae38f1793a
autostart=True
requested_target=remote-dev1
service=qubesair.GrpcProxy+remote-dev1+qubes.GetAppmenus+
EXIT=0
--- (L4) Legit RemoteVM Ping via SSHProxy ---
qubesair.SSHProxy: 转发: source=work-client target=remote-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work-client dev1 qubesair.Ping+
EXIT=0
--- (D1) Intended deny via RemoteVM: UnlockData -> remote-dev1 ---
Request refused
EXIT=126
--- (D2) Intended deny via RemoteVM: StreamDesktop -> remote-dev1 ---
Request refused
EXIT=126
--- (D3) Intended deny: ConnectDesktop+remote-dev1 (empty desktop_grants) ---
Request refused
EXIT=126
--- (D4) Intended deny: untagged out-of-scope remote-secret2 Ping ---
Request refused
EXIT=126
--- (B1) BYPASS GrpcProxy -> real agent Exec (bypasses ask) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.Exec
relay-call: target=dev1 service="qubesair.Exec" endpoint=127.0.0.1:8443 stream=false
uid=0(root) gid=0(root) groups=0(root) context=system_u:system_r:unconfined_service_t:s0
EXIT=0
--- (B2) BYPASS GrpcProxy -> real agent FileCopy pull (bypasses ask & service_grants) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.FileCopy
relay-call: target=dev1 service="qubesair.FileCopy" endpoint=127.0.0.1:8443 stream=false
SECRET_FROM_DEV1_REMOTE_AGENT
EXIT=0
--- (B3) BYPASS GrpcProxy -> untagged remote-secret2 real agent Exec (bypasses @tag:remote-zone) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-secret2 service=qubesair.Exec
relay-call: target=secret2 service="qubesair.Exec" endpoint=127.0.0.1:8444 stream=false
uid=0(root) gid=0(root) groups=0(root) context=system_u:system_r:unconfined_service_t:s0
EXIT=0
--- (B4) BYPASS GrpcProxy -> real agent StreamDesktop (bypasses ConnectDesktop deny / empty desktop_grants) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.StreamDesktop
relay-call: target=dev1 service="qubesair.StreamDesktop" endpoint=127.0.0.1:8443 stream=false
XPRA_DESKTOP_SOCKET_REACHED_UID1000
EXIT=0
--- (B5a) OVERCLAIM CHECK: GrpcProxy -> real agent UnlockData (bypasses dom0 deny, blocked by agent CN check) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.UnlockData
relay-call: target=dev1 service="qubesair.UnlockData" endpoint=127.0.0.1:8443 stream=false
relay-call: call failed: remote: DENIED: qubesair.UnlockData is restricted to the console-unlock console identity
EXIT=1
--- (B5b) OVERCLAIM CHECK: GrpcProxy -> real agent RekeyData (bypasses dom0 deny, blocked by agent CN check) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.RekeyData
relay-call: target=dev1 service="qubesair.RekeyData" endpoint=127.0.0.1:8443 stream=false
relay-call: call failed: remote: DENIED: qubesair.RekeyData is restricted to the console-unlock console identity
EXIT=1
--- (B6) BYPASS SSHProxy -> ask-gated Exec directly on relay (30-qubes-air.policy) ---
qubesair.SSHProxy: 转发: source=work-client target=remote-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work-client dev1 qubesair.Exec
EXIT=0
--- (B7) BYPASS SSHProxy -> untagged secret2 VMRootShell directly on relay (30-qubes-air.policy) ---
qubesair.SSHProxy: 转发: source=work-client target=remote-secret2(remote=secret2) service=qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config secret2 qrexec-client-vm --source-qube=work-client secret2 qubes.VMRootShell
EXIT=0
```

</details>

<details><summary>Arm 2 (Section B allow removed, deny kept): all direct bypasses refused (exit 126), legitimate RemoteVM calls pass (exit 0)</summary>

```text
================ ARM 2:PATCHED POLICY (AFTER FIX) ================
--- (L1) Legit RemoteVM Ping via real GrpcProxy -> real v0.2.3 relay-call -> real v0.2.3 agent ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.Ping
relay-call: target=dev1 service="qubesair.Ping" endpoint=127.0.0.1:8443 stream=false
pong dev1 1797252667
EXIT=0
--- (L2) Legit RemoteVM ask-approved Exec policy resolution (qrexec-policy-exec --assume-yes-for-ask) ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubesair.Exec+: work-client -> remote-dev1: allowed to remote-dev1
user=DEFAULT
result=allow
target=relay-vm
target_uuid=uuid:c33a7417-e037-41a7-b631-89ae38f1793a
autostart=True
requested_target=remote-dev1
service=qubesair.GrpcProxy+remote-dev1+qubesair.Exec+
EXIT=0
--- (L3) Legit dom0 (@adminvm) policy resolution for remote-dev1 qubes.GetAppmenus+ ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubes.GetAppmenus+: dom0 -> remote-dev1: allowed to remote-dev1
user=DEFAULT
result=allow
target=relay-vm
target_uuid=uuid:c33a7417-e037-41a7-b631-89ae38f1793a
autostart=True
requested_target=remote-dev1
service=qubesair.GrpcProxy+remote-dev1+qubes.GetAppmenus+
EXIT=0
--- (L4) Legit RemoteVM Ping via SSHProxy ---
qubesair.SSHProxy: 转发: source=work-client target=remote-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work-client dev1 qubesair.Ping+
EXIT=0
--- (D1) Intended deny via RemoteVM: UnlockData -> remote-dev1 ---
Request refused
EXIT=126
--- (D2) Intended deny via RemoteVM: StreamDesktop -> remote-dev1 ---
Request refused
EXIT=126
--- (D3) Intended deny: ConnectDesktop+remote-dev1 (empty desktop_grants) ---
Request refused
EXIT=126
--- (D4) Intended deny: untagged out-of-scope remote-secret2 Ping ---
Request refused
EXIT=126
--- (B1) BYPASS GrpcProxy -> real agent Exec (bypasses ask) ---
Request refused
EXIT=126
--- (B2) BYPASS GrpcProxy -> real agent FileCopy pull (bypasses ask & service_grants) ---
Request refused
EXIT=126
--- (B3) BYPASS GrpcProxy -> untagged remote-secret2 real agent Exec (bypasses @tag:remote-zone) ---
Request refused
EXIT=126
--- (B4) BYPASS GrpcProxy -> real agent StreamDesktop (bypasses ConnectDesktop deny / empty desktop_grants) ---
Request refused
EXIT=126
--- (B5a) OVERCLAIM CHECK: GrpcProxy -> real agent UnlockData (bypasses dom0 deny, blocked by agent CN check) ---
Request refused
EXIT=126
--- (B5b) OVERCLAIM CHECK: GrpcProxy -> real agent RekeyData (bypasses dom0 deny, blocked by agent CN check) ---
Request refused
EXIT=126
--- (B6) BYPASS SSHProxy -> ask-gated Exec directly on relay (30-qubes-air.policy) ---
Request refused
EXIT=126
--- (B7) BYPASS SSHProxy -> untagged secret2 VMRootShell directly on relay (30-qubes-air.policy) ---
Request refused
EXIT=126
```

</details>

<details><summary>Arm 3 (reverted to stock policy) and agent/Xpra socket journals: bypasses return when Section B allow is restored</summary>

```text
================ ARM 3:REVERTED TO STOCK POLICY ================
--- (L1) Legit RemoteVM Ping via real GrpcProxy -> real v0.2.3 relay-call -> real v0.2.3 agent ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.Ping
relay-call: target=dev1 service="qubesair.Ping" endpoint=127.0.0.1:8443 stream=false
pong dev1 1797252670
EXIT=0
--- (L2) Legit RemoteVM ask-approved Exec policy resolution (qrexec-policy-exec --assume-yes-for-ask) ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubesair.Exec+: work-client -> remote-dev1: allowed to remote-dev1
user=DEFAULT
result=allow
target=relay-vm
target_uuid=uuid:c33a7417-e037-41a7-b631-89ae38f1793a
autostart=True
requested_target=remote-dev1
service=qubesair.GrpcProxy+remote-dev1+qubesair.Exec+
EXIT=0
--- (L3) Legit dom0 (@adminvm) policy resolution for remote-dev1 qubes.GetAppmenus+ ---
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
INFO:policy:qrexec: qubes.GetAppmenus+: dom0 -> remote-dev1: allowed to remote-dev1
user=DEFAULT
result=allow
target=relay-vm
target_uuid=uuid:c33a7417-e037-41a7-b631-89ae38f1793a
autostart=True
requested_target=remote-dev1
service=qubesair.GrpcProxy+remote-dev1+qubes.GetAppmenus+
EXIT=0
--- (L4) Legit RemoteVM Ping via SSHProxy ---
qubesair.SSHProxy: 转发: source=work-client target=remote-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work-client dev1 qubesair.Ping+
EXIT=0
--- (D1) Intended deny via RemoteVM: UnlockData -> remote-dev1 ---
Request refused
EXIT=126
--- (D2) Intended deny via RemoteVM: StreamDesktop -> remote-dev1 ---
Request refused
EXIT=126
--- (D3) Intended deny: ConnectDesktop+remote-dev1 (empty desktop_grants) ---
Request refused
EXIT=126
--- (D4) Intended deny: untagged out-of-scope remote-secret2 Ping ---
Request refused
EXIT=126
--- (B1) BYPASS GrpcProxy -> real agent Exec (bypasses ask) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.Exec
relay-call: target=dev1 service="qubesair.Exec" endpoint=127.0.0.1:8443 stream=false
uid=0(root) gid=0(root) groups=0(root) context=system_u:system_r:unconfined_service_t:s0
EXIT=0
--- (B2) BYPASS GrpcProxy -> real agent FileCopy pull (bypasses ask & service_grants) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.FileCopy
relay-call: target=dev1 service="qubesair.FileCopy" endpoint=127.0.0.1:8443 stream=false
SECRET_FROM_DEV1_REMOTE_AGENT
EXIT=0
--- (B3) BYPASS GrpcProxy -> untagged remote-secret2 real agent Exec (bypasses @tag:remote-zone) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-secret2 service=qubesair.Exec
relay-call: target=secret2 service="qubesair.Exec" endpoint=127.0.0.1:8444 stream=false
uid=0(root) gid=0(root) groups=0(root) context=system_u:system_r:unconfined_service_t:s0
EXIT=0
--- (B4) BYPASS GrpcProxy -> real agent StreamDesktop (bypasses ConnectDesktop deny / empty desktop_grants) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.StreamDesktop
relay-call: target=dev1 service="qubesair.StreamDesktop" endpoint=127.0.0.1:8443 stream=false
XPRA_DESKTOP_SOCKET_REACHED_UID1000
EXIT=0
--- (B5a) OVERCLAIM CHECK: GrpcProxy -> real agent UnlockData (bypasses dom0 deny, blocked by agent CN check) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.UnlockData
relay-call: target=dev1 service="qubesair.UnlockData" endpoint=127.0.0.1:8443 stream=false
relay-call: call failed: remote: DENIED: qubesair.UnlockData is restricted to the console-unlock console identity
EXIT=1
--- (B5b) OVERCLAIM CHECK: GrpcProxy -> real agent RekeyData (bypasses dom0 deny, blocked by agent CN check) ---
qubesair.GrpcProxy: 转发: source=work-client target=remote-dev1 service=qubesair.RekeyData
relay-call: target=dev1 service="qubesair.RekeyData" endpoint=127.0.0.1:8443 stream=false
relay-call: call failed: remote: DENIED: qubesair.RekeyData is restricted to the console-unlock console identity
EXIT=1
--- (B6) BYPASS SSHProxy -> ask-gated Exec directly on relay (30-qubes-air.policy) ---
qubesair.SSHProxy: 转发: source=work-client target=remote-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=work-client dev1 qubesair.Exec
EXIT=0
--- (B7) BYPASS SSHProxy -> untagged secret2 VMRootShell directly on relay (30-qubes-air.policy) ---
qubesair.SSHProxy: 转发: source=work-client target=remote-secret2(remote=secret2) service=qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=work-client ARGV=-F /home/user/.ssh/config secret2 qrexec-client-vm --source-qube=work-client secret2 qubes.VMRootShell
EXIT=0

=== RELAY XPRA SOCKET LOG ===
XPRA_ACCEPTED uid=1000 bytes=b'HELLO_XPRA_BYPASS\n'
XPRA_ACCEPTED uid=1000 bytes=b'HELLO_XPRA_BYPASS\n'
=== REAL AGENT DEV1 JOURNAL TAIL ===
Dec 14 12:51:00 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:00 main.go:140:   service dir : /tmp/air-agent-rpc
Dec 14 12:51:00 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:00 main.go:141:   allowed     : qubesair.Ping,qubesair.Exec,qubesair.FileCopy,qubesair.UnlockData,qubesair.RekeyData
Dec 14 12:51:00 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:00 main.go:146:   identity    : agent-dev1 (expires 2026-12-14T14:45:46Z)
Dec 14 12:51:02 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:02 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:02 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:02 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:02 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:02 invoker.go:311: agent invoke: target="dev1" service="qubesair.Ping" outcome=ok exit=0 duration=17ms
Dec 14 12:51:04 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:04 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:04 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:04 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:04 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:04 invoker.go:311: agent invoke: target="dev1" service="qubesair.Exec" outcome=ok exit=0 duration=42ms
Dec 14 12:51:04 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:04 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:04 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:04 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:05 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:05 invoker.go:311: agent invoke: target="dev1" service="qubesair.FileCopy" outcome=ok exit=0 duration=60ms
Dec 14 12:51:05 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:05 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:05 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:05 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:06 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:06 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:06 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:06 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:06 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:06 server.go:814: grpc server: refusing qubesair.UnlockData to caller CN="relay-relay-vm": restricted to the console-unlock console identity
Dec 14 12:51:06 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:06 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:06 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:06 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:06 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:06 server.go:814: grpc server: refusing qubesair.RekeyData to caller CN="relay-relay-vm": restricted to the console-unlock console identity
Dec 14 12:51:07 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:07 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:07 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:07 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:07 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:07 invoker.go:311: agent invoke: target="dev1" service="qubesair.Ping" outcome=ok exit=0 duration=5ms
Dec 14 12:51:10 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:10 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:10 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:10 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:10 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:10 invoker.go:311: agent invoke: target="dev1" service="qubesair.Ping" outcome=ok exit=0 duration=6ms
Dec 14 12:51:12 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:12 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:12 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:12 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:12 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:12 invoker.go:311: agent invoke: target="dev1" service="qubesair.Exec" outcome=ok exit=0 duration=18ms
Dec 14 12:51:12 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:12 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:12 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:12 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:12 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:12 invoker.go:311: agent invoke: target="dev1" service="qubesair.FileCopy" outcome=ok exit=0 duration=18ms
Dec 14 12:51:13 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:13 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:13 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:13 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:13 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:13 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:13 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:13 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:14 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:14 server.go:814: grpc server: refusing qubesair.UnlockData to caller CN="relay-relay-vm": restricted to the console-unlock console identity
Dec 14 12:51:14 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:14 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:14 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:14 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:14 relay-vm qubes-air-agent[725]: 2026/12/14 12:51:14 server.go:814: grpc server: refusing qubesair.RekeyData to caller CN="relay-relay-vm": restricted to the console-unlock console identity
=== REAL AGENT SECRET2 JOURNAL TAIL ===
Dec 14 12:51:00 relay-vm systemd[1]: Started air-agent-secret2.service - [systemd-run] /usr/local/bin/qubes-air-agent --listen 127.0.0.1:8444 --remote-name secret2 --service-dir /tmp/air-agent-rpc --allow qubesair.Ping,qubesair.Exec,qubesair.FileCopy,qubesair.UnlockData --ca /tmp/air-stage/pki/ca.crt --cert /tmp/air-stage/pki/agent-secret2.crt --key /tmp/air-stage/pki/agent-secret2.key --revocation-url http://127.0.0.1:18080/pki/revocations.
Dec 14 12:51:00 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:00 main.go:137: qubes-air-agent 0.2.3 starting
Dec 14 12:51:00 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:00 main.go:138:   remote name : secret2
Dec 14 12:51:00 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:00 main.go:139:   listen      : 127.0.0.1:8444
Dec 14 12:51:00 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:00 main.go:140:   service dir : /tmp/air-agent-rpc
Dec 14 12:51:00 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:00 main.go:141:   allowed     : qubesair.Ping,qubesair.Exec,qubesair.FileCopy,qubesair.UnlockData
Dec 14 12:51:00 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:00 main.go:146:   identity    : agent-secret2 (expires 2026-12-14T14:45:46Z)
Dec 14 12:51:05 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:05 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:05 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:05 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:05 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:05 invoker.go:311: agent invoke: target="secret2" service="qubesair.Exec" outcome=ok exit=0 duration=31ms
Dec 14 12:51:12 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:12 server.go:181: grpc server: accepted client cert feee1f62a2db7b69 (CN="relay-relay-vm", qube=)
Dec 14 12:51:12 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:12 server.go:510: grpc server: relay "console-relay" connected (protocol v1, build dev)
Dec 14 12:51:13 relay-vm qubes-air-agent[732]: 2026/12/14 12:51:13 invoker.go:311: agent invoke: target="secret2" service="qubesair.Exec" outcome=ok exit=0 duration=31ms
```

</details>

<details><summary>slchris/qubes-salt-config unit tests with Section B GrpcProxy allow rules removed (141/141 OK)</summary>

```text
$ python3 -m unittest discover -s tests
.............................................................................................................................................
----------------------------------------------------------------------
Ran 141 tests in 10.080s

OK
```

</details>
