1. The notification proxy exits when it encounters `UnknownError`. The proposed fix returns an error instead so the proxy can keep running.

2. The proxy exits on `UnknownError`. What triggers it and who is affected are not stated.

3. It returns an error instead of exiting.

4. Not stated.

5. Which operation raises `UnknownError`? Does the caller receive the expected error, and can the proxy handle the next notification successfully?

6. None. Only the title was visible.

7. Yes. I'd look for a test showing that the proxy handles a subsequent notification after the error. No “Testing and verification” section was visible.
