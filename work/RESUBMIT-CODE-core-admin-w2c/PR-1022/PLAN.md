# Plan: QubesOS/qubes-core-admin#1022 (features-request sent on admin.Events)

## Problem

`admin.Events` forwards the internal `features-request` event. Its `untrusted_features` argument is
the whole dict a qube wrote under `/features-request/` in its QubesDB, sent as one field. 24 values
of 3000 bytes make that field larger than the 64 KiB that qubesadmin's `EventsDispatcher` reads per
field, and the resulting `LimitOverrunError` ends `qvm-start-daemon` and other qubesadmin event
listeners. The default policy lets every qube call `qubes.FeaturesRequest`.

The open PR is one commit: 1 non-test line (`"features-request"` added to the internal-event tuple
in `QubesMgmtEventsDispatcher.vm_handler`) and a 12-line test. No review yet. The commit carries a
`Co-authored-by: sisyphus-dev-ai` trailer, which we no longer add.

## Options

A. Keep the code. Replace the commit only to drop the trailer. Same tree as the current head
   (6b71803c).
B. Fix the client instead: make qubesadmin's `EventsDispatcher` survive an oversized field (a larger
   limit or a reconnect).
C. Keep sending the event but without its `untrusted_features` argument.

## Trade-offs

- `vm_handler` is the one function that decides what `admin.Events` sends, and it already filters
  internal events (`admin-permission:`, `device-get:`, `device-list:`, `device-list-attached:`,
  `domain-is-fully-usable`). A adds one name to that list.
- Only extensions inside qubesd handle `features-request` (core_features, supported_features,
  services, windows, and the whonix and kicksecure add-ons). A grep over the 204 audited
  repositories finds no client that subscribes to it over `admin.Events`, so A removes nothing a
  client uses.
- B leaves data that a qube controls in every listener's stream and needs a change in another
  repository; a client-side reconnect is a separate hardening, kept in our tracker.
- C keeps an event nobody consumes and adds a special case.

## Maintainers' preference (evidence)

- The existing filter in `vm_handler` (`qubes/api/admin.py:70-81`) is the precedent: internal events
  are dropped by name there.
- Filtering what `admin.Events` exposes is how fepitre fixed a leak in
  https://github.com/QubesOS/qubes-core-admin/pull/915 ("Filter them like admin.Events and
  admin.vm.List").

## Choice

A: keep the tree, same commit message without the trailer.

## Outcome of round 1 and choice (14 Dec, 15:50 UTC)

Three valid critiques (Gemini 4 Neon, Opus 5.5, Gemini 4 Carbon; GPT 6.3 gave no verdict), five
blocking points, all answered in round-1/RESPONSES.md.

Choice: A with a rewritten commit message. Tree 6b71803c unchanged. The evidence for the design is
Marek's 354aa14c ("api/admin: don't send internal events in admin.Events"), not #915.
## Outcome of round 2 (14 Dec, 19:35 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), three blocking points, all on the commit
message and all answered in round-2/RESPONSES.md. The message no longer says "every other client";
it names `qvm-start-daemon`, says who builds the dict, and says that the listener's reconnect loop
doesn't catch the error. Code, test and tree (6b71803c) are unchanged.
