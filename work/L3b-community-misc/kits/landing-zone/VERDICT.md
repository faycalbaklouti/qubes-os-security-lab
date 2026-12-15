# TrenchBoot/landing-zone: PCR18 extended with &tag instead of the MBI (patch 18)

Recommendation: DO_NOT_SEND a PR ("do not open PR: real-name DCO"). Issue #78 already describes the one-character fix; nothing more to post. `[low priority]` tag: already set.

## Facts
- Upstream `https://github.com/TrenchBoot/landing-zone`, `master` `60bba229ae5dd12f29d205e02197313139d8ae3f` (2021-09-15). No commits since 2021; open PRs from 2021 never merged; issue #77 (2022) says the project is redirected to secure-kernel-loader.
- Bug still present: `main.c:485` `extend_pcr(tpm, &tag, mbi_len, 18, "Measured MBI into PCR18");`.
- Successor `TrenchBoot/secure-kernel-loader` (`1cc0a75`, depth-1 clone) does not have this call; its `&entry_offset` extend at `main.c:294` hashes the value on purpose (size `sizeof(entry_offset)`). Not affected.
- Sign-off: 100 of the last 100 commits carry `Signed-off-by:`; every PR (#72-#76) too. No CONTRIBUTING, no DCO bot. We cannot sign with a real name, so no PR.
- Not shipped by Qubes (advisory 65 row 6: "unmaintained and not shipped by Qubes").

## Threat model
Measurement of the wrong buffer means kernel command lines are not measured into PCR18 by this unmaintained loader. Boot-integrity weakness in an unmaintained project, no Qubes user affected.

## Verification
Earlier lane (`master-completion-20261211/sub-f3-dasharo-trenchboot-trousers/logs/landing-zone-mbi-{pre,post}.log`): built `lz_header.bin` with the upstream Makefile plus a harness check. Not repeated: upstream unchanged since.
