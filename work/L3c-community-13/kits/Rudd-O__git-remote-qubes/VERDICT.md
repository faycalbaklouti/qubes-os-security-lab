# Rudd-O/git-remote-qubes: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact in the shipped configuration). `[low priority]`: n/a.

- Upstream https://github.com/Rudd-O/git-remote-qubes `master` HEAD
  `57a877f462e26371368071c385e97890b489bcc9` (2026-04-25), unchanged since the audit. Maintained.
  (The Alpine/Forgejo copy is out of scope: no credentials.)
- Finding: `src/gitremotequbes/server.py` enforces the `git-upload-pack`/`git-receive-pack` allow-list
  with `assert` (lines 20-65), which `python -O` / `PYTHONOPTIMIZE` strips.
- The shipped entry points run `#!/usr/bin/python3 -u` (`bin/git-local-qubes`, `bin/git-remote-qubes`),
  and the qrexec service `etc/qubes-rpc/ruddo.Git.in` just runs `exec @LIBEXECDIR@/git-local-qubes` (no `-O`, no `PYTHONOPTIMIZE` anywhere in the repo). No packaged or documented setup
  runs it optimised, so the check is always active for real users. The advisory already rated this LOW
  and conditional on `python -O`.
- The other parts of the tracker patch (client-side reply checks, dotted/`@default` targets, `copier.py`
  encode) have no demonstrated user impact; the UTF-8 framing and `..` traversal claims were already
  withdrawn in advisory 56.
- Tracker note: "Not sent upstream: assert-based check only matters under python -O, which no shipped
  configuration uses."
