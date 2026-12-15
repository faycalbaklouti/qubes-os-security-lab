# Internal scope notes for PR 704

Source observations on 573c5c05, outside issue 11321. No live impact established.

1. `prepare_rules()` skips a DNS rule with a port range that does not
   normalize to `53`. `is_blocked()` evaluates the range and checks port
   53 separately. A range containing 53 can therefore produce different
   decisions. Confirm which combinations the rule writer permits first.
2. With no explicit protocol, `prepare_rules()` generates TCP and UDP
   port matches. `is_blocked()` checks the port without the same protocol
   restriction. Confirm what other protocols the installed packages report
   with a destination port before drawing conclusions.

Neither observation justifies a claim of general equivalence with nft.
No separate submission is proposed.
