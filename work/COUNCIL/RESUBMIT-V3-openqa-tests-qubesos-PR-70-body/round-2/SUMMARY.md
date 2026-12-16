# Council RESUBMIT-V3-openqa-tests-qubesos-PR-70-body, round 2 (prose, QubesOS/openqa-tests-qubesos), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 48 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-openqa-tests-qubesos-PR-70-body/round-2/cut-body-round2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The loop that moves the content of `repo/` into the build then follows a symlink named `repo`." WITH "The loop moving the contents of `repo/` into the build follows a symlink named `repo`."
- REPLACE "It re-creates only a symlink whose target is the bare name of a regular file beside it, as `repo-add` makes in an Arch repository." WITH "It re-creates only symlinks to regular files beside them by bare name, as `repo-add` does in Arch repositories."
- REPLACE "Modes now come from the service umask and stored times are lost, because `zipfile` restores neither." WITH "`zipfile` restores neither modes nor times. Modes now come from the service umask."
- REPLACE "On `main` and after reverting the fix, three crafted archives got HTTP 200 and exposed server files, and two more left a partial build behind." WITH "On `main` and after the revert, three crafted archives got HTTP 200 and exposed server files. Two others left partial builds."
- REPLACE "Just before the first archive, `comment 2` arrived while the build of pull request 2 still ran, so its command was queued in `/var/lib/openqa/db`." WITH "Just before the first archive, the API queued `comment 2` in `/var/lib/openqa/db` because pull request 2 was still building."
- REPLACE "An archive with `repo/key.pub` and the three symlinks listed below:" WITH "An archive with `repo/key.pub` and these three symlinks:"
- REPLACE "First line of `function-check/result.md`, above the table:" WITH "First line of `function-check/result.md`:"

### Reader

1. The openQA API can publish files from its own server when it unpacks a pull request’s build archive. The patch changes how the API extracts and publishes archives, while preserving the symlinks Arch repositories need.

2. An untrusted pull request author who controls the archive can expose server files or move them out of their original directory. This affects openQA operators. An allow-listed user must request the run, but the author can push another commit after that review. Whether the author actually controls the archive in the three projects is inferred, not confirmed.

3. The API extracts the archive with `zipfile` into a temporary directory and renames `repo/` into place. It recreates only symlinks that name a regular file in the same directory. Other symlinks cause an HTTP 500 response without publication. Archived permissions and timestamps are lost.

4. Checking the tree after `unzip` can miss symlinks inside directories the service cannot list. The exception for same-directory symlinks preserves compatibility with Arch’s `repo-add`.

5. I’d want confirmation that a pull request author can control the archive the API actually receives. I’d also check whether any supported repositories need executable files, preserved timestamps or other symlink layouts.

6. I would have skimmed these sentences:

   > The API published symlinks to `/etc` and openQA's configuration files unchanged.

   > Modes now come from the service umask.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.

7. Yes. I’d want to see whether the test covered the path from a pull request through CI to publication, or started with a supplied archive. I’d also check which real repository the regression test used and whether its contents remained usable.
