1. The proxy should create a fresh management disposable every time. The title marks this as a medium-priority security fix.

2. Not stated. The title suggests the proxy can reuse a disposable, but doesn't say what goes wrong or who is affected.

3. The proxy always creates a new management disposable.

4. Not stated.

5. When does the proxy currently reuse a disposable? What security boundary does that compromise? I'd also check that the new disposable is cleaned up on both success and failure.

6. None. I read the whole title.

7. Yes. I'd want to see what security impact was demonstrated and whether ordinary playbook runs still work.
