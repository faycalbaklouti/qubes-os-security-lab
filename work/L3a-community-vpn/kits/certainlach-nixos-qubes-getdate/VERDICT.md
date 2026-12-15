# CertainLach/nixos-qubes: dom0 `qubes.GetDate` mishandles its argument

Recommendation: SUBMIT as a single PR (text in `pr.md`), no separate issue needed for a 2-line fix. Title tag `[low priority]`: no (the project uses no tags; the PR text says plainly it's a small functional fix).

## Facts
- Upstream: https://github.com/CertainLach/nixos-qubes, `trunk` HEAD `d50ecf2185ed5232c63845d7fe8e16395e5096d7` (19 Apr 2026), same as the 9 Dec audit. The script was last touched in `6c0c4e0`/`a8e34f2`/`906719a` (core-admin 4.3.44 bump); the bug is still there.
- Maintenance: active (commits Apr 2026; replied on #5 in May 2026). There have been no PRs ever (the PR list is empty), but nothing says PRs aren't wanted. The maintainer uses LLMs himself.
- Contribution rules: `AGENTS.md` asks for jj, NixOS-style subjects (`PACKAGE: CHANGE`), a `(slop)` suffix on LLM-generated commits, and a `Co-Authored-With:` trailer naming the model. The commit here follows the subject and `(slop)` rules. It deliberately omits the model-name trailer, because our standing rule bans model names in public posts. The orchestrator should decide this before sending: either add a generic trailer, or keep `(slop)` plus "Written with AI assistance." in the PR body.
- Duplicates: none (3 issues total, none about GetDate or clocks).
- Scope: NixOS used as dom0 is an experimental setup with very few users.

## Bug
nixos-qubes replaces upstream's Python `qubes.GetDate` with a bash script (`pkgs/development/python-modules/qubes-core-admin/default.nix`). The script copies the check `1 <= len(sys.argv) <= 2`, but `$#` doesn't count the program name the way `sys.argv` does. The result:
- `qubes.GetDate` with no argument (Qubes Windows Tools, `update-time.bat`) fails with "wrong number of arguments", so Windows qubes never sync their clock from dom0.
- `qubes.GetDate+nanoseconds` (`qvm-sync-clock` in every Linux qube) returns whole seconds instead of nanoseconds.

Functional bug only; no security impact.

## Evidence (tier: harness; the real script text extracted from the Nix file and run with bash)
`tests/test_getdate.py <checkout>` calls the script the way qrexec does (argument as `$1`):

| Call | Pre-fix | Post-fix |
|---|---|---|
| `qubes.GetDate` | rc=1, "wrong number of arguments, must have at most 1" | rc=0, `2026-12-12T07:36:14+00:00` |
| `qubes.GetDate+nanoseconds` | rc=0, `2026-12-12T07:36:04+00:00` (seconds) | rc=0, `2026-12-12T07:36:14,797426256+00:00` |

The post-fix file still parses (`nix eval ... builtins.typeOf (import .../default.nix)` = `"lambda"`, `logs/nix-parse-post.log`). Not tested: building the package or running it on a NixOS dom0. The script was run with GNU coreutils 9.4 `date`, not the nixpkgs build.

## Patch
`patch/0001-qubes-core-admin-fix-qubes.GetDate-argument-handling.patch`: 2 changed lines. It accepts 0 or 1 arguments and uses `-Ins` when the argument is non-empty, matching upstream's `"+nanoseconds" if sys.argv[1] else ""`.

The audit's 10-file patch also had kernel-name `..` checks (admin input; downgraded in advisory 54), `remove_kernel(app)` -> `remove_kernel(kernel_name)` (functional, not re-verified here), HTTPS-only curl in the `-url` installers (admin-supplied URLs; RPMs are GPG-checked), KDE `.desktop` `Exec=`, `oobe.nix` (not imported anywhere) and a path in a core-admin patch. Those are left out to keep one problem per PR. The `remove_kernel` typo would be the next candidate if the maintainer takes this one.
