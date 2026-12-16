# Fact sheet for an optional withdrawal comment on Whonix/anon-gw-anonymizer-config#11

Use only if the orchestrator decides to close #11 (and #10). Text to be written by prose_writer.py --kind reply, then one council.py --kind reply round; end with `Written with AI assistance: ...`.

- Audience: Patrick Schleizer (adrelanos), maintainer. Nobody has replied on #11 or #10.
- Opening (decision first): "I'm withdrawing this because it doesn't tighten filtering for Whonix-Workstation." Issue #10 is closed as not planned, with one cross-reference to this PR.
- Why: onion-grater reads `apparmor-profiles` only for loopback clients (`FilteredControlPortProxyHandler.handle()` in `usr/lib/onion-grater`), and the default configuration starts it with `--listen-interface eth1`, so workstations are matched on `hosts`. The workstation answers were the same with and without the change. For loopback clients the wildcard would broaden the match, which isn't hardening.
- Don't mention traces, authorship history, onion-grater#16 or the 2022 revert.
- No request for action; one or two sentences are enough.
