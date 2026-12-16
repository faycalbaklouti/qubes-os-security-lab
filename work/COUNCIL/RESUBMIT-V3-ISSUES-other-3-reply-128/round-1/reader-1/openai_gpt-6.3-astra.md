1. This is a follow-up on three reported failure cases after testing shared-memory-ring#47. That change fixes two ways to stop the listener, but other failures remain. The authors offer to test a maintainer’s fix.

2. An unknown TX response status still stops the Mirage frontend’s listener. A failed grant copy leaves the backend’s second fragment unanswered. Even recognized non-success TX statuses can send an exception to the frontend’s asynchronous exception hook. The effect on applications is not stated.

3. With #47, an oversized RX batch and `req_prod = 9999` no longer stop `listen`. The authors aren’t proposing a further patch.

4. Not stated.

5. I’d ask what the exception hook does in a running unikernel, whether the unanswered fragment prevents further progress, and which cases were reproduced with a real frontend and backend. I’d also need the actual proof link in place of `PROOF_URL`.

6. “Yes.”  
   “Point 3: neither.”  
   “Written with AI assistance (code reading and harness re-run, Claude Opus 5.5; text, Claude Fable 5.1; review, the council critic).”

7. There’s no “Testing and verification” section. I’d open the run log to see which failures persisted with #47 and what the harness observed.
