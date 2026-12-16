BLOCKING:
- `unikernel.ml:6,18` | Removing the separator makes `QUBESRPC qubes.SshAgentOther+ work` match too. The old check rejected that distinct service. The supplied proof covers `+`, `+foo` and the legacy space, but no service sharing the prefix. | Shrink the accepted set to `qubes.SshAgent` followed by a space or `+`. Keep the short-command rejection.

NON-BLOCKING:
- `unikernel.ml:16-18` | `handler` owns command dispatch. Line 6 defines the constant and line 18 performs the sole comparison. No duplicate filtering or scheduling.
- Reuse | I searched the supplied patch and context for `prefix`, `handler`, `String.starts_with` and test fixtures. The existing constant and OCaml's `String.starts_with` cover prefix matching. No repository checkout was available to search independently.
- Tests and scope | No tests or branches to delete. The supplied live checks exercise signing, key management, legacy calls and short-command handling. Replacing `String.sub` and `<>` also removes the short-command exception. No defaults, message-length limits or existing tests change.

CHOICE: n/a
VERDICT: shrink
