# Council CORRECTIONS-20261217, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 48 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/CORRECTIONS-20261217/round-3/cut-docs.patch` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Its fix is the open pull request [Whonix/onion-grater#16](https://github.com/Whonix/onion-grater/pull/16)." WITH "Open pull request [Whonix/onion-grater#16](https://github.com/Whonix/onion-grater/pull/16) fixes it."
- REPLACE "With it, each remote client gets upload events only for the onion services it added and lookup events only for the addresses it looked up." WITH "Each remote client gets upload events only for services it added and lookup events only for addresses it looked up."
- REPLACE "A reference change in three parts stopped the leak in a test build and passed the normal-use checks." WITH "A three-part reference change stopped the leak in a test build and passed normal-use checks."
- REPLACE "An earlier prototype also stopped the leak but isn't proposed, because its storage driver also stops retrying requests when it runs short of resources." WITH "An earlier prototype stopped the leak but isn't proposed because it stops retrying requests when resources run short."
- REPLACE "The scanned ranges contained only bytes the test had written." WITH "The scan found only bytes the test had written."
- REPLACE "Builds without the first part stopped the leak as well, but failed the first writes after the change." WITH "Builds without the first part also stopped the leak but failed the first writes after the change."
- REPLACE "The upstream report proposes the same three parts, but with a first part that keeps both sizes for the frontend's lifetime to prevent this." WITH "To prevent this, the upstream report changes only the first part: keep both sizes for the frontend's lifetime."
- REPLACE "The earlier prototype isn't proposed as a fix, because its storage driver also turns resource shortages into failed requests instead of returning them to Windows for a retry." WITH "The earlier prototype isn't proposed because it fails requests on resource shortages instead of returning them to Windows for a retry."
- REPLACE "Two live runs on bare-metal Qubes OS 4.3.2, plus unit tests of each patch." WITH "Two live runs on bare-metal Qubes OS 4.3.2."
- REPLACE "The first patch passed the first run and its unit tests. The revised patch, submitted as [qubes-ansible#60][pr60], passed the second run and its unit tests." WITH "Both patches passed their unit tests. The first passed the first live run and the revision in [qubes-ansible#60][pr60] passed the second."
- REPLACE "Reported on 16 December 2026 in the pull request [qubes-ansible#60][pr60]." WITH "Reported on 16 December 2026 in [qubes-ansible#60][pr60]."
- REPLACE "That service ran when the play started and wrote a file in the target as `uid=0(root)`." WITH "When the play started, the service wrote a file in the target as `uid=0(root)`."
- REPLACE "In the second run, with both the shipped package and `main`, the restored qube's service received the play archive from dom0 and read a dummy inventory variable from it." WITH "In the second run, on both the shipped package and `main`, the restored qube's service received the play archive from dom0 and read a dummy inventory variable in it."
- REPLACE "Any other class under such a name, or a disposable you didn't start, is the case this page is about." WITH "Look for any other class under such a name or a disposable you didn't start."
- REPLACE "In the second, plain `qvm-ls` listed the restored qube. Its hidden status wasn't checked." WITH "In the second, plain `qvm-ls` listed the restored qube, but its hidden status wasn't checked."
- REPLACE "With either patch there is no lookup line and the created name ends in 8 random hex digits, as in `disp-mgmt-work-4488c0b1` in the proof." WITH "With either patch, the lookup line disappears and the new name ends in 8 random hex digits, as in `disp-mgmt-work-4488c0b1`."
- REPLACE "and removes it again when a setup step fails." WITH "and removes it if setup fails."
- REPLACE "qubesd refuses a taken name, so a play for a target whose random name is already in use fails instead of running in the other qube, the scheme of [qubes-mgmt-salt#50][pr50]." WITH "As in [qubes-mgmt-salt#50][pr50], qubesd rejects a name already in use, so the play fails instead of running in the other qube."
- REPLACE "On the dom0 path, the helper only sees the disposable the plugin just created, so the extra check guards nothing." WITH "From dom0, the helper sees only the disposable the plugin just created, so the extra check adds no protection."

### Reader

1. This updates three advisories to reflect upstream reports, proposed fixes and new test results. The biggest change is that the qubes-ansible advisory now documents a real paranoid restore and a successful live test of the submitted fix.

2. Readers get outdated information about which findings have been reported and which fixes have been tested. The affected users are those running the optional onion-grater profiles, Windows qubes with Xen PV storage, or qubes-ansible from dom0 after restoring an untrusted backup.

3. It links the onion-grater report and PR, distinguishes the tested xenvbd reference change from the unbuilt upstream proposal, and updates the qubes-ansible evidence, priority and submission status.

4. The tested fixes differ from what went upstream. Keeping those distinctions explicit lets readers see which results apply to each version and which claims remain unverified.

5. I’d check the linked reports and proof logs against the new claims. I’d also ask why advisory 87 retains `MEDIUM` in its filename when the PR is `sec:low`, and whether the difference is intentional.

6. I skimmed these sentences:

   > The Salt stack has the same flaw, reported as [qubes-issues#11412][i11412] with the fix [qubes-mgmt-salt#50][pr50].

   > In both runs the planted qube was an `AppVM` based on the test template.

   > Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, first patch by Claude Opus 5.5 with Gemini 4 Neon and Gemini 4 Carbon, revised patch and its live run by Claude Opus 5.5, text by Claude Fable 5.2, updated by Claude Opus 5.5.

   > Written with AI assistance.

7. There’s no “Testing and verification” fold in the supplied text. I’d open the linked proof pages because the distinction between tested and proposed fixes is central to these corrections.
