# Council RESUBMIT-V3-core-admin-6-PR-1023-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1023-body/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "While this happens, other callers wait. In my lab, qvm-ls in dom0 waited up to 21.7 s." WITH "Other callers, including qvm-ls in dom0, wait."
- REPLACE "To do this, the qube writes thousands of entries under /features-request/ in its own QubesDB and then calls qubes.FeaturesRequest, which the default policy allows from every qube." WITH "The qube writes thousands of entries under /features-request/ in its own QubesDB and calls qubes.FeaturesRequest. The default policy allows every qube to call it."
- REPLACE "qubesd reads each entry with its own QubesDB call inside its event loop." WITH "In its event loop, qubesd makes one QubesDB call per entry."
- REPLACE "With this change, qubesd refuses a request with more than 1024 features before it reads any value." WITH "qubesd now refuses requests with more than 1024 features before reading any values."
- REPLACE "The four templates I checked request 70 to 83 features, so 1024 leaves a wide margin." WITH "The four templates I checked request 70 to 83 features, well below 1024."
- REPLACE "The check sits where the key list enters, so it limits both the reads and what is stored." WITH "Checking the key count up front limits both reads and storage."
- REPLACE "One limit remains: a request with exactly 1024 features still takes about a second, and a qube can repeat it." WITH "A qube can still repeat requests for exactly 1024 features, each taking about a second."
- REPLACE "I tested on Qubes OS 4.3.2 in a nested KVM lab, so the times only show the order of magnitude." WITH "Timings on Qubes OS 4.3.2 under nested KVM show only the order of magnitude."
- REPLACE "With this change, qubesd refused the same request in 0.5 s and stored nothing." WITH "Patched qubesd refused it in 0.5 s and stored nothing."

### Reader

1. A qube can stall qubesd by requesting thousands of features and cause persistent growth in qubes.xml. The patch caps each request at 1024 features before qubesd reads their values.

2. Any running qube can delay other callers of qubesd, including someone running `qvm-ls` in dom0. The default policy permits the request. An extension also saves requested `supported-rpc.*` features in qubes.xml.

3. qubesd rejects requests containing more than 1024 features before reading their values.

4. Counting keys up front limits both the number of QubesDB reads and the amount saved per request. The four templates checked requested only 70 to 83 features, leaving considerable headroom.

5. Can repeated requests with different feature names still grow qubes.xml indefinitely? How expensive is listing the keys before checking their count? I'd also check whether legitimate third-party templates can exceed the limit and whether the tests cover exactly 1024 and 1025 entries.

6. I skimmed these sentences:
   - “An extension then sets every requested supported-rpc.* feature whose value is 1, and qubesd saves them in qubes.xml.”
   - “Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.”

7. Yes. I'd want to see how long other callers waited before and after the fix, and whether the tests measured cumulative growth in qubes.xml. The remaining one-second delay per accepted request makes the scope of the mitigation particularly relevant.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-6-PR-1023-body/round-1/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Limit the number of features" WITH "Cap the feature count"

### Reader

1. This proposes a limit on the number of features in a `qubes.FeaturesRequest` call. The title classifies it as a low-priority bug.

2. Not stated.

3. It caps the number of features in a request.

4. Not stated.

5. What happens without the cap? How was the limit chosen? Does an oversized request fail as a whole, and could legitimate callers exceed the limit?

6. None.

7. Yes, if available. I’d want to see how requests at and above the limit behave. No testing section is visible.
