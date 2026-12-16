# QubesOS/qubes-core-admin#1011, revised commit: refuse to start a qube with an IP address in use (live test)

**Result: with the commit, qubesd refuses to start a qube while a running qube on the same net qube has its IP
address, and the running qube keeps its firewall rules. Without it, the second qube starts and its rules replace
those of the running qube.**

I tested this on 15 Dec 2026 on a bare-metal Qubes OS 4.3.2 machine. I built `qubes-core-dom0` 4.3.53 with the
commit as an RPM and installed it between two runs with the signed package.

| Step | Signed 4.3.53 | 4.3.53 with the commit | Signed 4.3.53 again |
|---|---|---|---|
| `qvm-start` of a clone while the original runs | starts | **refused** | starts |
| Rule for the shared address in the firewall qube afterwards | **the clone's `accept`** | the original's `drop` | the clone's `accept` |
| Ping from the clone through the firewall qube | reply | the clone is halted | reply |

The original qube, `work`, has the manually set IP 10.137.77.33 and one firewall rule, `drop`. Its clone keeps
the IP and gets one rule, `accept`. The refusal reads:

```
$ qvm-start work-clone
Error: IP address already in use on test-fw
qvm-start exit code: 1
```

## What was tested

```
commit    1f6843f5458b47e92507bd8658e406ee0364c9f3 (one commit: 22 lines in qubes/vm/mix/net.py, 23 in its test file)
tree      1639582a813d90a49a97c4634d232844aa784698
base      qubes-core-admin main a9419362d5b9acfb72f855c8037f8d7323180505
package   qubes-core-dom0 4.3.53, rebuilt from tag v4.3.53 plus the change as of commit e5169248
```

The package ran with the change as it was in commit e5169248. The final commit differs from it in two places: it
drops a two-line comment from the new handler, and its unit test uses a qube of the test fixture instead of
creating one. Python's ast module, which ignores comments, gives the same result for the changed source file in
both commits and in their two backports (`logs/ast-equivalence.txt`). So the code that ran is the code of the
final commit.

The change applies to v4.3.53 without conflict, and the added lines are the same
(`logs/backport-equivalence.txt`). That file names the commit ac9afc58, which has the same tree as e5169248 and
differs from it only in its message. The build used the repository's own spec in a Fedora 41 container. Against the
signed package, the rebuilt one differs in the two changed files, in one regenerated man page and in the compiled
Python files. Both packages have the same 625 paths (`logs/package-compare.txt`).

I did not run a build of main. qubesd from main uses a libvirt constant that the libvirt of Qubes OS 4.3.2
doesn't have, and it did not keep running there when I tried. On main the change is covered by its unit test and
by CI's test and lint commands.

The three arms ran in one session of 13 minutes on one boot.

## Results in detail

`test-fw` is the firewall qube of `work`, and `test-net` is the net qube behind it. "Rule" is what `test-fw`
holds for 10.137.77.33: the QubesDB entry `/qubes-firewall/10.137.77.33/0000` and the nftables chain.

| Step | Signed 4.3.53 | With the commit | Signed again |
|---|---|---|---|
| 1. `work` runs behind `test-fw` | rule `drop`, no ping reply | the same | the same |
| 2. Clone `work`, give the clone `accept`, start it | starts; rule `accept`; the clone's ping gets a reply | refused; rule `drop`; the clone stays halted | as in the first arm |
| R1. Start the clone once `work` is halted | starts | starts | not run |
| R2. Reset the clone's IP to the automatic one and start it beside `work` | starts; rule for `work` stays `drop` | the same | not run |
| R3. Move the clone, with the same IP, behind `test-net` and start it | starts; rule for `work` stays `drop` | the same | not run |
| R5. Two more disposables of a disposable template with a manually set IP, while one runs | both run | both refused | not run |
| R5b. Two preloaded disposables of that template | both paused, same IP | both paused, same IP | not run |
| R5c. One preloaded disposable of that template, taken into use | the refill starts beside it | the refill is refused while the used one runs | not run |
| R6a. Two halted qubes with one manually set IP, started at the same moment | both run | both run | not run |
| R6b. The same with two qubes that were never started | both run | both run | not run |
| R7. Start a qube beside a running qube with its IP, then look at its volume revisions | it starts; the revisions rotate | refused; the revisions are unchanged | not run |

## What must keep working

- Halted qubes may share an address, and `qvm-clone` still copies a manually set IP: step 2 and R1.
- A clone runs beside its original once its address differs: R2.
- The same address behind another net qube: R3.
- A refused start changes nothing: the clone stays halted in step 2, and the volume revisions stay in R7.

