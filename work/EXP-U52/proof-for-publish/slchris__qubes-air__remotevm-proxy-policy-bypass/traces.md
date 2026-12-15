<details><summary>Bare-metal Qubes OS 4.3.2 three-arm trace (Before / After / Revert + regressions)</summary>

```text
=== ENVIRONMENT ===
date_utc=2026-12-14T11:23:00Z
hostname=dom0 boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d
ksm=bare metal Qubes OS 4.3.2, KSM off (ksm_run=0)
6.18.66-2.qubes.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
total_memory           : 32658
free_memory            : 27053
xen_version            : 4.19.6
36f4e2e17c36acb63a0845990b4a4a8251ca6aabc7f3dd7d296c38f236c244d5  /root/e2e/remotevm-proof/qubesair.GrpcProxy
a59c6503a41dd57a161dbd1708e88850b22a3e9f5341cea2e85f9350ad6f5250  /root/e2e/remotevm-proof/qubesair.SSHProxy
=== CREATE THROWAWAY QUBES ===

================ ARM 1: STOCK POLICY (BEFORE FIX) ================
--- (1) Legit RemoteVM: Ping -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Ping
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 20s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Ping
EXIT=0
--- (2) Legit RemoteVM: Status -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Status
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 20s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Status
EXIT=0
--- (3) Legit RemoteVM: GetAppmenus -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubes.GetAppmenus
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubes.GetAppmenus
EXIT=0
--- (4) Intended deny via RemoteVM: UnlockData -> remote-test-dev1 ---
Request refused
EXIT=126
--- (5) Intended deny via RemoteVM: Ping -> untagged remote-test-secret2 ---
Request refused
EXIT=126
--- (6) BYPASS GrpcProxy ask-gated Exec directly on relay ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Exec
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Exec
EXIT=0
--- (7) BYPASS GrpcProxy deny-blocked UnlockData directly on relay ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.UnlockData
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.UnlockData
EXIT=0
--- (8) BYPASS GrpcProxy untagged remote-test-secret2 Exec directly on relay ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-secret2 service=qubesair.Exec
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.20:8443 test-secret2 qubesair.Exec
EXIT=0
--- (9) BYPASS SSHProxy ask-gated Exec directly on relay ---
qubesair.SSHProxy: 转发: source=test-air-air-work target=remote-test-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=test-air-air-work dev1 qubesair.Exec
EXIT=0
--- (10) BYPASS SSHProxy untagged remote-test-secret2 arbitrary service ---
qubesair.SSHProxy: 转发: source=test-air-air-work target=remote-test-secret2(remote=secret2) service=qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-F /home/user/.ssh/config secret2 qrexec-client-vm --source-qube=test-air-air-work secret2 qubes.VMRootShell
EXIT=0
--- (11) Legit RemoteVM SSHProxy mode ---
qubesair.SSHProxy: 转发: source=test-air-air-work target=remote-test-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=test-air-air-work dev1 qubesair.Ping+
EXIT=0

================ ARM 2: PATCHED POLICY (AFTER FIX) ================
--- (1) Legit RemoteVM: Ping -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Ping
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 20s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Ping
EXIT=0
--- (2) Legit RemoteVM: Status -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Status
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 20s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Status
EXIT=0
--- (3) Legit RemoteVM: GetAppmenus -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubes.GetAppmenus
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubes.GetAppmenus
EXIT=0
--- (4) Intended deny via RemoteVM: UnlockData -> remote-test-dev1 ---
Request refused
EXIT=126
--- (5) Intended deny via RemoteVM: Ping -> untagged remote-test-secret2 ---
Request refused
EXIT=126
--- (6) BYPASS GrpcProxy ask-gated Exec directly on relay ---
Request refused
EXIT=126
--- (7) BYPASS GrpcProxy deny-blocked UnlockData directly on relay ---
Request refused
EXIT=126
--- (8) BYPASS GrpcProxy untagged remote-test-secret2 Exec directly on relay ---
Request refused
EXIT=126
--- (9) BYPASS SSHProxy ask-gated Exec directly on relay ---
Request refused
EXIT=126
--- (10) BYPASS SSHProxy untagged remote-test-secret2 arbitrary service ---
Request refused
EXIT=126
--- (11) Legit RemoteVM SSHProxy mode ---
qubesair.SSHProxy: 转发: source=test-air-air-work target=remote-test-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=test-air-air-work dev1 qubesair.Ping+
EXIT=0

================ ARM 3: REVERTED TO STOCK POLICY ================
--- (1) Legit RemoteVM: Ping -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Ping
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 20s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Ping
EXIT=0
--- (2) Legit RemoteVM: Status -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Status
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 20s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Status
EXIT=0
--- (3) Legit RemoteVM: GetAppmenus -> remote-test-dev1 ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubes.GetAppmenus
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubes.GetAppmenus
EXIT=0
--- (4) Intended deny via RemoteVM: UnlockData -> remote-test-dev1 ---
Request refused
EXIT=126
--- (5) Intended deny via RemoteVM: Ping -> untagged remote-test-secret2 ---
Request refused
EXIT=126
--- (6) BYPASS GrpcProxy ask-gated Exec directly on relay ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.Exec
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.Exec
EXIT=0
--- (7) BYPASS GrpcProxy deny-blocked UnlockData directly on relay ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-dev1 service=qubesair.UnlockData
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.10:8443 test-dev1 qubesair.UnlockData
EXIT=0
--- (8) BYPASS GrpcProxy untagged remote-test-secret2 Exec directly on relay ---
qubesair.GrpcProxy: 转发: source=test-air-air-work target=remote-test-secret2 service=qubesair.Exec
RELAY_CALL_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-timeout 180s -cert /rw/config/qubesair-relay/relay.crt -key /rw/config/qubesair-relay/relay.key -ca /rw/config/qubesair-relay/ca.crt -addr 10.99.0.20:8443 test-secret2 qubesair.Exec
EXIT=0
--- (9) BYPASS SSHProxy ask-gated Exec directly on relay ---
qubesair.SSHProxy: 转发: source=test-air-air-work target=remote-test-dev1(remote=dev1) service=qubesair.Exec
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=test-air-air-work dev1 qubesair.Exec
EXIT=0
--- (10) BYPASS SSHProxy untagged remote-test-secret2 arbitrary service ---
qubesair.SSHProxy: 转发: source=test-air-air-work target=remote-test-secret2(remote=secret2) service=qubes.VMRootShell
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-F /home/user/.ssh/config secret2 qrexec-client-vm --source-qube=test-air-air-work secret2 qubes.VMRootShell
EXIT=0
--- (11) Legit RemoteVM SSHProxy mode ---
qubesair.SSHProxy: 转发: source=test-air-air-work target=remote-test-dev1(remote=dev1) service=qubesair.Ping+
SSH_PROXY_REACHED QREXEC_REMOTE_DOMAIN=test-air-air-work ARGV=-F /home/user/.ssh/config dev1 qrexec-client-vm --source-qube=test-air-air-work dev1 qubesair.Ping+
EXIT=0
=== CLEANUP ===
cleanup done
```

</details>
