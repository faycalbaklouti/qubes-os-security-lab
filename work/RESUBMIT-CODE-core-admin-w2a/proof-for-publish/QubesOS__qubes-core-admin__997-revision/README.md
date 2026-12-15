# QubesOS/qubes-core-admin#997, revised commit: default deny for qubes.ConnectUDP (live test)

**Result: with the commit, a wildcard rule in a late policy file no longer lets one qube reach another qube's
UDP ports. Without it, the rule does.** The service is `qubes.ConnectUDP`, and "late" means a policy file
numbered above 90. Rules in files numbered below 90 work as before, and so does `qubes.ConnectTCP`.

I tested this on 14 Dec 2026 on a bare-metal Qubes OS 4.3.2 machine. I built the dom0 package as an RPM. The
two test qubes used a template with the guest packages of QubesOS/qubes-core-agent-linux#703, which adds the
service.

| Call from the client qube to the server qube | Signed 4.3.53 | 4.3.53 with the commit | Signed 4.3.53 again |
|---|---|---|---|
| `qvm-connect-udp 1053:server:53`, no rule besides the default policy | refused | refused | refused |
| The same call with `qubes.ConnectUDP * @anyvm @anyvm allow` in a `95-*.policy` file | **answered** | **refused** | answered |
| `qvm-connect-udp 1053::53` with the rule from the new example in a `30-*.policy` file | answered | answered | answered |
| `qvm-connect-tcp 2222:server:2222` with its own rule | works | works | works |

"Answered" means that two DNS queries sent through the forwarder came back with matching ids. "Refused" means
that the forwarder logged a refusal and the queries timed out.

## What was tested

```
commit    e3e4525e63e356080076935cefb91430841bc36e (one commit, four added lines)
tree      0a3e698ab6af4112d8b9b214e3daf44ae83248a9
base      qubes-core-admin main a9419362d5b9acfb72f855c8037f8d7323180505
package   qubes-core-dom0 4.3.53, rebuilt from tag v4.3.53 plus the same four lines
```

The policy file is the same on main, on release4.3 and at the 4.3.53 tag before the commit. So I built and
tested the 4.3.53 package, which installs on Qubes OS 4.3.2. The build used the repository's own spec in a
Fedora 41 container. Against the signed package, the rebuilt one differs in the policy file, in one regenerated
man page and in the compiled Python files. Both packages have the same 625 paths.

The three arms ran in one session of three minutes on one boot: the signed package, the rebuilt one, the signed
one again.

The client and the server qube have no net qube. Their template is a clone of the Fedora 44 template with the
#703 packages. The server runs a small DNS responder on its loopback address and a TCP listener.

## Results in detail

| Step | Signed 4.3.53 | With the commit | Signed again |
|---|---|---|---|
| 1. No rule for the service | refused | refused | refused |
| 2. Late wildcard `allow` in a `95-*.policy` file | answered | refused | answered |
| 3. The example's rule for port 53 in a `30-*.policy` file, then `qvm-connect-udp 1053::53` | answered | answered | answered |
| 3b. The same rule, 200 queries in a row | 200 of 200 | 200 of 200 | 200 of 200 |
| 4. Port 5353, which that rule does not name | refused | refused | refused |
| 4b. Port 5353 with the late wildcard as well | forwarded | refused | forwarded |
| 5. `qvm-connect-tcp` with a rule for port 2222 | `tcp-ok` | `tcp-ok` | `tcp-ok` |
| 5b. `qubes.ConnectTCP` for port 2223, which has no rule | refused | refused | refused |

In step 4b nothing listens on port 5353, so no answer comes back in any arm. The forwarder's log tells the
cases apart: it has a refusal line only with the commit.

## What must keep working

- An administrator's own rule for the service in a file numbered below 90: steps 3 and 3b.
- A port outside such a rule stays closed: step 4.
- TCP forwarding and its policy: steps 5 and 5b.
- The rest of the default policy. The commit only adds lines, and the installed file's digest after the last
  swap is the one from before the first.

## Policy parser run

I also evaluated the same calls with the policy parser of qubes-core-qrexec, for the file on main, with the
commit, and after a `git revert` of the commit. That run adds three cases to the live run:

- I installed the file's own example line as it stands. It resolves to `myudp-server`.
- A late allow rule for every service acts like the one for this service. On main the call reaches that rule,
  and with the commit qrexec refuses the call.
- A late rule that names dom0 as the target still reaches dom0 in all three arms. The commit adds no rule for
  dom0, as the file has none for `qubes.ConnectTCP`.

## Environment

```
Qubes OS 4.3.2 on bare metal, Xen 4.19.6, dom0 kernel 6.18.66-2
qubes-core-dom0 4.3.53-1 (signed) before and after the test
qubes-core-qrexec-dom0 4.3.15-1, qubes-core-admin-client 4.3.36-1
guest packages: qubes-core-agent 4.3.48-1.l4pr703 in a clone of fedora-44-xfce
```

Before the first swap and after the last, the package verification printed the same single line: a mode
difference on a runtime directory. I removed the test qubes afterwards.

## Not covered

- A build of main itself. The package is the 4.3.53 backport, because the policy file is identical there.
- Calls to dom0 in the live run. Only the parser run covers them.
- Rules with the `ask` action.

## Names in these copies

The test ran on a machine shared with other tests, so its qubes, policy files and package had unique names. The
logs and scripts here use these names instead. I changed nothing else.

| In these copies | What it is |
|---|---|
| `client`, `server` | the two test qubes |
| `test-template` | their template, the clone with the #703 packages |
| `30-test-udp.policy`, `95-test-wildcard.policy` | the two policy files of the test |
| release tag `pr997` | the rebuilt dom0 package |
| `dom0` | the host name |
| `/root/test` | the directory of the scripts on the host |
| `/root/shared` | the directory of the host's lock file and swap log |

The guest packages keep their release tag `l4pr703` from the test of #703.

## Files

- `0001-Deny-qubes.ConnectUDP-by-default-like-qubes.ConnectT.patch`: the commit.
- `logs/run-stock.log`, `logs/run-patched.log`, `logs/run-reverted.log`: one log per arm.
- `logs/session.txt`, `logs/swaps.log`, `logs/rpmV.before`, `logs/rpmV.after`: the session, the two package
  swaps and the package verification.
- `logs/setup.log`, `logs/guest-packages.txt`: the template and the two qubes.
- `logs/backport-equivalence.txt`, `logs/package-compare.txt`, `logs/package-sha256.txt`: the package against
  the commit and against the signed package.
- `logs/policy-eval-three-arms.txt`: the parser run.
- `scripts/`: the scripts that produced the logs.
- `traces.md`: the three arms and the parser run as folds for the PR description.

Models used: verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
