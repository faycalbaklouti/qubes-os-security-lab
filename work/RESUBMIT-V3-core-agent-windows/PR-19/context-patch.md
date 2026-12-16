# Context for the patch round: QubesOS/qubes-core-agent-windows#19 (qrexec-agent)

The artifact is the commit as it would be pushed (`git format-patch` against `main` `02d51a15`). It replaces the PR's only commit `4a00bf6d` (+134 -27, no review yet); this revision is +131 -28.

What changed against the posted head, following council round 1 (plan) and its answers:
- Dropped: terminating `service_name` and `target_domain` (other request fields, only logged; now a separate tracker note).
- Kept: `SetRequestUser()` (the fix), `ReadClientString()` (checks the strings the fix compares, and replaces two copies of the same read), and the release of the pipe client on every error path (the fix adds refusal paths; round 1 asked to keep it).
- New commit message: subject `qrexec-agent: restrict handler account selection to SYSTEM` (58 characters), no tool trailer, no "Also" paragraph, `Requires QpsGetClientToken() from qubes-windows-utils.` and `Fixes QubesOS/qubes-issues#11362`. `style-check --kind commit-msg`: 0 failures, 0 warnings.

Answers to round 1's blocking points (full text in round-1/RESPONSES.md):
1. Release on failure: kept.
2. Name as identity: qrexec-wrapper's interface is a name (it compares with `GetUserName()` of the console session's token, else `LogonUser(name, ".", ...)`); local account names are unique on the machine; the domain-account case with the same short name as the logged-on user is stated as a limit, since selecting by SID would change qrexec-wrapper's interface.
3. Discriminating cases: see the results below.

Build (EWDK, qubes-builderv2's local Windows build script, MSVC `/W4 /WX`): windows-utils#11 (`69793a08`) Release, the agent at `main` Release, this commit Release and Debug: 0 warnings and 0 errors each (`build/run-build.log` in the proof folder). The #19 binaries contain the new log strings; the `main` build doesn't.

Repository facts: no unit tests or fixtures (repository guide, section 3); CI only builds. `PipeClientThread()` is the only reader of the `qrexec_trigger` pipe; qrexec-client-vm writes the request and closes the pipe, so a refused request never makes the client wait.

RESULTS_PENDING
