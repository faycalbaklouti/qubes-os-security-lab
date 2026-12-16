Client qubes lose UDP replies that arrive through the tunnel as IPv4 fragments.  `ingest_public` ignores the reassembled packet returned by `Fragments.process` and passes each raw fragment separately to NAT. Pass the reassembled packet to `Nat.of_ipv4`, as `add_vif` does, and update the reproducible build hash.

[collapsed: Testing and verification]

[collapsed: Before: main]

[collapsed: After: with the fix, plus normal use]

[collapsed: Build and hash check]

Fixes #24

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the bare-metal test and the build, and no step was checked by hand.
