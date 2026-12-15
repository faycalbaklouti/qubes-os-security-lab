Title: policy: qubes.GetDate acts as a silent zero-dialog existence oracle across AI roles and hidden qubes [sec:low]

`CLAUDE.md` notes that a lead or worker can probe guessed qube names (another project's `ai-<label>-lead`, guarded qubes, hidden project qubes, blocked/held qubes, or the hub name) only at the cost of a blocking operator dialog (`Filecopy`, `OpenURL`, `OpenInVM`) on misses. Because `policy/30-mcp-control.policy` lets `qubes.GetDate` from `@tag:ai-managed` fall through past the target denies in A0, A3, A4, A7, and F to Qubes' `90-default.policy` (`qubes.GetDate * @anyvm @anyvm allow target=dom0`), any non-Whonix AI qube can probe names silently with zero dialogs on every miss.

Security grounds: the attacker is a compromised project lead or worker in AI space (or the hub via a managed worker) on a default `qubes-mcp` 1.2.0 install with non-Whonix AI qubes. The boundary crossed is cross-project and hidden-project name confidentiality: calling `qrexec-client-vm <guess> qubes.GetDate` returns `rc=0` with zero dialogs, zero desktop notifications, and zero qmcp audit log entries for every missing name, while returning `rc=126` for the hub (including custom `--hub` names), another project's lead (`ai-<label>-lead`, short 1–8 char labels), guarded templates/gateways/model qubes, hidden qubes, and blocked/held qubes. (Each *hit* still raises Qubes' standard "Denied: qubes.GetDate" popup, and hidden anonymous projects use 8-char random labels so they are not dictionary-guessable, though any leaked name is confirmable with no dialog.)

Reproduced live on Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15-1`, Xen 4.19.6, KSM off) from running `ai-alpha-lead` against `qubes-mcp` 1.2.0 (`9bf3b7d`):

```
# Before (9bf3b7d):
qrexec-client-vm no-such-qube   qubes.GetDate  # rc=0   (silent, no dialog)
qrexec-client-vm mcp-control    qubes.GetDate  # rc=126 (denied by A3)
qrexec-client-vm ai-tpl-guarded qubes.GetDate  # rc=126 (denied by A7)
qrexec-client-vm ai-<hid>-lead  qubes.GetDate  # rc=126 (denied by F)
```

Fix direction: because `qubes.GetDate` with `target=dom0` always runs in `dom0` and never wakes or touches the named target VM, place:

```
qubes.GetDate              *  @tag:anon-vm     @anyvm                   deny
qubes.GetDate              *  @tag:ai-managed  @anyvm                   allow  target=dom0
```

below A0's source denies (so stopped/held qubes stay denied `notify=no`) and below A1 (so `@dispvm` stays denied), and above the target-side denies (A0 target denies, A3, A4, A7, F). Every named target then answers `allow target=dom0` identically without touching any VM, while Whonix qubes keep their deny.

Tested live across all three arms on Qubes OS 4.3.2 (KSM off): before (`9bf3b7d`) missing returns `rc=0` while hub/guarded/hidden return `rc=126`; after the patch all four return `rc=0`, Whonix `GetDate` stays `rc=126`, `qmcp check` is GREEN (all 62 precedence claims pass), and `tests/test_policy.py` passes; reverted (`9bf3b7d`) the oracle returns. I have the patch ready if you'd like a PR.

Written with AI assistance.
