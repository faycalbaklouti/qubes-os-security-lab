# Council RESUBMIT-V3-unman-shaker-PR-36-body, round 2 (prose, unman/shaker), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-unman-shaker-PR-36-body/round-2/cut-body-r2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I showed this on Qubes OS 4.3.2: a client" WITH "On Qubes OS 4.3.2, a client"
- REPLACE "`qubes.Git` serves the name from stdin and never reads the argument." WITH "`qubes.Git` serves the name from stdin without reading the argument."
- REPLACE "approving `qubes.Git+public` in the prompt served `secret`." WITH "approving `qubes.Git+public` served `secret`."
- REPLACE "The shipped `git-qrexec` already sends the same name in both places." WITH "`git-qrexec` already sends matching names."
- REPLACE "A call without an argument is now refused, but `git-qrexec` has sent one since f67aea1 (Nov 2022)." WITH "Calls without an argument now fail, but `git-qrexec` has sent one since f67aea1 (Nov 2022)."
- REPLACE "After upgrading, reapply `git.install` to update an existing sys-git. `git.spec` applies it only on first install." WITH "Reapply `git.install` after upgrading sys-git because `git.spec` applies it only on first install."
- REPLACE "I tested on Qubes OS 4.3.2 with a sys-git qube and a client qube on debian-13-xfce, set up with the `git.install` and `git.install_client` states." WITH "I tested on Qubes OS 4.3.2 with sys-git and a client on debian-13-xfce, using `git.install` and `git.install_client`."
- REPLACE "Clone, commit, push and pull of `public` still work, and so does the README's any-repository rule." WITH "Clone, commit, push and pull of `public` still work, as does the README's any-repository rule."

### Reader

1. This fixes a repository access control bypass in sys-git. A client can request one repository through qrexec but get another by sending a different name on stdin.

2. Anyone who grants a compromised qube access to one repository risks exposing every other repository in sys-git to reads and writes. Even approving the correct repository in the default dom0 prompt doesn't prevent this.

3. `qubes.Git` rejects requests when the repository name on stdin differs from `QREXEC_SERVICE_ARGUMENT` or the argument is missing. Existing installations need to reapply `git.install` after upgrading.

4. Policy already checks the qrexec argument, and the standard client has supplied matching names since November 2022. Comparing them lets the service enforce the decision without changing the client protocol.

5. I'd check that the comparison happens before Git opens a repository, that legitimate clones and pushes still work, and whether any supported clients omit the argument. I'd also check how existing users will learn they need to reapply `git.install`.

6. I would have skimmed these sentences:
   - “Under the default `ask` rule from `git/create.sls`, approving `qubes.Git+public` served `secret`.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 without any manual check.”

7. Yes. I'd want to see that the patched service rejects both unauthorized reads and writes, that the other repository's history stays intact, and that ordinary access still works.
