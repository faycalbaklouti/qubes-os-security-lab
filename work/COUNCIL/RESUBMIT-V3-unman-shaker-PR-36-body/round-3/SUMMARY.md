# Council RESUBMIT-V3-unman-shaker-PR-36-body, round 3 (prose, unman/shaker), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 34 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-unman-shaker-PR-36-body/round-3/cut-body-r3.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I showed this on Qubes OS 4.3.2: a client" WITH "A client"
- REPLACE "`git-qrexec` names the repository twice: in the qrexec call (`qubes.Git+REPO`), which policy checks and the dom0 prompt shows, and on stdin." WITH "`git-qrexec` names the repository in both the qrexec call and stdin. Policy checks the call argument, which the dom0 prompt shows."
- REPLACE "`git-qrexec` already sends matching names. Calls without an argument now fail, but `git-qrexec` has sent one since f67aea1 (Nov 2022)." WITH "Calls without an argument now fail, but `git-qrexec` has sent matching names since f67aea1 (Nov 2022)."
- REPLACE "With this commit both were refused, and with the default `ask` rule on bare metal, allowing the `qubes.Git+public` prompt no longer served `secret`." WITH "This commit refused both. Under the default `ask` rule on bare metal, approving `qubes.Git+public` no longer served `secret`."

### Reader

1. The PR fixes a mismatch between the repository dom0 authorizes and the one sys-git serves. A compromised client can use that mismatch to read or overwrite a repository it has no permission to access.

2. Anyone who grants a qube access to one repository in sys-git risks exposing every other repository there. Even approving a request for `public` under the default `ask` rule can give the client access to `secret`.

3. `qubes.Git` rejects requests when the repository name on stdin differs from the service argument or the argument is missing. Existing installations need to reapply `git.install` after upgrading.

4. The service argument is what policy checks and the user sees in the prompt. Comparing the two names enforces that decision without changing the protocol used by `git-qrexec` since November 2022.

5. I'd check whether any supported clients still omit the argument, whether ordinary clones and pushes still work, and whether the upgrade can apply the fix automatically. Otherwise, users may upgrade and remain vulnerable.

6. I would have skimmed these sentences:
   - “`git-qrexec` names the repository in both the qrexec call and stdin.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 without any manual check.”

7. Yes. I'd want to see that the same unauthorized read and force-push both fail after the fix, that the protected repository stays intact, and that authorized operations still succeed.
