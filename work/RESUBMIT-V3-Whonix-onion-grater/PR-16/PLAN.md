# PLAN: Whonix/onion-grater#16, rework by its code author (Claude Opus 5.5)

## Problem

With an opt-in profile that allows `HS_DESC` (40_bisq, 40_cwtch, 40_haveno, 40_onionshare), onion-grater passes every `HS_DESC` event Tor emits to every client that subscribed, so a compromised Whonix-Workstation learns which onion services the other workstations on the same gateway publish and look up (shown live on Whonix 18 and Qubes-Whonix 18, issue #15). PR #16 fixes it, but its first commit bundles four other changes (regex anchoring, `DEL_ONION` and `GETINFO onions/current` ownership, a `SETCONF DisableNetwork=1` no-op, a rewrite of `onion-grater-merger` plus filter "specificity"), and its `HS_DESC` commit builds on that commit's global per-source-IP table with a lock, a condition variable and a 1-second hold (+345/-112 lines, 3 files).

## Facts that decide it

- Tor answers `GETINFO onions/current` with the onions of the asking control connection only, and `DEL_ONION` reaches that connection's onions plus detached ones (tor <version> `getinfo_helper_onions`, `handle_control_del_onion`). onion-grater opens one Tor control connection per client (`FilteredControlPortProxyHandler.handle` -> `connect_to_real_control_port`). So the `onions/current` rewriter is a no-op, and cross-workstation `DEL_ONION` needs a detached onion (only 40_cwtch adds `Flags=Detach`); neither was demonstrated.
- No shipped profile and not the default Whonix profile has a top-level `|` in a pattern, so the anchor change has no shown impact. `DisableNetwork` is denial of service only. The merger changes are reliability fixes and a reformat (3-space to 4-space, header removed).
- Tor writes the `HSFETCH` reply before it starts the fetch (`control_cmd.c`: `send_control_done` before `hs_control_hsfetch_command`), and `CREATED`/`UPLOAD`/`UPLOADED` of a new service come from the periodic descriptor build and upload, after the `ADD_ONION` reply. Apps (from the earlier lanes' source reading): Bisq 2 waits for `UPLOAD`/`UPLOADED` of its own service and `RECEIVED`/`FAILED` after its own `HSFETCH`, Haveno (netlayer) and OnionShare (stem) for `UPLOAD`/`UPLOADED`, all on one control connection; Cwtch doesn't wait. The shipped `REQUESTED` patterns don't match Tor's v3 line (it has `HSDIR_INDEX=`), so no client gets `REQUESTED` today.
- The repository keeps no tests: its AGENTS.md says they live in `org-ai-assisted/dist-ai` (`onion-grater-tests`, `onion-grater-tests-e2e`), which CI runs on every PR.

## Options

A. Keep: split commit 1 into its logical commits, keep commit 2. Needs no new end-to-end run for commit 2. But it ships four non-security changes (stopped since 14 Dec), a whole-file reformat of `onion-grater-merger`, a no-op rewriter and new merge behaviour nobody asked for. A shape review would say shrink.

B. Security-only port of the reviewed design: one commit on `master` with commit 2 and the parts of commit 1 it needs (module-level dicts keyed by source IP, `threading.Condition`, in-flight hold, `deque(maxlen=1000)`), about +150 lines. Keeps the reviewed behaviour, including a second connection of the same workstation seeing its own events. Cost: new machinery (globals, a lock, waiting inside stem's event thread) that the maintainers must carry across every resync with Tails.

C. Security-only rewrite in the object that owns per-client filtering: `FilteredControlPortProxySession` already keeps `client_streams` and drops other clients' stream events in `event_cb()` for tor-browser-mode. Keep two sets there: the `ServiceID` of each `ADD_ONION` reply and the address of each `HSFETCH` Tor accepted (`250`), recorded in a response rewriter set up in `handle()` next to the existing circuit-status one. In `event_cb()`, for remote clients and unless `--complain`, drop an `HS_DESC`/`HS_DESC_CONTENT` event unless it is about the client's own service (any action) or its own lookup (`REQUESTED`, `RECEIVED`, `FAILED`, content). Local clients unchanged. No globals, no lock, no hold; about +45 lines in one file.
   Trade-offs: (1) per connection, not per source IP: a second connection of the same workstation doesn't get the first one's events (no supported app does that); (2) no hold: an event Tor sends right after its reply can reach `event_cb()` before the address is recorded and is then dropped for its owner; with the shipped profiles that can only be `CREATED` (passed by 40_onionshare only), which no app waits for; (3) a plain set per connection instead of the last 1000 lookups (only addresses Tor accepted get in, and the set ends with the connection); (4) the tree changes, so the end-to-end proof is run again.

## Maintainers' preference (evidence)

- `make-helper-overrides.bsh`: "## Keep fork delta small." README: "Please discuss before doing significant development work. This is a fork of Tails' onion-grater."
- Whonix deltas in `usr/lib/onion-grater` are short and marked for Tails resyncs ("Whonix-specific ... Keep on resync with Tails", `get_client_request()` and the `TAKEOWNERSHIP` branch, commit 9d78f0b by Aaron Rainbolt).
- The file's own pattern for "only this client's events" is per session (`client_streams`, `is_my_stream()`, "dropped restricted stream event").
- Choice: C.

## What leaves the PR

Regex anchoring, `DEL_ONION`, `DisableNetwork` and the merger fixes become tracker notes (non-security, or not demonstrated); the `onions/current` rewriter and the filter specificity are dropped. Issue #15 lists all four items and claims a workstation can list other workstations' onions; an issue-edit narrows it to the `HS_DESC` problem so "Fixes #15" stays true.

## Decision after council round 1 (GPT 6.3 Astra chose C, revised; answers in round-1/RESPONSES.md)

C, with these changes. The owner of a service gets only its upload events (`CREATED`, `UPLOAD`, `UPLOADED`, `FAILED`); a lookup's events (`REQUESTED`, `RECEIVED`, `FAILED`, content) go only to a client that looked it up; `FAILED` is both, because tor reports a failed upload and a failed lookup the same way. A service ID leaves the set when tor answers `250` to that client's `DEL_ONION`, and lookups are the last 1000 of the connection (a class constant next to `MAX_LINESIZE`). The recorder reads tor's raw reply and then calls the rule's own response rewriter, so OnionShare's `PrivateKey` redaction stays. No hold: tor sends `RECEIVED`/`FAILED` only from HSDir responses and `CREATED`/`UPLOAD`/`UPLOADED` only from its periodic service event or the upload response, so the only event written together with a reply is `REQUESTED`, which no shipped profile passes (tor <version> `hs_client.c:429`, `mainloop.c:2258`, `dirclient.c:2825-2842`). Whonix's own files back the small change: `make-helper-overrides.bsh`, `README.md`, the deltas in `usr/lib/onion-grater` marked "Keep on resync with Tails", and its per-session `client_streams`/`is_my_stream()`.

## Tests

One commit (no in-repo tests to split). CI's dist-ai suites on `master` and on the branch. Three arms with the earlier lanes' harness (real onion-grater, mock Tor, two source addresses) and end to end on a real Whonix 18 gateway with two workstations: stock `master`, the fix, the fix reverted; must keep working: B's own `UPLOAD`/`UPLOADED`/`RECEIVED`/`FAILED`, stem's `await_publication` (OnionShare), `--complain`, browsing from both workstations, the default profile.

## Title (16 Dec, answer to the pre-judge's hold)

The live title, "Group regex anchors, isolate opt-in profiles, fix merger [sec:mid]", names three changes, and two of them (regex anchors, the merger) leave the PR in this revision. The revision must set a new title, so the item gets a `title_file`.

Options:

A. The commit subject plus the tag: "Restrict HS_DESC events to the client's onions and lookups [sec:mid]" (67 characters). It says what the change does, matches the one commit and the body's lead, and follows the repository's merged PR titles, which are short imperative phrases ("Fix Bisq 2 onion-grater profile", "Create 40_haveno.yml", "Add boostrap pattern for Bisq").

B. A symptom title: "Stop workstations seeing each other's onion services [sec:mid]". It is clearer to a newcomer, but it differs from the commit subject, and the onion-grater maintainers know `HS_DESC`.

C. Keep the live title. Rejected, because it describes code this revision no longer has.

Choice: A. For a one-commit PR the title is the commit subject plus the tag (`qubes-description-quality` D2.1 and check 11). Its imperative form matches the repository's merged PR titles above, and the pre-judge asks for this title. The `[sec:mid]` tag stays as the SEC-KIND judge set it; the security grounds are unchanged. The title goes through one cut-only prose round and `style-check` (with `--title` on the body) before the item is updated.
