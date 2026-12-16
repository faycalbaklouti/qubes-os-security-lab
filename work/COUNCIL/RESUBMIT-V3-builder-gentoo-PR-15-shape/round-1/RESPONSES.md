# Shape round 1: responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Tree reviewed: `3d495b31614cbbc18c0e59f12e6aa3ce526c0b1c` (commit `e8f26a1`). Critics: GPT 6.3 Astra returned an empty answer (`failed or refused (0)`, 9 s), so it counts as a review not done. Gemini 4 Neon answered: verdict `shrink`, 1 blocking and 1 non-blocking point.

## Blocking: bare file names on the gpg line, and the leftover `pushd`/`popd`

Accepted. The failure was reproduced before any change, in the qubes-builderv2 Fedora executor image (GnuPG 2.4.9), with the attack harness of this lane: `attack-run.sh` with `make-dash-roots.sh`. The web server answers for distfiles.gentoo.org. It serves a stage3 list whose line 6 names the stage3 `-h` or `--help`, the dummy tarball under that name, and Gentoo's real `.asc` of the real stage3.

| Log | Tree | Stage3 name | gpg | Dummy extracted |
|---|---|---|---|---|
| D3-shape-r1-tree-dash-h | `3d495b3` | `-h` | prints its help text, exit 0 | yes |
| D4-shape-r1-tree-dash-help | `3d495b3` | `--help` | prints its help text, exit 0 | yes |
| D1-main-dash-h | `main` | `-h` | prints its help text, exit 0; then the appended hash passes `sha512sum -c` | yes |
| D2-main-dash-help | `main` | `--help` | `gpg: invalid option "--help.DIGESTS"`, exit 2 | no |

One correction to the critique. It says `main` resists the dash names apart from gpg's exit code for `-h`. In D1, `main` also extracted the dummy: awk takes `-h.DIGESTS` as a file operand after its program text, so the appended hash line passes. On `main` the dash name is one more route into the bug this PR fixes. On tree `3d495b3` it bypassed the fix itself. So the point stands, and it blocks.

Outcome (a), fixed in the owner: the stage3 block of `prepare-chroot-base`, with no new branch. The gpg line now passes `"${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"`, the form the tar line below it already uses. `pushd`/`popd` are gone, since nothing in the block depends on the working directory any more. The Portage block keeps its own `pushd`/`popd` for `md5sum -c`. Its file name can't start with a dash, because the `grep` that finds it requires a leading `portage`.

New commit `b13bab7`, tree `b6937a1adf93d5292b611e054cf9538627e04ef4`. `git diff --shortstat` against `main`: before this round `1 file changed, 2 insertions(+), 6 deletions(-)`, after `1 file changed, 2 insertions(+), 8 deletions(-)`. The two extra lines are deletions (`pushd`, `popd`); no line was added. `bash -n` passes; shellcheck finds the same 9 findings as on `main`; `style-check --kind shape` reports 0 failures and 0 warnings.

The whole proof is re-run on the new tree, with the dash names added as runs B6 (`-h`) and B7 (`--help`).

## Non-blocking: say in the commit message why the paths are full

Accepted. The commit body now ends: "Pass both files with their full path. The file name comes from the stage3 list, which isn't verified, and gpg would read a name starting with a dash as an option." `style-check --kind commit-msg`: 0 failures, 0 warnings.

## Next

Shape round 2 on tree `b6937a1adf93d5292b611e054cf9538627e04ef4`.
