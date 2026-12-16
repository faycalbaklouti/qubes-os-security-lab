# qubes-air policy: no Admin API or policy API call for the Qubes Air qubes

dom0 allows no call to its Admin API or its policy API from the four main qubes of Qubes Air, and asks for none. This holds with the policy files of [slchris/qubes-air](https://github.com/slchris/qubes-air) at `0fc61e9`, v0.2.3, and of [slchris/qubes-salt-config](https://github.com/slchris/qubes-salt-config) at `08470ce`, in all three policy variants below.

| Name in summary.txt | Role |
|---|---|
| `work` | the calling qube |
| `sys-relay-pve` | the relay |
| `mgmt-air` | the qube that runs the Qubes Air console |
| `vault-cloud` | the credential vault |

| Variant | Policy files |
|---|---|
| `qubes_air_30_sshproxy_stock` | qubes-air's `30-qubes-air.policy` as shipped |
| `qubes_air_25_grpc_stock` | the same, plus the policy that qubes-salt-config renders for the gRPC transport |
| `qubes_air_patched_no_direct_proxy` | both, without the rules that allow direct calls to the transport services on the relay |

[summary.txt](summary.txt) also lists, for each variant, the Qubes Air services that these qubes may call, marked `allow`, or may call after a prompt, marked `ask`. The direct calls to the transport services on the relay show up as `allow` in the first two variants and are gone in the third. In those service names, `remote-dev1` and `remote-secret2` are the RemoteVM names that the evaluation passed in the argument of a direct call. A rule with `*` as its argument matches any name. [The proof folder of the two advisories](../slchris__qubes-air__direct-transport-calls/README.md) covers those calls.

## How it was made

The first pass evaluated the policy offline with qrexec's policy parser, on a nested Qubes OS 4.3.2 test machine. KSM was on at its host. An offline evaluation doesn't depend on memory or timing, so KSM can't change it. For every service, source qube and target qube, the tool recorded the calls that the policy doesn't deny. No qube was started and no call was made, so this shows policy decisions only.

That output also lists the other qubes of the shared test machine, so this folder doesn't copy it. This repository's copy of the lab working files, in the `work` folder, has it as `policy-matrix-results.json`. [summarize.py](summarize.py) reads it and prints only service names and the kinds of decision. Run on that file, it prints [summary.txt](summary.txt) exactly.

Models used: policy analysis by Gemini 4 Neon, code of the summary script and text by Claude Opus 5.5.

Written with AI assistance.
