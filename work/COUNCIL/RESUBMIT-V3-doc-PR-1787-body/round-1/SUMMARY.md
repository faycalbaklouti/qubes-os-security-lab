# Council RESUBMIT-V3-doc-PR-1787-body, round 1 (prose, QubesOS/qubes-doc), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 43 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-doc-PR-1787-body/round-1/cut-body-round1.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised client qube controls which port it asks for, so two examples on the firewall page let it reach every local TCP service in the target qube." WITH "A compromised client qube controls which port it requests. Two examples on the firewall page let it reach every local TCP service in the target qube."
- REPLACE "The user meant to open port 444, but the qrexec policy in dom0 then allows every port between the two qubes, without a prompt." WITH "The user meant to open port 444, but dom0's qrexec policy allows every port between the qubes without a prompt."
- REPLACE "This affects users who copied the rule of example 1 or 2 and run another service in the target qube on 127.0.0.1 or on all addresses." WITH "This affects users who copied either rule and run another service in the target qube on 127.0.0.1 or all addresses."
- REPLACE "The rules of examples 1 and 2 use `*` as the argument, and `*` matches every port." WITH "Examples 1 and 2 use `*`, which matches every port."
- REPLACE "This also lets the rule of example 3 handle port 445 when it stands below the rule of example 1." WITH "Example 3 now handles port 445 even when its rule follows example 1's."
- REPLACE "With the page's rules, a service I started on port 8443 answered under examples 1 and 2, and port 445 went to `mytcp-service`." WITH "Under examples 1 and 2, the service I started on port 8443 answered, and port 445 went to `mytcp-service`."
- REPLACE "Examples 1 to 4 still work, example 4 after a restart of the qube, and the documentation builds as on Read the Docs with 0 warnings before and after the change." WITH "Examples 1 to 4 still work (4 after a qube restart), and the Read the Docs build command gave 0 warnings before and after."
- REPLACE "In the log, the qubes and the policy file carry the page's names instead of the unique names they had on the test host; nothing else was changed." WITH "Only the names changed in the log: the qubes and policy file use the page's names instead of their unique test names."

### Reader

1. Two firewall examples grant a client qube access to every local TCP service in another qube when the user intended to allow only port 444. The change restricts both example rules to that port.

2. Users who copied either rule and run another service on localhost or all addresses in the target qube expose that service to a compromised client qube without a prompt. The author demonstrated this with a service on port 8443.

3. Examples 1 and 2 replace `*` with `+444`. Example 3’s existing `+445` rule can then handle port 445 even when it follows example 1’s rule.

4. The wildcard matches every requested port. Matching the intended port explicitly follows the convention already used in example 3 and prevents the earlier rule from overriding it.

5. I’d check that both examples still work on port 444, that port 8443 is denied rather than merely unreachable, and that example 3 handles port 445 with both rules installed in the stated order.

6. I would have skimmed the disclosure: “Written with AI assistance: AI models found the problem, wrote the change and this description, and ran the tests on Qubes OS 4.3.2; no one checked the results by hand.”

7. Yes. I’d want to see how the author established that qrexec policy caused the unexpected access and that the revised rules preserve the intended connections.
