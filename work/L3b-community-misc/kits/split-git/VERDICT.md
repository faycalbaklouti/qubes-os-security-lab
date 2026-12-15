# QubesOS-contrib/qubes-app-split-git: git.Fetch never completes; tag relabel; revoked keys; path checks

Recommendation: DO_NOT_SEND. Optional fallback for the judge: one `[low priority]` qubes-issues report for the fetch breakage (text below). No PR.

## Facts
- Upstream `master` `12fd1451d5270a25bedafd1e7edff749fb1c796c` (2023-08-06, packaging only). Code files last changed 2019-01-11 (`b55a63b`, Wojtek Porczyk). 2 PRs ever (both packaging by fepitre), 0 issues. Contrib testing only (Fedora 37-40); not published for R4.3.
- Fetch breakage still present: `git-remote-qrexec` sends the object id with no newline (`input=objectid.encode('ascii')`), and `qubes-rpc/git.Fetch` does `set -e; read objid`. `read` returns 1 at EOF without a newline in both dash and bash (re-checked 2026-12-12: `printf %s 0123abcd | dash -c 'set -e; read objid; echo got'` prints nothing, rc=1; same for bash). So every `git.Fetch` exits before sending anything. The code has been the same since 2018/2019, so as far as the code shows, fetching over split-git has never worked. Earlier tier: container with real git/gpgv over a simulated qrexec pipe (advisory 57 row 2).
- Duplicates: none in the repo; `QubesOS/qubes-issues` has only the closed contribution ticket #6031.

## Why not send
- No users are exposed. Fetch fails before any untrusted object is written, and no one has reported the breakage in six years, so the tool appears unused.
- The security sub-findings depend on fetch working or on objects that arrived some other way. The tag relabel needs signed tag objects already in the client's `GIT_DIR`. The revoked/expired key acceptance comes from `gpgv` semantics. The `git.List+..` / non-repo-directory case lets a client reach a git repository just outside `~/QubesGit/` (git walks up from `~/QubesGit/..` or from a non-repo directory), still only in the server qube that policy allowed and only through list/fetch of git objects; with fetch broken, only listing works. Fixing them means a rewrite of the verifier, which is not a minimal patch.
- A QubesOS-contrib PR goes to the same maintainers who asked us not to send minor PRs.

## Optional issue text (only if the judge overrides)
Title: `[low priority] qubes-split-git: git.Fetch exits before reading the object id, so fetch never works`
Body (official template headings): R4.2 contrib testing package `qubes-split-git` 1.0.1. `git-remote-qrexec` writes the object id without a trailing newline and closes stdin. `git.Fetch` runs `read objid` under `set -e`, and `read` returns non-zero at EOF without a newline, so the service exits before printing the object. Reproducer: `printf %s "$(git rev-parse HEAD)" | sh -c 'set -e; read objid; echo "$objid"'` prints nothing and exits 1. Fix: `read objid || test -n "$objid"` in `git.Fetch`, or append `\n` in `git-remote-qrexec`. Tested with a simulated qrexec pipe only. `Written with AI assistance.`
