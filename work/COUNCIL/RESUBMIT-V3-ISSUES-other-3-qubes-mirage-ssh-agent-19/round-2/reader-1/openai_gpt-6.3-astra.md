1. The SSH agent rejects the service command that Qubes OS 4.1 and later sends from client qubes. The report also covers two input handling problems: oversized messages can exhaust memory, and short commands can raise an exception.

2. Users running `ssh-add` in a client qube cannot add keys. Calls from dom0 using the old command format still work. The report demonstrates memory exhaustion with that format and an exception on a short command, but doesn't say who can trigger either in practice.

3. PR #20 makes adding Ed25519 and RSA keys work, rejects oversized messages before reading their payload, and returns `Wrong prefix` for short commands.

4. The hardcoded prefix no longer matches the command Qubes sends. Checking the message length before reading the payload prevents excessive allocation. The choice of size limit is not stated.

5. I'd check whether both command formats still work, which service arguments are accepted, and whether the size limit accommodates legitimate SSH-agent messages. I'd also check that the agent can serve another client after rejecting malformed input.

6. “The check is at [unikernel.ml#L18-L21](https://github.com/reynir/qubes-mirage-ssh-agent/blob/2ea4df8832ca93370d51ca3850411a7ce1d581e3/unikernel.ml#L18-L21), unchanged on current master.”

   “Written with AI assistance: AI models found the bugs by code reading, built both unikernels, ran the bare-metal test and wrote this text, and nobody re-ran the test by hand.”

7. There is no section titled “Testing and verification.” I'd open “Client and agent console, master and #20” to compare the actual failures and responses, particularly for the memory exhaustion case.
