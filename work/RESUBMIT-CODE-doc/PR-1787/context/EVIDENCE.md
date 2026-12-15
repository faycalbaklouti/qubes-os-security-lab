# Evidence for the plan: QubesOS/qubes-doc#1787

Collected 14 Dec 2026 by the lane RESUBMIT-CODE-doc. Each line says where it comes from.

## The PR as it is (read anonymously, 13:50 UTC)

- https://github.com/QubesOS/qubes-doc/pull/1787, "Firewall: limit the qubes.ConnectTCP examples to port 444 [sec:low]", open, head `fb42d7b38ba70d4f84b9d0c5f9e79048d8737ec6`, base main `43dfee9c459220c6460312505deecd9e7cc1e681`, one commit, +4/-2 in `user/security-in-qubes/firewall.rst`, mergeable, 0 reviews, 0 comments, no labels.
- The page on main: example 1 line 217, example 2 line 251, example 3 line 271, example 4 line 311: https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/security-in-qubes/firewall.rst#L204-L315
- Open PRs in QubesOS/qubes-doc that mention ConnectTCP (anonymous search, 14:10 UTC): only #1787.

## Who wrote the lines of the head

- Lane EXP-U28 (recorded as Fable 5.2; its transcript is not on this host), patch `0001-firewall-limit-the-qubes.ConnectTCP-examples-to-the-.patch`: the two `+444` lines and "The ``+444`` argument limits the rule to port ``444``. With ``*`` instead, ``untrusted`` could connect to every TCP port of ``mytcp-service``, including services that only listen on ``localhost`` there."
- `EXP-U28-DOC-GEMINI-REVIEW/VERDICT.md` section 1 proposes the second sentence as it now stands on the head ("... could connect to every TCP port listening on ``localhost`` in ``mytcp-service``."). That lane's transcript on aws2 has 23 assistant messages, all from `ai-gateway gemini/gemini-4-neon`.
- The judge session JQ-EXP-U28-DOC (`anthropic/claude-opus-5-5`) committed it: "Took the second-family review's more precise sentence for the page" (`JUDGE-QUEUE/done/EXP-U28-qubes-doc-connecttcp-single-port.md`).

## The shipped default policy

qubes-core-admin main `54618967645f712a6cab3f412b29584d8a2a75d1`, `qubes-rpc-policy/90-default.policy` lines 17-22 (https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes-rpc-policy/90-default.policy#L17-L22):

```
# WARNING: The qubes.ConnectTCP service is dangerous and allows any
# qube to access any other qube TCP port. It should be restricted
# only to restricted qubes. This is why the default policy is 'deny'

# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
qubes.ConnectTCP        *           @anyvm          @anyvm      deny
```

qubes-core-agent-linux main `573c5c057134b6966c2d507e671d7f55dfbd5e1b`, `qubes-rpc/Makefile` line 103: `qubes.ConnectTCP` is a link to `/dev/tcp/127.0.0.1`, so the service argument is the port on the target qube's localhost.

## The page's history

- Commit `86502a390601aaedaae82918aec489847456a2eb` (deeplow, 29 Sep 2022, "Adapt to new policy format") turned the old per-service files into lines of one policy file. Examples 1 and 2 had lived in `/etc/qubes-rpc/policy/qubes.ConnectTCP` (no argument in the file name, so every port) and became `qubes.ConnectTCP * ...`. Example 3 had lived in `/etc/qubes-rpc/policy/qubes.ConnectTCP+445`, which took precedence over the general file, and became a `+445` line. In one file the first matching line wins, so a `+445` line added below example 1's `*` line never matches.
- So the examples opened every port from the start, while the section has always been titled "Opening a single TCP port" and begins "In the case where a specific TCP port needs to be exposed".

## What was shown before (the PR's proof, bare-metal Qubes OS 4.3.2)

https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c27db46c60a208137c954699a2ad5b4ec312f7f6/proofs/QubesOS__qubes-doc__connecttcp-single-port/README.md : with example 1's or 2's `*` line a service on port 8443, named in no policy line, answered `untrusted`; with `+444` the call was refused (`denied by policy /etc/qubes/policy.d/90-default.policy:22`); example 3's port 445 reached `mytcp-service-bis` only with the change; examples 1 to 4 worked with the change. The policy lines tested there are the ones option B keeps.

## Reviewers of qubes-doc on extra text (from `STYLE-PROSE-DOCS-SEC/data/qubes-doc-review-comments.jsonl`)

- parulin on qubes-doc#1676: "Same here, only the first sentence is relevant."
- unman on qubes-doc#1676: "Generally we prefer not to duplicate material available elsewhere."
- maiska on qubes-doc#1714 (about a rule in the style guide): "A little explanation can go a long way."
- Style guide, "Admonitions, messages, and warnings": "**Alerts should generally be used somewhat sparingly**, so as not to cause alert fatigue".

## Since round 1 (14 Dec, 14:30-15:15 UTC)

- New head: commit `48fbd3f566f626999c93f422d47e3e05accb792a`, tree `a21020259af9b1281331ed85d577d952d69df073`, parent `43dfee9c`; `git diff --shortstat 43dfee9c`: 1 file changed, 2 insertions(+), 2 deletions(-). The diff against the PR head `fb42d7b3` removes the two added sentences and one of two blank lines the head had added, so the lines after example 1's code block are main's again.
- Read the Docs' two commands in a `python:3.13` container (Python 3.13.18, Sphinx 8.1.3): main `43dfee9c` (tree `1e5be77f`) and the new head each exit 0 with 0 warning or error lines and 205 HTML pages (`proof-for-publish/.../logs/sphinx-build.txt`; raw logs in the lane's `logs/ci-build*.txt`).
- sphinx-lint 1.1.0 on `firewall.rst`: "No problems found" on main and on the head.
- The three policy lines read back from the built `firewall.html` of the head: `+444`, `+444`, `+445`.
- `r4.3` (`02199679`): `user/security-in-qubes/firewall.rst` is the same blob as on main (`7db65f79`), and `git apply --check` of the patch succeeds there.
- Live run on Qubes OS 4.3.2, bare metal, under the test host's lock, 15:04:59-15:06:42 UTC: `proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port/logs/connecttcp.txt` (the page's qube names mapped in; mapping in that folder's README). Two earlier runs of the same script (14:32 and 15:01 UTC, without the lock) gave the same answers and policy decisions; during the second another test swapped a dom0 package, so only the locked run is published.
- `developer/services/qrexec.rst` line 195 on main: "The argument is specified in the second column of the policy line, as +ARGUMENT. If the policy uses “*” as an argument, then it will match any argument (including no argument). As rules are processed in order, any lines with a specific argument below the line with the wildcard argument will be ignored."
