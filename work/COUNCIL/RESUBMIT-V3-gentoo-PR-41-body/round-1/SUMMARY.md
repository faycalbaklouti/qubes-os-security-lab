# Council RESUBMIT-V3-gentoo-PR-41-body, round 1 (prose, QubesOS/qubes-gentoo), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gentoo-PR-41-body/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A malicious or compromised Git server that a Gentoo template build fetches Qubes sources from can get an older release, one the Qubes developers signed, built and installed under the version the ebuild asks for, just by pointing the requested tag name at that older release." WITH "A malicious or compromised Git server supplying Qubes sources to a Gentoo template build can point the requested tag at an older signed release. Portage then builds and installs it under the requested version."
- REPLACE "I showed this with a Portage build of `app-emulation/qubes-gui-common-4.2.5` from a server that served `v4.2.5` as a lightweight tag on the 4.2.2 commit. In a qube from the gentoo-minimal template on Qubes OS 4.3.2, stock `release4.2` installed it with the 4.2.2 header (protocol 1.6 instead of 1.7)." WITH "In a gentoo-minimal qube on Qubes OS 4.3.2, stock `release4.2` installed `qubes-gui-common-4.2.5` with the 4.2.2 header (protocol 1.6 instead of 1.7)."
- REPLACE "This only affects building or updating Qubes packages from this overlay, which only Gentoo template users do, and none of the R4.3 template repositories lists a Gentoo template." WITH "Only Gentoo template users building or updating Qubes packages from this overlay are affected. No R4.3 template repository lists a Gentoo template."
- REPLACE "The cause is that `qubes_verify_sources_git()` runs `git tag --points-at` on the requested tag and accepts a trusted signature on any tag it lists, so when the server points the requested tag at the old commit or at the old signed tag object, the old release's own signed tag is in that list and its name is never compared with the requested one." WITH "`qubes_verify_sources_git()` accepts any trusted tag that `git tag --points-at` lists for the requested tag, without comparing names. Pointing the requested tag at the old commit or its signed tag object puts the old release's signed tag on that list."
- REPLACE "The check now takes the tags on the checked-out commit, since that commit is what Portage builds." WITH "The check now examines tags on the commit Portage builds (HEAD)."
- REPLACE "For a release, it accepts a tag only if the name inside the signed tag object equals the requested tag. The signature covers that name, but not the name of the ref that points to it." WITH "For releases, the name inside the signed tag object must match the requested tag. The signature covers that name, not the ref name."
- REPLACE "The trust check itself is unchanged. Live ebuilds still accept any trusted tag on HEAD." WITH "The same trust check applies. Live ebuilds accept any trusted tag on HEAD."
- REPLACE "Stock `release4.2` accepted both moved tags, `v4.2.5` as a lightweight tag on the 4.2.2 commit and `v4.2.5` pointing at the signed v4.2.2 tag object, this change refuses both in `src_prepare`, and with the change reverted both are accepted again." WITH "Stock `release4.2` accepted `v4.2.5` as a lightweight tag on the 4.2.2 commit or a ref to the signed v4.2.2 tag object. The fix rejects both in `src_prepare`. Reverting it restores acceptance of both."
- REPLACE "One behaviour change beyond the bug: a release build with `EGIT_OVERRIDE_COMMIT_*` set to a commit that doesn't carry the requested signed tag now fails, where stock verified the requested tag while building the override commit." WITH "Release builds now fail if `EGIT_OVERRIDE_COMMIT_*` selects a commit without the requested signed tag. Stock verified the requested tag but built the override commit."
- REPLACE "I only built qubes-gui-common, the other 13 ebuilds call the same function the same way, and I didn't build a template with qubes-builder-gentoo." WITH "I built only qubes-gui-common, not a template with qubes-builder-gentoo. The other 13 ebuilds call the same function the same way."
- REPLACE "Reverted: this change reverted" WITH "Reverted"

### Reader

1. A compromised Git server can make a Gentoo template build install an older, legitimately signed Qubes release under a newer version number. The fix checks that the signed tag names the requested release and points to the commit Portage builds.

2. Gentoo template users building or updating Qubes packages from this overlay can unknowingly install older code. For example, Portage installed `qubes-gui-common-4.2.5` with the 4.2.2 header, which uses protocol 1.6 instead of 1.7. The server can substitute only releases signed by Qubes developers.

3. Release ebuilds now require a trusted tag on HEAD whose signed name matches the requested tag. Live ebuilds still accept any trusted tag on HEAD.

4. The signature authenticates the name inside the tag object. The server can change the Git ref without invalidating that signature. Checking HEAD also ties verification to the source Portage actually builds.

5. I'd check that both forms of substitution described in the second paragraph fail, that a legitimate release still builds when several tags point to the same commit, and that live ebuilds retain their existing behavior.

6. I skimmed these sentences:
   - “In a gentoo-minimal qube on Qubes OS 4.3.2, stock `release4.2` installed `qubes-gui-common-4.2.5` with the 4.2.2 header (protocol 1.6 instead of 1.7).”
   - “No R4.3 template repository lists a Gentoo template.”
   - “The same trust check applies.”
   - “Written with AI assistance: AI agents found the bug, wrote the patch and this text and ran the tests above, and no person checked them by hand.”

7. Yes. I'd want to see which substitution cases were tested and whether the regression tests exercised real Portage builds. I'd also want to understand what the “Reverted” run establishes.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gentoo-PR-41-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how `qubes.eclass` verifies a release on `HEAD`. It adds a check on the signed release name and labels the issue low priority security.

2. Not stated.

3. It checks the signed release name on `HEAD`. The title doesn't say what it compares the name against.

4. Not stated.

5. Can a valid signature for a different release pass the current checks? Which builds are affected? I'd check that the change rejects a mismatched release and still accepts the intended one.

6. None.

7. Yes. I'd want to see the same mismatched release accepted before the change and rejected afterward, alongside a successful normal build. The title alone doesn't establish the security impact.
