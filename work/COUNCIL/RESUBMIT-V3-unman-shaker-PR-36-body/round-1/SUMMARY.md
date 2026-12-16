# Council RESUBMIT-V3-unman-shaker-PR-36-body, round 1 (prose, unman/shaker), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 29 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-unman-shaker-PR-36-body/round-1/cut-body-r1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "because it controls the repository name it writes to `qubes.Git` on stdin." WITH "because it controls the repository name on stdin."
- REPLACE "I showed this on Qubes OS 4.3.2: a client" WITH "On Qubes OS 4.3.2, a client"
- REPLACE "read a file from another repository, `secret`, and replaced the history of `secret` with a force-push." WITH "read a file from `secret` and replaced its history with a force-push."
- DELETE "So the README's per-repository rules don't limit a qube to one repository."
- REPLACE "Under the default `ask` rule from `git/create.sls`, the prompt read `qubes.Git+public`, and allowing it served `secret`." WITH "Under the default `ask` rule from `git/create.sls`, approving `qubes.Git+public` in the prompt served `secret`."
- REPLACE "With this change, `qubes.Git` exits when" WITH "`qubes.Git` now exits when"
- REPLACE "The shipped `git-qrexec` already sends the same name in both places, so clients don't change." WITH "The shipped `git-qrexec` already sends the same name in both places."
- DELETE "Normal clones and pushes work as before."
- REPLACE "An existing sys-git keeps the old service after a package update until `git.install` is applied again, because `git.spec` applies it only on first install." WITH "After upgrading, reapply `git.install` to update an existing sys-git. `git.spec` applies it only on first install."
- REPLACE "I ran it from `main`, from this commit, and with this commit reverted, and the client was allowed only `qubes.Git+public` by the README's per-repository rule." WITH "The README's per-repository rule allowed the client only `qubes.Git+public`."
- REPLACE "the client read `key.txt` from `secret` and its force-push replaced the history of `secret`." WITH "the client read `key.txt` from `secret` and replaced its history with a force-push."
- REPLACE "I didn't test `git.create` itself or the package's `%post`." WITH "I didn't test `git.create` or the package's `%post`."

### Reader

1. A qube can use permission for one Git repository to read or overwrite another in sys-git. The change makes the Git service enforce the repository name that dom0 approved.

2. Anyone using sys-git with repositories that have different access permissions is affected. Even under the default `ask` rule, a user can approve access to `public` while the requesting qube reads or overwrites `secret`.

3. `qubes.Git` rejects requests when the repository name on stdin differs from `QREXEC_SERVICE_ARGUMENT` or the argument is missing. Existing installations need to reapply `git.install` after upgrading.

4. The policy already checks the service argument, and the shipped client already sends matching names. Comparing them closes the gap without changing the client protocol. The client has supplied the argument since November 2022.

5. I'd check whether two names that compare equal can still resolve to an unintended repository, whether both clone and push still work for authorized repositories, and whether the upgrade instructions reach existing users.

6. I would have skimmed these two sentences:

   > On Qubes OS 4.3.2, a client allowed only `qubes.Git+public` read a file from `secret` and replaced its history with a force-push.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 without any manual check.

7. Yes. I'd want to see that the same unauthorized read and force-push fail after the fix, that the default prompt behaves as expected, and that ordinary Git operations still work.
