# DOCS-REFRESH-20261219-2128, round 3: responses

This is the last round. docs.patch is this round's input byte for byte (`cmp` against `inputs/docs.patch`, sha256 `b99f5ff8749cfcfc6c788fe7bf1a49b6ba6c1f54ec476f3d9c0fdff403d4b67b`). `git diff --shortstat` before and after: 7 files changed, 25 insertions(+), 20 deletions(-).

## Cuts

None of the four cuts corrects a fact, so none is applied in this last round.

1. "so GitHub lists the PR as closed." Rejected: wording only; the README spells out "pull request" in its prose.
2. "Rules copied from the old recipe still allow every port. Replace `*` with the intended port, for example `+444`." Rejected: wording only. The current sentence keeps the warning, the instruction and the syntax in one place, and the reader restated it correctly (answer 3: "tells firewall users to replace `*` with the intended port").
3. "Status as of 19 December 2026. Both pull requests were opened on 14 December and revised on 15 December." Rejected: the first is a fragment, and the second sentence is older text that this update didn't change.
4. "The original versions linked". Rejected: older text that this update didn't change.

## Reader

- Answers 1 to 4 restate the update correctly: the builder fix is merged but no fixed template is published, the documentation fix is published, and policies copied from the old recipe keep their `*` rule. No change.
- Answer 5: the three checks it names are in NOTES.md with their times. The newest R4.3 Arch Linux template in `templates-community-testing` is `4.3.0-202608190001`. Both doc.qubes-os.org pages, latest and R4.3, show the `+444` rules. The "Fixed upstream" row says why no release is needed. The last look at 22:09:52 UTC found no change on GitHub since 21:30 UTC.
- Answer 6: the same older sentences as in rounds 1 and 2; no change.
- Answer 7: nothing to change.
