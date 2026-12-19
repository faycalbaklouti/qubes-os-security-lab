# Council DOCS-REFRESH-20261219-0317, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 8 cuts applied, 1 not found | - | - | 45 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261219-0317/round-3/cut-docs.patch` (8 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "A backup restore that can't extract an archive now exits with an error instead of reporting success." WITH "If archive extraction fails, backup restore now reports an error instead of success."
- REPLACE "When an HVM qube starts, its audio qube, such as `sys-audio`, no longer asks dom0 for a GUI setting." WITH "At HVM startup, the audio qube, such as `sys-audio`, no longer asks dom0 for a GUI setting."
- DELETE "One part is fixed upstream."
- REPLACE "The two live runs under `tar2qfile` above tested its versions of 12 December, which also bounded the scrypt parameters and the size of `qubes.xml` and checked for missing volumes." WITH "The two live `tar2qfile` runs tested the 12 December versions, which also bounded the scrypt parameters and `qubes.xml` size and checked for missing volumes."
- REPLACE "The pull request reports a live test of that revision on Qubes OS 4.3.2 with Fedora 44 and Debian 13 vaults" WITH "The PR reports a live test of that revision on Qubes OS 4.3.2 with Fedora 44 and Debian 13 vaults"
- REPLACE "Our revision and answer went out on 16 December." WITH "We revised the PR and replied on 16 December."
- REPLACE "marmarek queued the client fix for an openQA test run on 18 December (label openqa-pending)." WITH "marmarek queued the client fix for openQA on 18 December (`openqa-pending`)."
- REPLACE "but it also dropped protected tags that dom0 had set" WITH "but also dropped protected tags set by dom0"

### Reader

1. This updates the audit’s documentation for 19 December 2026. Five fixes merged into the R4.4 development branch, but none has reached R4.3. It also corrects which backup restore failures the merged fix covers and updates the status of several other findings.

2. Qubes users checking whether they’re protected could mistake a merged fix for an available update. Anyone relying on the earlier backup restore results could also think the merged fix detects missing archives, failed volume imports and excessive scrypt parameters.

3. It records the five merges, updates the status tables and workarounds, explains why the protected-tag PR was closed, and documents the revised split-SSH behavior. It distinguishes the earlier backup tests from what actually merged.

4. The distinction between merged and released matters because users need to know what they can install. The distinction between tested revisions and merged code matters because the backup PR lost several checks before merging.

5. I’d check the final diff of #545 against advisory 12 and coverage row U8-04. Does a failed import process return an error while a failed individual volume import still returns success? The historical test results in U8-04 need a clear revision date. I’d also check the R4.3 package availability and whether the 19 December status date implies a broader recheck than the GitHub-only refresh described on the status page.

6. I would have skimmed these sentences:

   - “The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026.”
   - “Our revision and answer went out on 16 December.”
   - “On 18 December marmarek mentioned valpackett on the issue.”
   - “At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open.”
   - “The fixed findings follow at the end.”

7. There’s no “Testing and verification” section in the supplied text. I would open the linked #545 rework proof because the earlier live results cover a broader fix than the one that merged.
