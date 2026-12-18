1. The author is closing their own pull request because `arraybolt3/trixie` already has both fixes for `StreamStdin`. Neither fix is on `master`.

2. On `master`, `StreamStdin` carries over between actions, and an action can specify the key more than once. Who is affected: not stated.

3. The two commits reset `StreamStdin` between actions and reject duplicate keys within an action.

4. The fixes already exist on `arraybolt3/trixie`, so the author is withdrawing the PR. Why it's safe to close while `master` remains affected is not stated.

5. Is `arraybolt3/trixie` scheduled to merge into `master`, or does `master` need a separate fix?

6. “Written with AI assistance (comment written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. No. There's no “Testing and verification” section in the comment. I'd check the two referenced commits and the branch's merge plans first.
