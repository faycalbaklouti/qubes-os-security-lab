1. The notification proxy currently exits when it encounters `UnknownError`. The PR changes that behavior so it returns an error instead.

2. The proxy exits on `UnknownError`. Who is affected and under what circumstances are not stated.

3. It returns an error instead of exiting.

4. Not stated.

5. What triggers `UnknownError`? Who receives the returned error? Can the proxy process subsequent notifications correctly?

6. None. I read the entire title.

7. Yes. I'd want to see the original failure reproduced and a subsequent notification delivered successfully after the error. No testing section was visible in the supplied text.
