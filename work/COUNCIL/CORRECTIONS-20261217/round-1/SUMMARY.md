# Council CORRECTIONS-20261217, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 51 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/CORRECTIONS-20261217/round-1/cut-docs.patch` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "That fix differs from the patch above: it has no profile option." WITH "Unlike the patch above, it has no profile option."
- REPLACE "The other findings on this page have no upstream issue or pull request." WITH "No upstream issue or pull request covers the other findings."
- DELETE ", and the upstream report describes it in words"
- REPLACE "An earlier prototype also stopped the leak but isn't proposed, because its storage driver also stops retrying requests when it runs short of resources." WITH "An earlier prototype stopped the leak but isn't proposed because the driver stops retrying requests when resources run short."
- REPLACE "Read the two sector sizes only while connecting, and keep reading the disk size on watch events so that online resize still works." WITH "Read both sector sizes only while connecting. Keep reading the disk size on watch events for online resize."
- REPLACE "Every write and read completed at the right offset, and the scan found no bytes that the test hadn't written." WITH "Every read and write completed at the right offset. The scan found only bytes the test had written."
- REPLACE "The report proposes the first part in a stricter form that keeps the sizes for the lifetime of the frontend, which would close that. That form wasn't built." WITH "The report proposes keeping both sizes for the frontend's lifetime to prevent this. That version wasn't built."
- DELETE "The earlier prototype isn't proposed as a fix, because its storage driver also turns resource shortages into failed requests instead of returning them to Windows for a retry."
- REPLACE "The pull request is tagged `sec:low`. The Salt twin is tagged `sec:mid`." WITH "The pull request is tagged `sec:low`, the Salt twin `sec:mid`."
- REPLACE "The first patch passed the first run and its unit tests. The revised patch, submitted as [qubes-ansible#60][pr60], passed the second run and its unit tests." WITH "Both patches passed their respective live runs and unit tests. The revised patch is [qubes-ansible#60][pr60]."
- REPLACE "In the second run, with the shipped package and with `main`, the service of the restored qube received the play archive from dom0 and read a dummy inventory variable from it." WITH "In the second run, with both the shipped package and `main`, the restored qube's service received the play archive from dom0 and read a dummy inventory variable from it."
- REPLACE "With the revised patch, a new disposable ran the play, and the log of the restored qube got no new entry." WITH "With the revised patch, a new disposable ran the play. The restored qube's log got no new entry."
- REPLACE "In the second, a plain `qvm-ls` listed the restored qube, but the run didn't check whether it was hidden." WITH "In the second, plain `qvm-ls` listed the restored qube. Its hidden status wasn't checked."
- DELETE "`disp-mgmt-target-140acf41` and "
- REPLACE "With a new disposable on every run, the helper is only ever asked about a qube the plugin itself just created, so the extra check guards nothing on the dom0 path." WITH "On the dom0 path, the helper only sees the disposable the plugin just created, so the extra check guards nothing."

### Reader

1. This updates three security advisories to reflect upstream reports and new test results. It distinguishes the proposed onion-grater fix from the tracker patch, documents the Windows storage driver test results, and confirms the qubes-ansible problem after an actual backup restore.

2. Readers get outdated information about which findings have been reported and which fixes have been tested. The Windows advisory says the proposed checks were never tested, and the Ansible advisory says the revised patch still awaits testing. Both now have test results.

3. It adds upstream references, describes what each tested fix covered, and records the remaining limitations. The Ansible advisory now distinguishes the original test with a manually created qube from the later test with a restored qube.

4. The upstream proposals differ from the tested patches. Readers need to know which results apply to which version, especially because the Windows reconnect behavior remains untested.

5. I'd check that the linked proofs support the new claims and that the upstream reports describe the same changes. Why does the Ansible advisory retain MEDIUM when its PR is tagged `sec:low`? Does onion-grater#16 describe a proposed fix or one already merged?

6. I would have skimmed these sentences:

   > The Salt test showed a paranoid restore creating a hidden qube with that name on Qubes OS 4.3.2 with the same restore code.

   > Both patches passed their respective live runs and unit tests.

   > Models used: finding and prototype fixes by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, reference change and its test runs by Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

   > Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, first patch by Claude Opus 5.5 with Gemini 4 Neon and Gemini 4 Carbon, revised patch and its live run by Claude Opus 5.5, text by Claude Fable 5.2, updated by Claude Opus 5.5.

7. There is no “Testing and verification” section in the supplied text. I'd open the linked Windows and Ansible proofs because the new test results are the main reason to merge these corrections.
