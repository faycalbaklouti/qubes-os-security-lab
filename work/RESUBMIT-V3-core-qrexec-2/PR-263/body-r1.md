A compromised qube can choose which RemoteVM its call reaches, when two or more RemoteVMs sit behind the same relay qube. dom0 decides the target, by the user's choice in the prompt of an `ask` rule or by `target=` of an `allow` rule, but the call reached the RemoteVM the caller named. I showed it with the stock `ask` rule for file copies: the file landed in the RemoteVM the caller named, while dom0 logged the one the user picked. The same happened with `allow target=`, by name and by UUID. An explicit `deny` for the RemoteVM the caller names still denies, and the other system's policy still applies. RemoteVMs are opt-in and set up by hand; a default install has none.

The same bug is behind the issue: `qvm-copy <file>` with a RemoteVM picked in the prompt fails with "Request refused", because the relay is told `@default`.

dom0 names the RemoteVM in the transport service it asks the relay to run, `TRANSPORT_RPC+<target>+<service>`. `AllowResolution.execute()` took `<target>` from the request. It now takes the name of the resolved target. The name rather than the resolved target as given, because a request or a policy can give it as `uuid:...` and the relay looks RemoteVMs up by name. One behaviour change beyond the issue: a call that gives a RemoteVM by UUID used to be refused by the relay and now runs.

The second commit adds two tests to `TC_40_evaluate`, one for each case.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2, and the same one-line change on 4.3.15 (`release4.3` needs its own form of the line), built as RPMs and installed in dom0, with one system playing both the calling and the remote side. With the official packages the file landed in the RemoteVM the caller named; with the change it landed in the one picked in the prompt, and the issue's `qvm-copy` case delivers the file. Twelve other cases (calls between local qubes, to dom0, to disposables, direct and relayed RemoteVM calls, file copies) gave the same result before and after, and on `main` the unit tests and lint pass on each commit, with the two new tests failing without the fix. I did not test a 4.4 system, two systems over a network, Debian relay qubes, or a GuiVM other than dom0. Full logs: PROOF_URL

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
