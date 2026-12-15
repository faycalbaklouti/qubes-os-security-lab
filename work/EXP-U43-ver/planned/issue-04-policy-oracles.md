Title: policy: GetDate and Notifications leak VM names with no dialog [sec:low]

A compromised hub, project lead, or worker can check whether guessed qube names exist on the host with zero confirmation dialogs, zero desktop notifications on misses, and zero audit log entries. This breaks the documented assumption that probing names outside AI space or across projects costs an operator dialog on every miss.

Security grounds: a compromised hub (`mcp-control`), project lead, or AI worker (including Whonix qubes) calling `qrexec-client-vm` can enumerate existing qube names across `qubes-mcp`'s outside-AI invisibility and cross-project confidentiality boundaries on any default `qubes-mcp` 1.2.0 install on Qubes OS 4.3.2. Shown: on Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1`, `qubes-notification-daemon-1.1.2-1`), lead `qubes.GetDate` distinguishes hub, guarded, and hidden names (`rc=126` vs `rc=0`), hub `qubes.GetDate` distinguishes every existing qube on the host including outside-AI qubes, and `qubes.Notifications` (4-byte version handshake then EOF, zero desktop popups) distinguishes every existing qube from the hub, leads, and Whonix workers. Hits still show Qubes' "Denied" notification, and hidden projects use 8-character random labels.

In `policy/30-mcp-control.policy`, `qrexec` rewrites missing targets to `@default` while keeping existing names literal. Allowing `qubes.GetDate` (hub, section G) and `qubes.Notifications` (D2 and G) only for `@default` while denying `@anyvm`, and letting AI-space `qubes.GetDate` fall through past the A0/A3/A4/A7/F target denies, turns both services into existence oracles.

| Probe | Missing name | Outside-AI qube | Hub / guarded / hidden |
|---|---|---|---|
| Lead -> `qubes.GetDate` | `rc=0` | `rc=0` | `rc=126` |
| Hub -> `qubes.GetDate` | `rc=0` | `rc=126` | `rc=126` |
| Hub / lead / Whonix -> `qubes.Notifications` | `rc=0` (`00000100`) | `rc=126` | `rc=126` |

Both services run in `dom0` via `target=dom0` and never touch the named target. Placing these five lines below A0's source denies and A1 and above the target denies closes all three oracles:

```
qubes.GetDate        *  @tag:anon-vm     @anyvm  deny
qubes.GetDate        *  @tag:ai-managed  @anyvm  allow  target=dom0
qubes.GetDate        *  mcp-control      @anyvm  allow  target=dom0
qubes.Notifications  *  @tag:ai-managed  @anyvm  allow  target=dom0
qubes.Notifications  *  mcp-control      @anyvm  allow  target=dom0
```

Verified live on Qubes OS 4.3.2 before, with those five lines (all targets return `rc=0` uniformly, Whonix `GetDate` stays `rc=126`, `qmcp check: GREEN`), and after reverting ([full proof](PROOF_URL)). Four existing `tests/test_policy.py` cases assert `deny` for `qubes.Notifications` to a named qube and need updating alongside the policy.

<details>
<summary>Observed trace on unmodified qubes-mcp 1.2.0 (Qubes OS 4.3.2)</summary>

```text
--- F4a: qubes.GetDate from ai-alpha-lead ---
  lead GetDate -> missing      (no-such-qube): rc=0 out=''
  lead GetDate -> outside      (vault-test): rc=0 out=''
  lead GetDate -> hub          (mcp-hub): rc=126 out=''
  lead GetDate -> guarded-tpl  (tpl-ai): rc=126 out=''
  lead GetDate -> hidden-lead  (ai-anonhid-lead): rc=126 out=''
  CONTROL whonix GetDate -> @default: rc=126 out=''

--- F4b: qubes.GetDate from hub (mcp-control) ---
  hub  GetDate -> missing      (no-such-qube): rc=0 out=''
  hub  GetDate -> outside      (vault-test): rc=126 out=''
  hub  GetDate -> fedora-tpl   (fedora-44-xfce): rc=126 out=''
  hub  GetDate -> guarded-tpl  (tpl-ai): rc=126 out=''
  hub  GetDate -> hidden-lead  (ai-anonhid-lead): rc=126 out=''

--- F4c: qubes.Notifications (version handshake + EOF, 0 desktop notifications) ---
  hub    Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  hub    Notif -> outside      (vault-test): rc=126 ver_hex= ver_len=0
  hub    Notif -> hub          (mcp-hub): rc=126 ver_hex= ver_len=0
  hub    Notif -> guarded-tpl  (tpl-ai): rc=126 ver_hex= ver_len=0
  hub    Notif -> hidden-lead  (ai-anonhid-lead): rc=126 ver_hex= ver_len=0
  lead   Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  lead   Notif -> outside      (vault-test): rc=126 ver_hex= ver_len=0
  whonix Notif -> missing      (no-such-qube): rc=0 ver_hex=00000100 ver_len=4
  whonix Notif -> outside      (vault-test): rc=126 ver_hex= ver_len=0
```

</details>

Written with AI assistance.