## Limits seen in the run

- Starts at the same moment are not caught on 4.3: in R5b, R6a and R6b both qubes start, with and without the
  commit. On 4.3 qubesd takes a qube's state from libvirt, and neither qube runs yet when the other is checked.
- On 4.3.53 a refused disposable stays behind as a halted qube. In R5 the test removed them. In R5c the refused
  refill stayed halted and in the preload list until the test removed it. This is how 4.3.53 treats any
  disposable whose start fails.
- For a refused disposable, `qvm-run` prints the reason and then a traceback from its own cleanup, which ends in
  `Domain is powered off`.
- The commit checks a start. It does not check a change of `netvm` or `ip` on a qube that already runs, and I
  did not test one.

## Environment

```
Qubes OS 4.3.2 on bare metal, Xen 4.19.6, dom0 kernel 6.18.66-2
qubes-core-dom0 4.3.53-1 (signed) before and after the test
qubes-core-qrexec-dom0 4.3.15-1, qubes-core-admin-client 4.3.36-1, libvirt-daemon-driver-libxl 10.5.0-3
test qubes: app qubes on fedora-44-xfce with 400 MiB each, created with the signed package
```

Before the first swap and after the last, the package verification printed the same single line: a mode
difference on a runtime directory. I removed the test qubes afterwards.

## Names in these copies

The test ran on a machine shared with other tests, so its qubes and its package had unique names. The logs and
scripts here use these names instead. I changed nothing else.

| In these copies | What it is |
|---|---|
| `work`, `work-clone` | the qube with the manually set IP and its clone |
| `test-fw`, `test-net` | the firewall qube and the net qube behind it |
| `test-dvm` | the disposable template with a manually set IP |
| `pair-a`, `pair-b`, `pair-a2`, `pair-a3` | qubes that share one manually set IP |
| release tag `pr1011` | the rebuilt dom0 package |
| `dom0` | the host name |
| `/root/test`, `/root/shared`, `/work` | the directories of the scripts, of the host's lock file and of the build |

## Files

- `0001-Refuse-to-start-a-qube-with-an-IP-in-use-on-its-netv.patch`: the commit.
- `logs/run-stock.log`, `logs/run-patched.log`, `logs/run-reverted.log`: one log per arm.
- `logs/session.txt`, `logs/swaps.log`, `logs/rpmV.before`, `logs/rpmV.after`: the session, the two package
  swaps and the package verification.
- `logs/setup.log`: how the test qubes were created.
- `logs/backport-equivalence.txt`, `logs/package-compare.txt`: the package against the commit and against the
  signed package.
- `logs/ast-equivalence.txt`: the final commit against the commit the package was built from.
- `logs/unit-arms-and-mutations.txt`: the unit test on main, with the commit, with the commit reverted, and with
  single conditions of the check removed.
- `logs/ci-commands.txt`: CI's test and lint commands on main and on the branch.
- `scripts/`: the scripts that produced the logs.
- `traces.md`: the three arms, the unit test and CI's commands as folds for the PR description.

Models used: verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-core-admin#1011 -->
## Models used for each step of QubesOS/qubes-core-admin#1011

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes, no record names the session) |
| code | Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin-w2a, 14 Dec: design, handler, first test) and Claude Opus 5.5 (lane w2a, 15 Dec: test, error message, commit message, shape-round removals); Claude Opus 5.5 (this lane: the fix/tests split and the tests commit message). The PR head's patch by Gemini 4 Carbon doesn't survive |
| verification | Claude Fable 5.2 and Claude Opus 5.5 (lane w2a: unit arms and mutations, CI commands, bare-metal live run); Claude Opus 5.5 (this lane: CI lint and unit modules on each commit) |
| review | 14-15 Dec council (lane w2a): GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (rounds 1-7, shape rounds 6-7), 16 Dec council (this lane): GPT 6.3 Astra (plan round 1, shape round 2; cut-only body rounds 1, 2 and 3, each with a reader) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, model claude-opus-5-5); cut-only body rounds 1, 2 and 3 by GPT 6.3 Astra; final body = round 3's cut text byte for byte; trailer and disclosure by Claude Opus 5.5 (this lane); title = body round 1's cut title |
| kind judgement | Claude Opus 5.5 (this lane): bug:low kept (an administrator's own configuration, no attacker), as in lane w2a |
| decision facts item | Claude Opus 5.5 (this lane, 16 Dec) |
| hold answer | Claude Opus 5.5 (this lane, 16 Dec: ran body round 3, took its cut text, RESPONSES.md) |
<!-- /models: QubesOS/qubes-core-admin#1011 -->
