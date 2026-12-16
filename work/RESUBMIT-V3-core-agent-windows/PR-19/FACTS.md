# Facts: QubesOS/qubes-core-agent-windows#19 (revision of 16 Dec 2026)

Everything here is from the final commit `b4d9208040ba9fbc02e978666caac283c7cfa3fd` (tree `eb976ca2`), its commit message, the build and the live run. Placement: V visible, T in the bold "Testing and verification" fold, F in a plain fold with decisive lines, X leave out. Write PROOF_URL where the proof link goes; the publisher replaces it.

Title: `qrexec-agent: restrict handler account selection to SYSTEM [bug:low]` (the commit subject plus the tag).

## What breaks (V, first sentence without code names)

- In a Windows qube, any local user can have the local handler of an allowed qrexec call run as SYSTEM or as another user. Example first sentence: "In a Windows qube, any local user can make qrexec-agent run a qrexec call's local handler as SYSTEM or as another user."
- It happens once dom0 allows the call, and `qubes.NotifyTools` to dom0 is allowed by the default policy without asking.
- This stays inside the qube, so it is a bug, not a Qubes security issue (one clause).

## Cause (V)

- The `qrexec_trigger` pipe is writable by Everyone, and each request names the account that runs its local handler; `(null)` means SYSTEM. qrexec-agent passes that account on to qrexec-wrapper without checking who sent the request.

## The change (V, behaviour terms)

- Only SYSTEM clients choose the account. Other clients get their own account, taken from the token the pipe server captured (`QpsGetClientToken()` from QubesOS/qubes-windows-utils#11), in the exact spelling qrexec-wrapper compares with.
- The agent refuses identification-level tokens, which a client can hold for anyone who connected to its own pipe, and refuses an account named `(null)`.
- It reads the user name and the command line with one helper that checks their size and terminating NUL, and it releases the pipe client on every error path, so a refused request doesn't leak it.
- Behaviour change a maintainer should know (V, one clause): a request from the logged-on user that asks for `(null)` now runs as that user, not as SYSTEM.

## Why this design (V, at most one sentence, only if it fits)

- The name comes from the client's token the same way qrexec-wrapper gets the logged-on user's name, so a client asking for itself still gets the logged-on user's session.

## Limit (V or T, one clause)

- qrexec-wrapper selects the account by name, so a domain account whose short name equals the logged-on user's name isn't told apart. On `main` any local client picks any account.

## Dependency (V, trailer)

- `Requires: https://github.com/QubesOS/qubes-windows-utils/pull/11` (head `69793a08` tested).

## Verification (T: three to five plain sentences)

VERIFICATION_PENDING

## Trailer (V, last lines)

- `Fixes QubesOS/qubes-issues#11362`
- The disclosure sentence is added after your text by the lane; don't write one.

## Leave out (X)

- How the bug was found, the earlier head and its proof, the council rounds, the dropped hunk, lab names, model names, and the Doxygen comments.
