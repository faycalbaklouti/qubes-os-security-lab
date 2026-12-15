BLOCKING: none

NON-BLOCKING:
- The commit message never says why the profile list beats the glob in maintainer terms. It only implies it. | marmarek already dropped import-everything in qubes-release b2387d6 ("import only keys included in this package instead of all of them", QubesOS/qubes-issues#8632). Since then, 1d1a67f and eb9fde6 each added a key file that the glob made trusted. Add one sentence to paragraph 1: "Any key file added to qubes-release for another purpose becomes trusted the same way." This sentence links the two paragraphs (T3) and answers option C before a reviewer asks it.
- Paragraph 2 has a garden-path noun stack: "the three keys that the dom0 repository files name". A reader parses "files name" as a compound noun (S10, W1). | Rewrite it as "the three keys named in the dom0 repository files".
- "The unstable key stays because the qubes-dom0-unstable repository needs it." reads as if the key were already in the list. The diff adds it to the profile (T7). | Rewrite it as "The unstable key stays in the RPM database, because the qubes-dom0-unstable repository needs it."
- The subject and the commit message don't say how this relates to marmarek's preferred design on QubesOS/qubes-core-admin-linux#254 ("I would prefer another solution", which builds the keyring from enabled repositories). Without that, he may read this PR as a competing fix, and the sentence "It accepts update packages signed by any key in its RPM database" stops being true once #254 lands. | Leave the commit as it is. Put one sentence in the PR text: "#254 changes which keys qubes-dom0-update checks; this decides which keys a new install's RPM database holds", and add `Related to QubesOS/qubes-core-admin-linux#254`. Put the existing-install note for QubesOS/qubes-qubes-release#38 there too.
- Every devel install now logs `Failed to import the GPG key.`, because qubes-release main ships no `RPM-GPG-KEY-qubes-devel-unstable`. Maintainers read installer logs when they debug openQA runs. | Keep it, since the commit names it. File the missing devel unstable key as its own item for qubes-release main. Don't work around it in this repository.
- The released-ISO install arm used a different kickstart (no `poweroff`, and a `%pre` that started a waiting script). | Publish the repeated run with the common kickstart in the proof folder before the PR text links it. Otherwise the PR text should say the stock-build arm is the like-for-like baseline.
- The bare `QubesOS/qubes-issues#11404` trailer is the right form. Existing installs need qubes-release#38, so `Fixes` would close the issue too early. Bare references are in the repository's norms (13/100 commits). | Keep it as is.

Decisions that need no change:
- The key list goes in `qubesos.conf`. marmarek keeps it there (7960cc5).
- The post-script is deleted with its `Source8:` and `cp` entries, and the Source number gap stays. This matches marmarek's 9dc9cf4, which replaced a post-script with Anaconda's own mechanism and left the `Source7` gap.
- Nothing is duplicated: `ImportRPMKeysTask` is the one owner.
- The literal Fedora path sits next to the `$releasever` Qubes paths. These match the names in qubes-dom0.repo. marmarek used literals in 7960cc5, but the variable is the only form that covers both main (devel) and release4.3 with one commit. Maintainers would accept it because Anaconda documents the substitution (`data/anaconda.conf`).
- There's no version or changelog bump, and `0001` is untouched (repository guide §4 and §8).
- Testing matches the guide's Test row: the CI builder job, the three-arm container run of the real task, and full installs. The repository has no unit tests to add.
- Trade-off, keeping the unstable key versus a smaller trusted set: maintainers keep it. qubes-release `%posttrans` imports it by name (marmarek's b2387d6), and `--enablerepo=qubes-dom0-unstable` needs it.
- Trade-off, `$releasever` versus literals: maintainers would pick `$releasever`. The cost is one logged error on devel installs, against a profile that would otherwise give devel installs the wrong release key.

CHOICE: Option B, the profile list as the only place that imports keys and the post-script deleted. It follows marmarek's own pattern of replacing a post-script with Anaconda's built-in mechanism (9dc9cf4). It keeps the key paths where he edits them (7960cc5) and matches his own move from importing everything to named keys in qubes-release (b2387d6). Option A keeps a second shell copy of `ImportRPMKeysTask`. Option C leaves the glob that has already let #8632 come back twice.

VERDICT: ready after the non-blocking changes
