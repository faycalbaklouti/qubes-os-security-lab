REPLACE "The first six fixes went upstream as PGP-signed pull requests, among them a split-gpg2 signing-prompt bypass." WITH "The first six fixes went upstream as PGP-signed PRs, including a fix for a split-gpg2 signing-prompt bypass." because this keeps the main fix in the lead and makes clear what went upstream.
REPLACE "The rest are reference diffs, among them a Mirage firewall fix, two kernel backports and three `release4.3` reliability fixes." WITH "The reference diffs include a Mirage firewall fix, two kernel backports and three `release4.3` reliability fixes." because the preceding sentence already distinguishes the first six fixes.
REPLACE "Prevents two qubes sharing a net qube from running with the same manually set IP, as can happen after cloning." WITH "Prevents two qubes on the same net qube from running with the same manually set IP after cloning." because this states the cloning example more directly.
REPLACE "Text copied from dom0 has no size limit and no entry in the global clipboard metadata." WITH "Text copied from dom0 has no size limit or global clipboard metadata entry." because both omissions share the same subject.
REPLACE "The rebased hardening patch of [advisory 55]" WITH "Rebased hardening patch from [advisory 55]" because the table needs no introductory article.
REPLACE "with the PGP-signed pull request [qubes-core-admin#1011]" WITH "with PR [qubes-core-admin#1011]" because the lead already says the first six fixes went upstream as PGP-signed PRs.
REPLACE "For the existing issue [#11308]" WITH "For existing issue [#11308]" because the article adds nothing to the table entry.
REPLACE "CI passed (`success`) when this folder was published." WITH "CI passed (`success`) at publication." because this preserves the verdict and timing in the same words as the preceding CI entry.
REPLACE "This audit's own fix, [#242]" WITH "This audit's fix, [#242]" because the possessive already identifies whose fix it was.
REPLACE "and this audit's pull request [#46]" WITH "and this audit's PR [#46]" because the table already uses the abbreviation.
REPLACE "A related fix for USB key export to a folder with a space in its path is" WITH "A related fix for USB key export to a path containing a space is" because the shorter wording retains the condition that triggers the problem.
REPLACE "with pull request [#2071]" WITH "with PR [#2071]" because the table already uses the abbreviation.
REPLACE "The `Patch0005` part is the minor issue" WITH "`Patch0005` is tracked as minor issue" because the issue link identifies the relevant part directly.
