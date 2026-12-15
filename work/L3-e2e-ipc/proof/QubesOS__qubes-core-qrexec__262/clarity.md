# QubesOS/qubes-core-qrexec#262 (head b63afa9a)

Verdict: needs changes

The Tested paragraph is the best text in this body, and it matches the proof README. Problems:
1. The opener names the mechanism ("PolicySyntaxError injection") but not the effect. One bad registration stops qrexec-policy-daemon from loading any policy, so every qrexec call is denied. That should lead.
2. The decisive lines are only in folds: the stock `test.L3Reg+X` rule with its `PolicySyntaxError`, the PR refusals in policy-register.log, and the file modes.
3. The README's untested scope is missing from the body: the 4.3 build has only the script, because the PR's test-file change doesn't apply to 4.3 and the tests run in CI only. Setups where dom0 services run as another account were not tried.
4. "0 merge conflicts across all 13 active PRs" will go stale and isn't something a reviewer needs.
5. The "After" fold prints the same run twice, followed by lock-session package lines (`qubes-db...`, `xen-libs`, `lock released`) that have nothing to do with this PR. Trim the duplicate tail; the full file stays linked.
6. The test-script and CI folds won't get opened.

## Edits

replace: ``policy.RegisterArgument` writes tokens without rejecting whitespace/newlines (allowing `PolicySyntaxError` injection) and creates policy files under the process umask instead of `0664`.`
with: `A qube allowed to call `policy.RegisterArgument` can make it write a rule that qrexec's parser rejects, and a single `PolicySyntaxError` in `/etc/qubes/policy.d` makes every qrexec call fail until the line is removed. The service writes tokens without checking them (whitespace, newlines, `+`, `dom0` as source) and creates the file under the process umask instead of `0664`.`

replace: ``0` merge conflicts across all 13 active PRs.

Fixes QubesOS/qubes-issues#11378`
with: `Fixes QubesOS/qubes-issues#11378`

replace: `The malformed cases ran against a scratch policy directory so the shared host's policy stayed valid. Commands and raw log:`
with: `The malformed cases ran against a scratch policy directory so the shared host's policy stayed valid. Only the script was tested live (the PR's test change doesn't apply to 4.3; its unit tests run in CI), and setups where dom0 services run as another account were not tried. Commands and raw log:`

add visible lines after `Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/35e3b7fc3ab00392af41e8d5850f6a2d35932a11/proofs/QubesOS__qubes-core-qrexec__262/README.md`:
````
```text
# stock, service argument test.L3Reg+X
file: -rw------- user:qubes content: test.L3Reg+X +L3ARG e2e-l3-b e2e-l3-reg allow$
parse as root: qrexec.exc.PolicySyntaxError: ...: service 'test.L3Reg+X' contains invalid characters: ('+',)
# PR, same calls (policy-register.log)
'test.L3Reg+X': e2e-l3-b → e2e-l3-reg request refused: invalid service name
test.L3Reg: 'dom0' → e2e-l3-reg request refused: invalid frontend domain
# real policy.RegisterArgument, valid call
stock: file: -rw------- user:user
PR:    file: -rw-rw-r-- user:qubes
```
````

replace (inside the "After: real call with the PR package installed in dom0" fold):
```
  removed /etc/qubes/policy.d/60-registered-arguments.policy

# tail of the locked dom0 session (lock1.sh): PR #262 package installed, real call, stock restored
qubes-core-qrexec-dom0-4.3.15-1.fc41  
qubes-core-qrexec-4.3.15-1.fc41       
qubes-core-qrexec-libs-4.3.15-1.fc41  
== 2026-12-12T11:01:45Z mode=real qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262.x86_64 policy.RegisterArgument e99f1050acf06474
  call exit=0
  file: -rw-rw-r-- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
  qrexec-policy-graph as dom0 user: }
  removed /etc/qubes/policy.d/60-registered-arguments.policy
== done 2026-12-12T11:02:08Z
qubes-core-qrexec-dom0-4.3.15-1.fc41.l
qubes-core-qrexec-4.3.15-1.fc41.l3pr26
qubes-core-qrexec-libs-4.3.15-1.fc41.l
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-db-4.3.3-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
qubes-db-dom0-4.3.3-1.fc41.x86_64
python3-qubesdb-4.3.3-1.fc41.x86_64
xen-libs-4.19.6-7.fc41.x86_64
final rpm -V: clean
lock released 11:02:08
```
with:
```
  removed /etc/qubes/policy.d/60-registered-arguments.policy
(stock package reinstalled afterwards, final rpm -V: clean)
```
(Mind the trailing spaces on the `qubes-core-qrexec-*` progress lines and the `content:` lines in the live text.)

remove fold: `Test script (dom0)`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the `0600 user:user` vs `0664 user:qubes` note ("the stock file was not root-only"), the scratch-directory caveat, the before fold and the malformed-token fold, and `Written with AI assistance.` as the last line.
