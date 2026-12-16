# Council RESUBMIT-V3-qubes-release-PR-38-prose, round 1 (prose, QubesOS/qubes-qubes-release), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.round1.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 34 s |
| reader body.round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-qubes-release-PR-38-prose/round-1/cut-body.round1.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised UpdateVM can't sign anything, but it controls which files dom0 receives as updates, and dom0 accepts any of them that is signed by a key in its rpmdb." WITH "A compromised UpdateVM can't sign packages, but it chooses which updates dom0 receives. dom0 accepts any package signed by a key in its rpmdb."
- REPLACE "This works because a default R4.3.2 install trusts two keys that no dom0 repository uses:" WITH "A default R4.3.2 install trusts two keys no dom0 repository uses:"
- REPLACE "The UpdateVM can only send packages that Qubes OS signed with them, but those include devel builds." WITH "Only packages Qubes OS already signed with those keys qualify, including devel builds."
- REPLACE "R4.3.2 installs also have the devel key, because qubes-release ships its key file since 4.3-5." WITH "R4.3.2 installs also have the devel key, shipped since qubes-release 4.3-5."
- REPLACE "The current cleanup can't do it. It doesn't list these keys, and its single `rpm -e` removes nothing when any of its 11 keys is missing." WITH "The current cleanup omits these keys, and its single `rpm -e` removes nothing if any of its 11 keys is missing."
- REPLACE "It removes the keys one at a time and skips the ones that aren't installed." WITH "It removes keys individually, skipping missing ones."
- REPLACE "The package still ships and imports the same keys, and the cleanup still runs 5 minutes after the update." WITH "The package ships and imports the same keys. Cleanup runs 5 minutes after the update."
- REPLACE "dom0 doesn't need the removed keys: qvm-template checks templates with its own key files, and qubes-repo-devel imports the devel host key itself." WITH "qvm-template checks templates with its own key files."
- REPLACE "qubes-repo-devel imports that key through its own timer, a few seconds after it is installed. So the check for it runs when the cleanup timer fires, not in `%posttrans`. Otherwise a qubes-repo-devel installed during the 5-minute delay would lose its key." WITH "qubes-repo-devel's own timer imports the devel host key seconds after installation. Checking in `%posttrans` instead of at cleanup would remove that key if qubes-repo-devel was installed during the 5-minute delay."
- REPLACE "On main the devel host key is the release key, so the `%if` leaves this part out there." WITH "On `main`, the devel host key is the release key, so cleanup skips it."
- REPLACE "This is meant for R4.3 too, and it cherry-picks onto `release4.3` with the same diff." WITH "The intended R4.3 backport cherry-picks onto `release4.3` unchanged."
- REPLACE "main already has QubesOS/qubes-core-admin-linux#254, which checks updates against the keys of the enabled repositories. `release4.3` doesn't have it." WITH "Only `main` has QubesOS/qubes-core-admin-linux#254, which checks updates against enabled repositories' keys."
- REPLACE "I ran this on a Qubes OS 4.3.2 dom0 in a KVM virtual machine, with the keys of a fresh install and the package built by this repository's CI job from `release4.3` plus this commit." WITH "I tested on Qubes OS 4.3.2 dom0 under KVM with fresh-install keys. This repository's CI built the package from `release4.3` plus this commit."
- REPLACE "A qubes-repo-devel installed after the update but before the timer fired kept the devel key." WITH "qubes-repo-devel installed during the 5-minute delay kept the devel key."
- REPLACE "I didn't test a devel dom0 live, only its build and its scriptlet in a container, and I didn't test a real system upgraded from R4.2." WITH "I tested only the devel build and scriptlet in a container, not a live devel dom0 or a real R4.2 upgrade."

### Reader

1. This narrows which package signatures dom0 trusts on existing Qubes installations. It also fixes a cleanup bug that leaves obsolete keys in place whenever any key on the removal list is missing.

2. A compromised UpdateVM can offer dom0 a legitimately signed development build as an upgrade to a stable package. This was demonstrated on a fresh R4.3.2 installation. All R4.3 ISO installations also trust an unnecessary community templates key, and systems upgraded from R4.2 may retain another one.

3. The cleanup timer removes community templates keys individually, skipping missing keys. On release branches it also removes the development host key unless `qubes-repo-devel` is installed when cleanup runs. It preserves that key on `main`.

4. Individual removals prevent one missing key from blocking the entire cleanup. Checking for `qubes-repo-devel` when the timer fires accounts for installations during the five-minute delay. Template verification uses separate key files, and `main` needs the development host key as its release key.

5. I'd check whether subsequent package updates reimport the removed keys and reopen the five-minute window. I'd also check that template installation still works, that enabling the development repository during the delay preserves its key, and that the R4.3 backport works without the additional repository checks on `main`.

6. I would have skimmed these sentences:
   - “Only packages Qubes OS already signed with those keys qualify, including devel builds.”
   - “R4.3.2 installs also have the devel key, shipped since qubes-release 4.3-5.”
   - “Fresh R4.3 installs have none of them.”
   - “The intended R4.3 backport cherry-picks onto `release4.3` unchanged.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds, the container checks and the live test on Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. The opening establishes that dom0 rejected one development build after the change. I'd open the section to see whether normal updates, template verification and intentional use of the development repository were tested too.
