A compromised qube can choose which RemoteVM its call reaches when two or more share a relay qube. The caller's choice overrode the user's selection in the dom0 `ask` prompt or the target set by `allow target=`. I showed it with the stock `ask` rule for file copies: the file landed in the RemoteVM the caller named, while dom0 logged the one the user picked. The same happened with `allow target=`, by name and by UUID. An explicit `deny` for the caller's target still blocks the call. The other system's policy still applies. RemoteVMs are opt-in and set up by hand; a default install has none.

The same bug is behind the issue: `qvm-copy <file>` with a RemoteVM picked in the prompt fails with "Request refused", because the relay is told `@default`.

`AllowResolution.execute()` now uses the resolved target's name instead of the caller's target in `TRANSPORT_RPC+<target>+<service>`. A request or policy can specify a UUID, but the relay looks up RemoteVMs by name. The relay now accepts calls that name a RemoteVM by UUID instead of refusing them.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2, and the same one-line change on 4.3.15 (`release4.3` needs its own form of the line), built as RPMs and installed in dom0, with one system on both sides. With the official packages the file landed in the RemoteVM the caller named; with the change it landed in the one picked in the prompt, and the issue's `qvm-copy` case delivers the file. Twelve other cases (calls between local qubes, to dom0, to disposables, direct and relayed RemoteVM calls, file copies) gave the same result before and after, and unit tests and lint pass on each `main` commit. Both new tests fail without the fix. I did not test a 4.4 system, two systems over a network, Debian relay qubes, or a GuiVM other than dom0. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-qrexec__263-v3/README.md

</details>

<details><summary>Decisive lines</summary>

```
$ qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt   # rvtest-drop-remote typed in the dom0 prompt
dom0 policy daemon: qubes.Filecopy+: rvtest-work -> rvtest-vault-remote: allowed to rvtest-drop-remote
official 4.3.15-1:  executed: user:QUBESRPC test.Relay+rvtest-vault-remote+qubes.Filecopy+ rvtest-work   -> file in rvtest-vault
with the change:    executed: user:QUBESRPC test.Relay+rvtest-drop-remote+qubes.Filecopy+ rvtest-work    -> file in rvtest-drop
```

</details>

Fixes QubesOS/qubes-issues#10914

Written with AI assistance: AI models found the redirect case, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.
