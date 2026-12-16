1. This adds a UDP counterpart to `qvm-connect-tcp`. A qube without a net qube can use a UDP proxy in another qube, with dom0 policy controlling which target ports it can reach.

2. A user wants access to just a proxy's UDP port from a qube without a net qube. The existing TCP tool doesn't cover UDP.

3. `qvm-connect-udp` forwards datagrams from a local listener through one qrexec connection to a UDP port on the target's loopback interface. It keeps senders separate so replies reach the right client, limits concurrent senders and expires idle entries.

4. Taking the destination port from the service argument lets dom0 enforce policy per port. Separate source ports distinguish senders. The receive buffer checks reduce packet loss when qrexec delivers bursts. The reason for sharing one qrexec connection isn't stated.

5. I'd check whether the default deny rule must ship before the agent package, given the wildcard allow on stock 4.3. I'd also check whether a slow receiver can stall unrelated senders, how late replies are handled after an entry expires, and what justifies the `sock_diag` complexity.

6. I skimmed:
   - “The limit is 256 concurrent senders by default (up to 4096 with `--max-senders`).”
   - “Entries expire after 60 s of inactivity.”
   - “Both Rust programs build offline from distribution crates; Arch fetches the versions in `archlinux/Cargo.lock`.”
   - “RPM, Debian and Arch packages include a man page.”
   - “Written with AI assistance: a user asked for the feature, AI models wrote the code and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.”

7. Yes. I'd want to see whether the tests cover policy denial, simultaneous senders and a receiver that stops reading. I'd particularly want to see how much packet loss the buffer checks prevent compared with forwarding without them.
