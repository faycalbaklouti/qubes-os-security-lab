# Council RESUBMIT-V3-openqa-tests-qubesos-PR-70-body, round 1 (prose, QubesOS/openqa-tests-qubesos), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 40 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-openqa-tests-qubesos-PR-70-body/round-1/cut-body-round1.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "across the boundary of the published build directory" WITH "across the published build directory boundary"
- REPLACE "A commit pushed after the requester's review can be the one whose archive the API unpacks." WITH "The API can unpack the archive of a commit pushed after the requester's review."
- REPLACE "The API unpacks with `unzip`, which restores the symlinks stored in the archive." WITH "The API uses `unzip`, which restores archived symlinks."
- REPLACE "The loop that moves the content of `repo/` into the build then follows a symlink named `repo`." WITH "The loop moving `repo/`'s contents into the build follows a symlink named `repo`."
- REPLACE "On a test openQA instance I showed that this moves the content of a server directory into the build, and the web server served it." WITH "On a test openQA instance I showed that the API moved a server directory's contents into the build and the web server served them."
- REPLACE "Other symlinks, to `/etc` and to openQA's configuration files, were published as they were." WITH "The API published symlinks to `/etc` and openQA's configuration files unchanged."
- REPLACE "Any other symlink is refused, so the API answers 500 and publishes nothing." WITH "For any other symlink the API returns 500 and publishes nothing."
- REPLACE "I didn't keep `unzip`, because a walk over the unpacked tree misses a symlink below a directory that the archive stores with mode 0311." WITH "After `unzip`, a walk over the unpacked tree misses a symlink below a directory that the archive stores with mode 0311."
- REPLACE "With the default umask 0022 an executable file stored as 0755 comes out as 0644." WITH "With the default umask 0022, a 0755 executable becomes 0644."
- REPLACE "On `main`, and again with the fix reverted," WITH "On `main` and after reverting the fix,"
- REPLACE "In a function-level check the new helper gave the expected result on all 59 archives, and the full logs are at PROOF_URL." WITH "The new helper passed all 59 function-level archive checks. Full logs: PROOF_URL."
- REPLACE "An archive whose only entry is the symlink `repo -> /var/lib/openqa/db`:" WITH "An archive containing only `repo -> /var/lib/openqa/db`:"
- REPLACE "An archive with `repo/key.pub` and symlinks to `/etc/openqa/database.ini`, `/etc/openqa/openqa.ini` and `/etc`:" WITH "An archive with `repo/key.pub` and the three symlinks listed below:"
- REPLACE "Reverted: the fix reverted" WITH "After reverting the fix"
- REPLACE "This run had `git revert` of the fix on top of it. Its tree is the tree of `main`, and the first crafted archive gives the result of `main` again (the build name differs by one minute):" WITH "After `git revert`, the tree matches `main`. The first crafted archive gives the same result (the build name differs by one minute):"
- REPLACE "The first line of `function-check/result.md`, which the table follows:" WITH "First line of `function-check/result.md`, above the table:"

### Reader

1. The openQA API can publish files from the server itself when it unpacks a repository archive containing symlinks. The fix restricts symlinks to the kind Arch repositories need and rejects archives containing any others.

2. An untrusted PR author may be able to expose files belonging to the openQA server after an authorized user requests a test run. The author demonstrated the file exposure on a test instance. Whether a PR author actually controls the archive in production remains an assumption.

3. The API extracts the archive into a temporary directory with `zipfile`, restores only symlinks to regular files in the same directory, and renames `repo/` into place. It rejects other symlinks before publishing anything.

4. Arch repositories need symlinks, so dropping them all would break existing builds. Checking the extracted tree after `unzip` can miss symlinks in directories the service cannot list. Using `zipfile` lets the API decide which links to create.

5. I'd ask whether the author confirmed archive control through the actual GitLab pipeline, which projects they checked, and whether any supported build relies on executable permissions or stored timestamps. I'd also want to see an Arch repository consumed successfully after publication.

6. I would have skimmed these sentences:

   > This code used `zipfile` until 500709b.

   > That commit switched to `unzip` because `zipfile` creates no symlinks.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.

7. Yes. I want to see which parts of the attack were demonstrated and which were inferred, and whether the regression check covers actual repository use rather than extraction alone.
