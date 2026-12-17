1. Two companion PRs fix network switching for running HVMs that use only an emulated NIC. The author asks whether this PR should temporarily reject those switches until both fixes land.

2. Users who switch a running HVM with only an emulated NIC to another net qube silently keep sending traffic through the old one.

3. This PR rejects the switch with an error. The companion PRs make libxl reconnect both network interfaces together and teach the Linux stubdomain to update its bridge after boot.

4. Rejecting the switch gives users an explicit error until the underlying fixes are available. Once both land, the refusal is unnecessary.

5. Can we ship both companion fixes together on the affected releases? If we need the interim refusal, I'd want Ben's integration tests and an explanation of how a rejected switch leaves the configured and actual net qubes consistent.

6. “Written with AI assistance (patches and test scripts by Claude Fable 5.1, reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).”

7. No. There's no “Testing and verification” section to open. The reply already gives the before-and-after packet counts and regression results for the companion fixes, but I'd still want evidence for the refusal itself.
