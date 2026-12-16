# Facts for QubesOS/qubes-core-qrexec#263

Title (unchanged): `policy: pass the resolved target to the RemoteVM transport [sec:mid]`
Kind: `sec:mid` (set on 14 Dec with the four grounds below; `mid` matches the `P: default` marmarek gave the issue).
Proof link: PROOF_URL (the page for this revision; it copies the decisive results of the 14 December live record and links it).

## Security grounds (first, before any code name)

- Attacker: a compromised qube. It controls its own qrexec calls, including the target it names.
- Boundary: dom0 decides which RemoteVM a call reaches, by the user's choice in the dom0 prompt of an `ask` rule or by `target=` of an `allow` rule. The call reached the RemoteVM the caller named instead, when both are behind the same relay qube.
- Precondition: RemoteVMs exist (opt-in, set up by hand; a default install has none); one relay qube serves two or more of them; the other system's policy accepts the call for the qube the caller named. On the calling system the stock `ask` rule for file copies is enough.
- What was shown (effect, one clause): the file reached the RemoteVM the caller named, while dom0 logged the one the user picked. The same happened with `allow target=`, by name and by UUID.
- Not affected: an explicit `deny` for the RemoteVM the caller names still denies; the other system's policy still applies.

## Symptom (the issue, QubesOS/qubes-issues#10914, filed by marmarek)

- A file copy with no target named (`qvm-copy <file>`) fails with "Request refused" when the user picks a RemoteVM in the dom0 prompt: the relay is told `@default`.

## Cause

- dom0 tells the relay which RemoteVM to reach in the transport service, `TRANSPORT_RPC+<target>+<service>`. `AllowResolution.execute()` takes `<target>` from the request (what the caller asked for), not from the target the policy resolved.

## The change

- The relay gets the name of the resolved target. One line in the RemoteVM branch of `AllowResolution.execute()`.
- Why the name and not the resolved target as it is (only if asked): a request or a policy can give the target as `uuid:...`, and the relay looks RemoteVMs up by name.
- Behaviour change beyond the issue (one clause): a call that gives a RemoteVM by its UUID used to hand `uuid:...` to the relay and was refused; now the relay gets the name and the call runs.

## Commits

- `policy: pass the resolved target to the RemoteVM transport` (the fix, with `Fixes QubesOS/qubes-issues#10914`).
- `tests: cover RemoteVM prompt selection and UUID redirects` (two tests in `TC_40_evaluate`).
- Final tree `ce404c67`, the same as the tree pushed on 15 Dec; only the commits are split.

## Testing and verification (fold, three to five plain sentences)

- Where: bare-metal Qubes OS 4.3.2 on 14 Dec, with the same one-line change on 4.3.15 (`release4.3` needs its own form of the line), built as RPMs and installed in dom0. One system played both the calling and the remote side.
- Before and after: official packages, the file landed in the RemoteVM the caller named; with the change, in the one picked in the prompt; official packages again, the old result came back. The issue's case (`qvm-copy`, RemoteVM picked in the prompt) delivers the file with the change.
- Normal use: twelve other cases gave the same result before and after (calls between local qubes, to dom0, to disposables, direct and relayed RemoteVM calls, file copies).
- `main` (4.4) has unit tests and lint only: the suite passes on each commit (404 with the fix only, 406 with the tests), and the two new tests fail without the fix.
- Not tested: a 4.4 system, two systems over a network for this revision, Debian relay qubes, a GuiVM other than dom0.

## Decisive lines (one plain fold below the testing fold)

```
$ qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt   # rvtest-drop-remote typed in the dom0 prompt
dom0 policy daemon: qubes.Filecopy+: rvtest-work -> rvtest-vault-remote: allowed to rvtest-drop-remote
official 4.3.15-1:  executed: user:QUBESRPC test.Relay+rvtest-vault-remote+qubes.Filecopy+ rvtest-work   -> file in rvtest-vault
with the change:    executed: user:QUBESRPC test.Relay+rvtest-drop-remote+qubes.Filecopy+ rvtest-work    -> file in rvtest-drop
```

## Last lines

- `Fixes QubesOS/qubes-issues#10914`
- The disclosure sentence is added by the lane after the text is written.

## Leave out

- How the bug was found, the earlier revisions of this PR, the CI container details, the Fedora 45 GTK test failures (environment, same on `main`), internal names.
