# Round 2 (shape) responses, author Claude Opus 5.5

Critic: GPT 6.3 Astra, verdict ship, no blocking points. Tree reviewed: `85d1885197c24e7147d31867289de7e482fe67f8` (head `41ff6c8e465c6ae383313b63783859d38c14015d`), recorded in TREE.txt. `git diff --shortstat 064fb33`: 1 file changed, 19 insertions(+), 1 deletion(-), unchanged by this round.

Shape checker on the same tree: 0 FAIL, 3 WARN. `prod-copy` and both `same-stmt` WARNs point at the script's own dialog idiom: each error site sets `title`/`msg`/`question`/`button` and calls `generic_gui_message.py "error"`, and the script has no dialog helper (blockquote line: 4 places on base, 5 on head; error dialogs: 8 on base, 9 on head). Adding a helper would refactor eight existing call sites beyond this bug.

## NON-BLOCKING

1. Smallest change: keep both hunks. Agreed, no change.
2. Owner `preparation()`, loop over separate arguments. Agreed, no change. The container harness shows the later-argument case is refused (`proof/logs/argument-cases-container.log`).
3. Existing helpers searched, none rejects options. Agreed, no change.
4. dist-ai passes don't establish the new behaviour. Agreed. The behaviour evidence is the container harness and the Qubes end-to-end run, and the body says so. A dist-ai test for the refusal is out of scope here: it's a tracker follow-up for `org-ai-assisted/dist-ai` (non-security, so no submission from this lane).
5. Edge effects: `-`, `--` and relative `-` file names refused; on a Whonix-Gateway, a `-` link now exits 1 with the refusal instead of the gateway's "not supported" dialog with exit 0. Accepted as intended. FACTS.md lists both, and the body keeps the file-name trade-off. The gateway case changes nothing a user could do before (links never open on the gateway), so the code stays as is.
