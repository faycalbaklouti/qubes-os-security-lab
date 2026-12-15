# Rudd-O/qubes-shared-folders: subfolder request follows symlinks out of the share

Recommendation: SUBMIT (issue + PR). `[low priority]` tag: no.

## Facts
- Upstream: `https://github.com/Rudd-O/qubes-shared-folders`, default branch `master`, HEAD `0a2fd6075a7d278feca9c154653ee37b5f37b198` (2026-09-11). Same SHA as the audit (advisory 56 row 1); no commits since.
- Maintained: yes, last commits Sep 2026; maintainer merged outside PRs in 2025 (#19-#25). README has a "Security announcement" section for an earlier share-root escape (p9 `..` bug), so the maintainer treats escapes past the share root as security bugs. No symlink behaviour is documented as intended.
- Duplicates: none in 28 issues/PRs (open and closed); `QubesOS/qubes-issues` has only the 2017 feature request #2826.
- No CONTRIBUTING, no DCO, no AI policy, no templates.

## Mechanism
dom0 `contains()` (`py/sharedfolders/__init__.py`) compares `os.path.abspath` strings. Prior ALLOW_ALWAYS grants cover subfolders by the same check, so no prompt appears. The server's `ruddo.ConnectToFolder` runs `qfsd 0 1 "$requested_folder"`, which resolves symlinks in that path.

## Attacker and setup
- Opt-in third-party tool (not in default Qubes). Attacker: a compromised client qube that holds a grant for a folder on a server qube.
- Precondition: an outside-pointing symlink already exists somewhere in the granted folder (the client cannot create one over 9P; qfsd returns EACCES). Users do keep such symlinks in shared folders, but it is a precondition.
- Gain: read/write access to the symlink target directory (and, through the rename race, `..` above it) as the server's `user`, without a prompt. This is an isolation break between qubes in this tool's own threat model.

## Verification (tier: harness/container, real binary)
- Real `qfsd` binary (sha256 prefix `5709ae766dd8cb16`, built from the same `src/main.rs` with p9 0.3.3 = crates.io 0.3.2 + Rudd-O/p9-fedora-packaging patches), real `ruddo.ConnectToFolder` of each tree run as `user` via `setpriv`, real dom0 `ruddo.QueryFolderAuthorization` Python behind a stand-in `qrexec-client-vm`, Python 9P2000.L client. Fedora 41 container `localhost/verify-fable-c3-fc41`.
- Harness reused from the earlier verifier (`expansion-20261209/verify-fable-c3-r2/tests/shared-folders`), kinds changed to `pre` (upstream) and `fix` (this patch).
- Log: `logs/qfsd-pre-vs-fix.log`.

| Case | pre (0a2fd60) | fix |
|---|---|---|
| Q1 normal mount, subfolder, read/write | works | works |
| Q2 request `shared/link/private` | OUTSIDE exported, key read | refused |
| Q3 rename existing symlink over `proj` then attach | OUTSIDE exported, `../../top-marker.txt` read | checked directory served |
| Q4 400 reconnects during dir/symlink flip | 30 escapes | 0 escapes |
| Q5 two overlapping grants | OUTSIDE exported | refused |

Not tested: live Qubes, real qrexec, real kernel v9fs client (an earlier verifier ran a kernel 9p client for the bigger v1 patch; not repeated for this one).

## Patch
`patch/0001-ConnectToFolder-refuse-paths-that-go-through-a-symli.patch` (+9/-1, one file, `bash -n` clean, no new shellcheck findings). Behaviour change: a share path with any symlink component is refused (documented in PR text). Smaller than the published v1 patch (which also changed the dom0 protocol, VM-name regex, valid_path, caller check); those extras are left out on purpose.

## Not included (stay tracker-only)
Dotted VM names, `QREXEC_REMOTE_DOMAIN` caller check, DENY_ALWAYS `is_allow()` defence in depth, log-argument order: no demonstrated impact or separate topic.
