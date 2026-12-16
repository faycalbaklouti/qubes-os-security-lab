BLOCKING: none

NON-BLOCKING:
- Smallest fix | Accept `+` or a space immediately after `qubes.SshAgent`. The diff changes only that comparison, with two observable consequences below.
- Ownership | `handler` at `unikernel.ml:16` owns dispatch. Line 6 defines the shared prefix. Lines 18 and 19 check the two distinct separators in one condition. Neither duplicates another dispatch site.
- Reuse | I searched the checkout for `prefix`, `starts_with`, `SshAgent`, `QUBESRPC`, `handler`, tests and fixtures. The existing prefix constant and Stdlib `String.starts_with` suffice. `Agent.handler` handles parsed requests. No repository matcher or test fixture exists.
- Deletions | None. Removing either alternative breaks current or legacy calls. Section H shows that dropping both separators accepts `qubes.SshAgentOther+` and returns identities. The final tree returns none. No tests changed or merely exercise a guard.
- Behaviour beyond the symptom | The `+` alternative accepts nonempty arguments too. Section A confirms `+foo` returns identities. Replacing `String.sub` and `<>` with `not` and two prefix checks makes short commands return 0 instead of raising (sections E and G). Neither effect requires a separate branch. Defaults, frame parsing and existing tests are unchanged.

CHOICE: n/a
VERDICT: ship
