For a RemoteVM target, the relay qube is told to reach the qube the caller asked for, not the one the policy resolved. After an `ask` prompt or an `allow target=` redirect the two differ, so the call fails (QubesOS/qubes-issues#10914) or lands in another RemoteVM behind the same relay.

`AllowResolution.execute()` builds the transport service as `TRANSPORT_RPC+<target>+<service>` and takes `<target>` from `request.target`. This change uses the resolved target instead, by name, because the relay looks it up by name in QubesDB. `requested_target=` is unchanged.

The second case has a security side. A qube that may reach a RemoteVM only through the prompt or a redirect can name another one and get it. The other system's policy still applies, so it must accept the caller for that qube too. Only systems with RemoteVMs are affected.

Tested on Qubes OS 4.3.2 with this change applied to 4.3.15 and installed as RPMs in dom0. `main` is 4.4 and no 4.4 system was available, so on `main` only the unit tests ran. The layout is the one from `TC_10_RemoteVM` in qubes-core-admin: `a20-work` is the caller, `a20-relay` runs that test's `test.Relay`, and `a20-vault-remote` and `a20-drop-remote` are RemoteVMs for the local qubes `a20-vault` and `a20-drop`.

`a20-work` runs `qvm-copy-to-vm a20-vault-remote <file>`, and `a20-drop-remote` is entered in the dom0 prompt (real key presses, sent by a script):

| dom0 packages | relay qube is called with | file lands in |
|---|---|---|
| official 4.3.15-1.fc41 | `test.Relay+a20-vault-remote+qubes.Filecopy+` | `a20-vault` |
| 4.3.15 with this change | `test.Relay+a20-drop-remote+qubes.Filecopy+` | `a20-drop` |
| official packages again | `test.Relay+a20-vault-remote+qubes.Filecopy+` | `a20-vault` |

The policy daemon logged `allowed to a20-drop-remote` in all three runs.

![dom0 prompt with a20-drop-remote entered as the target](@SCREENSHOT_URL@)

`qvm-copy <file>` with `a20-drop-remote` picked in the prompt, the case in #10914, is refused before and works after. The same file copy between two Qubes OS 4.3.2 systems, with the `qubesair.SSHProxy` script from `doc/qrexec-remotevm.rst`, gives the same before and after.

Unchanged before and after: calls between local qubes (allow, deny, redirect, prompt), calls to dom0, `@dispvm`, `@dispvm:<name>` and direct RemoteVM calls. `./run-tests` passes in a Fedora 41 container, 404 tests on `main` and 407 with this change. The three new tests fail without the parser change.

Not tested: Debian-based relay qubes, and a GuiVM other than dom0. On `release4.3` the changed line is wrapped differently, so the commit needs a small fixup there; the 4.3 version is in the proof folder.

All logs, the scripts and a small reproducer (three scripts): @PROOF_URL@
