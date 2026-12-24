# RemoteVM.relayvm accepts dom0 and rewrites allowed qrexec calls to dom0

`RemoteVM.relayvm` in `qubes-core-admin` (`qubes/vm/remotevm.py:34`) omits `vmclass=QubesVM` and inherits `VMProperty`'s default `vmclass=LocalVM`, which includes `AdminVM` (`dom0`). Neither `ext/admin.py` nor `qrexec`'s `AllowResolution.execute()` rejects `dom0` as a `relayvm`.

When an opt-in `RemoteVM` has `relayvm=dom0` and `transport_rpc=<service>`, any qrexec policy that allows a call to that `RemoteVM` rewrites the destination to `dom0` and changes the service to `<transport_rpc>+<requested_target>+<requested_service><arg>`.

## Versions tested

- OS: Qubes OS `4.3.2 (R4.3)` (fresh nested AMD-V KVM install, `KSM=0` on both host and dom0)
- `qubes-core-dom0-4.3.51-1.fc41.noarch`
- `qubes-core-qrexec-4.3.15-1.fc41.x86_64`
- `xen-hypervisor-4.19.5-2.fc41.x86_64`
- Kernel: `6.18.51-1.qubes.fc41.x86_64`

## Live output

![Live Qubes OS 4.3.2 dom0 output showing RemoteVM relayvm=dom0 rewriting AllowResolution.execute() to target=dom0](remotevm-relayvm-dom0-live-4.3.2.png)

Commands executed in dom0 (and cleaned up immediately with `qvm-remove -f test-rem`):

```text
qvm-create --class RemoteVM --label red test-rem
qvm-prefs test-rem relayvm dom0
qvm-prefs test-rem transport_rpc qubes.EchoTest
```

Observed values from `app.domains` and `AllowResolution.execute()` (`qrexec/policy/parser.py`):

```text
REAL_RELAYVM= dom0 CLASS= AdminVM TAGS= ['created-by-dom0', 'relayvm-dom0']
POLICY: qubes.Filecopy * personal test-rem allow
BEFORE execute(): target=test-rem
--- AFTER AllowResolution.execute() ---
user=DEFAULT
result=allow
target=dom0
target_uuid=uuid:00000000-0000-0000-0000-000000000000
autostart=True
requested_target=test-rem
service=qubes.EchoTest+test-rem+qubes.Filecopy+
```

## Untested scope

- Did not execute a live delegated Admin API call from a scoped GuiVM/MgmtVM or invoke a real dom0 `qrexec` service through `qrexec-daemon`.
- Did not boot-test Qubes OS `4.4` (source parity confirmed in `qubes/vm/remotevm.py:34`).
- Default Qubes OS installations do not configure `RemoteVM` qubes.

## Model record

| Step | Model |
| --- | --- |
| Finding and triage | Gemini 4 Neon |
| Live Qubes OS 4.3.2 verification | Gemini Helium (fallback turn) |
| Proof page | Gemini Helium (fallback turn) |

Written with AI assistance: Gemini 4 Neon discovered and triaged the defect, and Gemini Helium ran the live Qubes OS 4.3.2 check and wrote this proof summary; no human checked it by hand.
