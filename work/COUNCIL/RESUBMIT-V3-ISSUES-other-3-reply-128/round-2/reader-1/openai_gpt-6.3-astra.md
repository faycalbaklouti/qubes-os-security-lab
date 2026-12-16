1. This is a follow-up on three network driver failure cases after retesting with mirage/shared-memory-ring#47. That fix addresses part of the first case, but the remaining failures still reproduce.

2. The frontend stops listening on an unknown TX response status. A backend grant copy failure leaves the second packet fragment unanswered. The frontend also sends exceptions from recognized non-OK write responses to the asynchronous exception hook. The effect on users of the affected unikernels is not stated.

3. With shared-memory-ring#47, an oversized RX batch and `req_prod = 9999` no longer stop `listen`. The author isn't proposing a PR.

4. Not stated.

5. There's nothing to merge here. I'd ask what the affected unikernel does when the exception reaches the hook, and whether the unanswered fragment stalls subsequent traffic.

6. “Written with AI assistance (code reading and harness re-run, Claude Opus 5.5; text, Claude Fable 5.1 with code links added by Claude Opus 5.5; review, GPT 6.3 Astra).”

7. There is no “Testing and verification” section. I'd open the linked rerun results to see which failures the harness observed with #47 and which conclusions come from reading the code.
