# Clarity judgement: reynir/qubes-mirage-ssh-agent#20

**Blocker.** Lines 18–20 (`---` followed by "I wrote the excerpt blocks in both 'Tested' sections from the quoted strings in the prompt...") are an internal note to the author. They would be published in the PR body. Delete them before posting. That note also says the excerpt above isn't verbatim, and it isn't: it adds `master:` / `PR:` prefixes and a parenthetical comment.

**Opening.** Line 1 lists three code changes but doesn't say what breaks. The main bug comes first: on Qubes 4.1+, `ssh-add` against this agent fails with `communication with agent failed`, because qrexec sends `qubes.SshAgent+ <source>` and the agent rejects it with `Wrong prefix`. The two robustness fixes follow in one sentence.

**Claim accuracy.**
- "an oversized frame header runs the unikernel out of memory" is close, but on `master` the trace shows an uncaught `Out of memory` exception in that connection, and the unikernel stays alive (`alive_after_oversize: YES`). On `master` the OOM came from the legacy `qubes.SshAgent` (space form) 25 MiB stream. The 256 MiB `+` request never got past `Wrong prefix`. The wording needs to match that.
- The short command on `master` gives `uncaught exception: Invalid_argument("String.sub / Bytes.sub")`. On the PR it's rejected with `Wrong prefix` and rc=1.
- The final key check lists only the Ed25519 key because step 8 removes the RSA key on purpose. Say so in a few words so it doesn't look like a lost key.

**Visible evidence.** Use real lines from `raw/out/{base,head}/run.txt`:
- `master`: `Wrong prefix`, the `ssh-add` failure, `Out of memory`, `Invalid_argument`
- PR: `Identity added`, `Good "file" signature`, `frame length out of bounds`, keys still listed after the oversize frame, short command rc=1

That's 9 lines across two blocks.

**Folds.**
- Before and After: keep both. They are one run each.
- Before: the console has 9 identical `Connection ... / Wrong prefix` pairs. Optionally keep the first two and replace the rest with a "(repeated)" note.
- After: the Solo5 ASCII banner and memory-map lines add nothing. Optionally cut them.

**Other.**
- `e2e-l6-sshcli` / `e2e-ed25519` aren't in the visible prose after the rewrite, except the key comment `e2e-ed25519` in verbatim output, which is acceptable.
- Inside the folds, the source qube name in `QUBESRPC qubes.SshAgent+ e2e-l6-sshcli` is evidence of the `+<source>` form. Keep it, or rename it to `sshcli` consistently. The fold intro "lab host names removed" is otherwise slightly inaccurate.
- Keep the untested-scope line.
