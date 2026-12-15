# Shape note: QubesOS/qubes-core-admin#1011, tree 0b14d66f31a8bc8c00b91d2e36c9c2d473f75d4a

Commit 39d534652dfdd28f9a80beea9554770571037a8c on main a9419362. `git diff --shortstat` against the base:
`2 files changed, 47 insertions(+)`: 24 lines in `qubes/vm/mix/net.py`, 23 in `qubes/tests/vm/mix/net.py`. The PR
head it replaces has 1093 insertions and 31 deletions.

Owner: `NetVMMixin` writes the net qube's `/qubes-firewall/<ip>/` entries when a qube starts
(`on_pre_spawn()` calls `reload_firewall_for_vm()` and `set_mapped_ip_info_for_vm()`). A start is refused in this
repository by a `domain-pre-start` handler that raises.
Existing code that does part of the job: `NetVMMixin.connected_vms` lists the qubes behind a net qube,
`is_halted()` gives the state, `qubes.exc.QubesVMError` is what the backup-restore extension raises at the same
event. No existing function compares the addresses of two qubes.
Sibling entry points: the three other `domain-pre-start` handlers (`DVMTemplateMixin`, the backup-restore and
PCI extensions) each raise from the handler, with no helper.
Places this patch changes: one new handler in `qubes/vm/mix/net.py`, one new test in `TC_00_NetVMMixin`.

Counts in `qubes/vm/mix/net.py` (qubes-code-quality C3.7), on base and on head:

| expression | base | head | reason when larger |
|---|---|---|---|
| loops over `connected_vms` | 10 | 11 | the new check. None of the ten compares addresses: they reload rules, detach or list running qubes. |
| `domain-pre-start` handlers in the file | 0 | 1 | the new check |
| comparisons of one qube's address with another's | 0 | 1 | the new check |
| `raise qubes.exc.QubesVMError` | 2 | 3 | the new refusal |

`style-check --kind shape`: 0 failures, 0 warnings (24 changed non-test code lines, 20 test code lines for 13
non-test code lines).

Not in the tree on purpose: a check when `netvm` or `ip` changes on a running qube, and a second call of the
check at `domain-pre-spawn` (PLAN.md, options C and B2).
