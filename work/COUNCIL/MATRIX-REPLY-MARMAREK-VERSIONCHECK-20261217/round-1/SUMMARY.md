# Council MATRIX-REPLY-MARMAREK-VERSIONCHECK-20261217, round 1 (reply, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-reply-marmarek-versioncheck-20261217.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 49 s |
| reader matrix-reply-marmarek-versioncheck-20261217.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 59 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-reply-marmarek-versioncheck-20261217.md

Cut text: `/srv/lanes/council/MATRIX-REPLY-MARMAREK-VERSIONCHECK-20261217/round-1/cut-matrix-reply-marmarek-versioncheck-20261217.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "we'll write it as a test job" WITH "we'll add a test job"
- REPLACE "It will compare the versions of each Qubes component installed in dom0 and in every template of the run, and fail with a list of the packages that lag" WITH "It'll compare installed Qubes component versions across dom0 and every template in the run. On failure, it'll list the lagging packages"
- REPLACE "4.3.36 on Fedora against 4.3.35 on Debian" WITH "4.3.36 on Fedora vs. 4.3.35 on Debian"

### Reader

1. The reply confirms plans for an openQA job that compares installed Qubes component versions across dom0 and every template in a test run. It will report which packages are behind and where.

2. Packages can differ in version across templates. Who is affected and what breaks as a result are not stated.

3. The job compares installed versions and lists lagging packages when the check fails.

4. Not stated.

5. How will the job distinguish an unintended version mismatch from a legitimate difference between distributions? What happens when a component is installed in only some templates?

6. “We'll link the PR here when it's ready.”

7. No. There is no “Testing and verification” section. This is a commitment to submit a PR, so I'd look for test results there.
