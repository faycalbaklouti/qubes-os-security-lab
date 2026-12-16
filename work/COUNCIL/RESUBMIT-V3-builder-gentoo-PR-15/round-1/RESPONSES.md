# Round 1 (plan): responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Critic: GPT 6.3 Astra, 3 blocking and 9 non-blocking points. Every point has one outcome below.

## Blocking

1. Which current build invokes the script. Accepted; the verification plan changes.
   The current entry point is the qubes-builderv2 template plugin (`main` at `12fc331`). For Gentoo it sets `TEMPLATE_CONTENT_DIR` to `builder-gentoo/scripts` (`qubesbuilder/plugins/template/__init__.py` lines 446-470). The prep stage runs `make -C .../template prepare build-rootimg` (line 815). `build-rootimg-prepare` runs `prepare-image` under `sudo env -i` with `TEMPLATE_ENV_WHITELIST` (`qubesbuilder/plugins/template/Makefile` lines 27-41 and 68-69). `prepare-image` calls `${TEMPLATE_CONTENT_DIR}/01_install_core.sh` (line 116), and that calls `../prepare-chroot-base` (qubes-builder-gentoo `scripts/01_install_core.sh` line 10). `example-configs/gentoo.yml` builds `gentoo`, `gentoo-minimal` and `gentoo-xfce` this way. The R4.1 `.gitlab-ci.yml` is stale, and `Makefile.gentoo` belongs to the retired builder v1.
   New plan: run `./qb ... template prep` for `gentoo-minimal` from builderv2 `12fc331`, with the podman executor and an image built from builderv2's `dockerfiles/fedora.Dockerfile`. One step is left out of that image: the Arch Linux devtools clone, which gitlab.archlinux.org refuses from this host with HTTP 403 and which Gentoo builds don't use. It runs on stock `c668a71` and on the revised tree.
   Found on the way: the whitelist has `GENTOO_MIRROR` but not `GENTOO_DISTFILES`. On this path the script therefore always downloads from its plain-HTTP default, and the realistic attacker is anyone on the path to distfiles.gentoo.org. The attack arms emulate exactly that. In the same image, `--add-host distfiles.gentoo.org:127.0.0.1` points the host name at a local HTTP server on port 80, and `01_install_core.sh` runs under the same `env -i` whitelist. The only step left out is the loop-mounted image file, which plays no part in the check.
2. The verification plan changes the code under test. Accepted. The run with the Portage listing workaround is dropped from the proof. With HTTPS dropped (non-blocking 2), the revised tree changes only the stage3 block, and every line after it is the same as on `main`. Both unmodified trees go through `qb`; the stage3 result and the Portage failure (the same on both) are recorded separately.
3. Two fold tiers. Accepted. FACTS.md asks for the bold Testing and verification fold (3-5 plain sentences: where, before and after, regression, limits, proof link), followed by one plain fold per run with its command and decisive lines. The full logs and the per-step model table stay on the proof page.

## Non-blocking

1. Prefer B and keep the failure handling and extraction order. Agreed. The `Wrong signature for $STAGE_FILE` message, `exit 1`, `popd` and the extraction stay as they are.
2. HTTPS only if the transport exposure is part of the fix. Accepted: dropped. After the fix, an on-path attacker can only replay an older Gentoo-signed stage3 or Portage snapshot. `02_install_groups.sh` then runs `updateChroot` (`emerge --update --deep @world`, line 29), and `emerge --sync` replaces the snapshot, so what is left is small and not demonstrated. It goes to a tracker note with the four-line patch (`tracker-notes/https-distfiles.md`).
3. Leave the mirror policy, the snapshot parser and the listing source out. Agreed; all three are tracker notes.
4. Make the regression criteria explicit. Accepted; PLAN.md now lists them:
   - `bash -n`, and `shellcheck` compared with `main`.
   - Stock, revised and reverted trees, each run in fresh cache and install directories.
   - Extraction recorded by marker files, not only by exit codes.
   - A genuine live download through `qb`.
   - A configured mirror through `GENTOO_DISTFILES` (a direct run, because builderv2 can't set it).
   - A missing signature file.
5. Title, `[sec:low]`, the closing line. Agreed. `Fixes QubesOS/qubes-issues#11386` goes last in the commit message, and in the body below the folds and before the disclosure.
6. Name the actor and limit the effect. Agreed for FACTS.md: lead with the attacker, and limit the effect to the build extracting the tarball as root. No claim about installed templates or the host.
7. "Keeps the parsing she questioned" and "her suggestion". Accepted; PLAN.md now says only that DemiMarie asked whether to use Sequoia.
8. "A two-line swap" understates C. Accepted. PLAN.md says switching to `sqv` also needs current keys and an executor package change, and that B leaves the expired-key handling as it is on `main`.
9. The reply shouldn't repeat the question. Accepted: one factual update, the change and why GnuPG stays, then the comment disclosure.

`git diff --shortstat` against `main`: before this round (the PR head) `2 files changed, 13 insertions(+), 5 deletions(-)`; the revised tree is recorded in the next round.
