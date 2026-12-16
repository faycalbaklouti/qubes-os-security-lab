1. The R4.4 development version of two Admin API feature lookup calls silently accepts invalid options. The report demonstrates this on `CheckWithTemplate` and attributes the same behavior to `CheckWithTemplateAndAdminVM` because they share a parser. R4.3 is unaffected.

2. Management qubes and dom0 tools can send malformed requests and receive a successful feature lookup instead of an error. Callers have no indication that the API ignored their option.

3. The linked PR rejects unknown options with `ProtocolError("Invalid feature option")`.

4. Only `+deferred` is valid. Rejecting anything else prevents callers from mistaking an ordinary lookup for a successful request with their intended option.

5. I'd check that both calls reject unknown options, a trailing plus and extra arguments after `+deferred`. I'd also check that plain lookups and valid `+deferred` lookups still return the intended values, particularly when those values differ.

6. I skimmed these sentences:
   - “Commit c62902d2 introduced this with `+deferred`.”
   - “Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 dom0 with qubes-core-dom0 built from main and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section. I wouldn't open the before-fix trace on first reading because the actual behavior already gives the exact result. I'd follow the proof link before merging to check the post-fix behavior and valid lookups.
