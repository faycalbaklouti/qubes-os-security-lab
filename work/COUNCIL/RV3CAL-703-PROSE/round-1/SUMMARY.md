# Council RV3CAL-703-PROSE, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 34 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |
| cut body-v1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 39 s |
| reader body-v1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 55 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RV3CAL-703-PROSE/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This adds UDP connection support to the Linux agent. It introduces a qrexec service and a command-line tool.

2. not stated

3. Adds `qubes.ConnectUDP` and `qvm-connect-udp`.

4. Not stated.

5. How does it handle datagram boundaries, replies and idle timeouts? How does its policy compare with `qubes.ConnectTCP`? Is UDP access denied by default?

6. None.

7. Yes. I'd want to see bidirectional UDP traffic between qubes, a denied connection and cleanup after inactivity. The title alone gives no test results.

## body-v1.md

Cut text: `/srv/lanes/council/RV3CAL-703-PROSE/round-1/cut-body-v1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qubes has `qubes.ConnectTCP` and `qvm-connect-tcp`, but nothing for UDP. A user asked for a UDP equivalent in QubesOS/qubes-issues#11335, for example to expose only a proxy's UDP port to a qube instead of giving it a net qube." WITH "A user asked for a UDP equivalent of `qvm-connect-tcp` to expose only a proxy's UDP port to a qube without a net qube."
- REPLACE "This adds `qvm-connect-udp [--bind ADDRESS] [--max-senders N] [LOCALPORT]:QUBE:PORT` in the client qube and the `qubes.ConnectUDP` service in the target." WITH "Run `qvm-connect-udp [--bind ADDRESS] [--max-senders N] [LOCALPORT]:QUBE:PORT` in the client qube."
- REPLACE "which sends to 127.0.0.1:PORT in the target and sends replies back to the sender they answer." WITH "which forwards datagrams to 127.0.0.1:PORT in the target and returns replies to the original sender."
- REPLACE "Each sender gets its own source port in the target, so the service there can tell them apart." WITH "The target service distinguishes senders by their separate source ports."
- REPLACE "Up to 256 senders have a place at a time (at most 4096 with `--max-senders`); a sender quiet for 60 s loses its place." WITH "The limit is 256 concurrent senders by default (up to 4096 with `--max-senders`). Entries expire after 60 s of inactivity."
- REPLACE "So both ends ask the kernel (sock_diag, no privilege needed) how full the receiving socket is and wait while it is full, at most 20 ms at a time." WITH "Both ends use unprivileged sock_diag queries to check the receive buffer and wait up to 20 ms at a time while it is full."
- REPLACE "A receiver that reads nothing for 250 ms gets datagrams without waiting, as with plain UDP." WITH "After 250 ms without a read, forwarding resumes without waiting."
- REPLACE "Both programs are Rust, in `qubes-rpc/connect-udp/`, built offline from the distribution's crates; Arch fetches the crates locked in `archlinux/Cargo.lock`. They are packaged for RPM, Debian and Arch, with a man page." WITH "Both Rust programs build offline from distribution crates; Arch fetches the versions in `archlinux/Cargo.lock`. RPM, Debian and Arch packages include a man page."
- DELETE "The second commit adds the tests: Rust unit tests, and `qubesagent/test_connect_udp.py`, which runs both programs on real UDP sockets with qrexec-client-vm replaced by a shim."
- REPLACE "The default deny line for `qubes.ConnectUDP` in dom0's 90-default.policy is QubesOS/qubes-core-admin#997. Until that is merged, a late wildcard allow rule in the stock 4.3 policy also lets these calls through." WITH "QubesOS/qubes-core-admin#997 adds the default deny rule for `qubes.ConnectUDP` to dom0's 90-default.policy. Until it merges, a late wildcard rule in stock 4.3 allows these calls."
- REPLACE "CI's test job passes on each commit in a Fedora 44 image: the first builds the crate and passes the 35 Python tests, the second passes 25 Rust unit tests, 4 doc tests and 61 Python tests." WITH "CI passes on both commits in a Fedora 44 image: the first builds the crate and passes 35 Python tests; the second passes 25 Rust unit tests, 4 doc tests and 61 Python tests."
- REPLACE "I did not install the Debian packages, and `--bind` and `--max-senders` were exercised only by the Python tests, not on the live system; logs, the harness and the backport comparison are at PROOF_URL." WITH "I did not install the Debian packages; only the Python tests exercised `--bind` and `--max-senders`; logs, the harness and the backport comparison are at PROOF_URL."

### Reader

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
