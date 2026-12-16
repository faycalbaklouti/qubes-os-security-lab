# Council RESUBMIT-V3-doc-PR-1787-body, round 2 (prose, QubesOS/qubes-doc), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 40 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-doc-PR-1787-body/round-2/cut-body-round2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised client qube controls which port it requests. Two examples on the firewall page let it reach every local TCP service in the target qube." WITH "A compromised client qube controls the requested port. Two firewall examples let it reach every local TCP service in the target qube."
- REPLACE "This affects users who copied either rule and run another service in the target qube on 127.0.0.1 or all addresses." WITH "Users who copied either rule are affected if another service in the target qube listens on 127.0.0.1 or all addresses."
- REPLACE "Examples 1 and 2 use `*`, which matches every port. Both examples now allow only `+444`, as example 3 allows only `+445`. Example 3 now handles port 445 even when its rule follows example 1's." WITH "Examples 1 and 2 now allow only `+444` instead of `*` (every port). Example 3's `+445` rule now handles port 445 even below example 1's rule."
- REPLACE "I tested on Qubes OS 4.3.2 on bare metal, with three Fedora 44 app qubes and no net qube; the log is at PROOF_URL." WITH "I tested on bare metal with Qubes OS 4.3.2, three Fedora 44 app qubes and no net qube (PROOF_URL)."
- REPLACE "Examples 1 to 4 still work (4 after a qube restart), and the Read the Docs build command gave 0 warnings before and after." WITH "Examples 1 to 4 work (4 after a qube restart), and the Read the Docs build gave 0 warnings before and after."
- REPLACE "I did not test Debian templates, or the `sys-gui-vnc` setup that the GUI domain page sends to this section." WITH "I didn't test Debian templates or the `sys-gui-vnc` setup linked here from the GUI domain page."
- REPLACE "Only the names changed in the log: the qubes and policy file use the page's names instead of their unique test names." WITH "The log replaces only the qubes' and policy file's unique test names with the page's names."

### Reader

1. Two firewall examples grant a client qube access to more TCP services than the user intended. The change restricts the qrexec rules to the port the examples actually use.

2. Users who copied either example may have unknowingly exposed other services listening on localhost or all addresses in the target qube. A compromised client qube could reach those services without a prompt. The author demonstrated this with port 8443.

3. Examples 1 and 2 replace `*` with `+444`. Example 1 no longer intercepts requests intended for example 3's `+445` rule.

4. The client controls the requested port, so the policy needs to restrict it explicitly. Matching `+444` also lets the separate rule for port 445 take effect.

5. I'd check that both examples intend to allow only port 444, that port 8443 is denied after the change, and that example 3 still works when its rule follows example 1's. I'd also check why example 4 needs no change.

6. “Written with AI assistance: AI models found the problem, wrote the change and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. I'd want to see whether the tests demonstrated that the revised policy blocked access to the second service while preserving the intended connections.
