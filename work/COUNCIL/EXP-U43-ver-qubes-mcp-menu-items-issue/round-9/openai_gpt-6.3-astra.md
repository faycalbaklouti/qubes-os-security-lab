BLOCKING: none

NON-BLOCKING:
- W1/W9, W7: “the interface qube” and “In dom0 it runs as the dom0 user” | Keep both. The glossary distinguishes interface qubes from dom0 and explicitly retires “GUI domain”. The second sentence limits the account claim to dom0. ([doc.qubes-os.org](https://doc.qubes-os.org/en/latest/user/reference/glossary.html))
- S3, proof page: “The script made both test PNGs files of that user.” | Replace with “The dom0 user owned both test PNGs.” This states the relevant permission fact directly.
- T7, prototype and KSM wording | Keep both revisions. The index describes the combined build without identifying every change. The KSM clause records the environment without suggesting a performance measurement. See `proof-index.md`, “What ran” and “Where it ran”.
- Title, opening and `[sec:low]` | Keep the demonstrated effect and its limits. The [project's stated rule](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48) supports the security classification. The priority reflects the limited effect. See `SECURITY-WRITING.md` §§2–4.
- Evidence, links and omissions | Keep one visible example, the three folded runs, the source references and the separate proof page. Keep the distinction between tested behaviour and the untested second feature. The combined prototype does not establish an independently tested fix. See `ISSUES.md` §§4, 7–8 and D2.6.
- Disclosure and publication checks | Keep the required model line despite the S6 warning (`PRS.md` §7, D6.12). Follow `POSTING.md` §§1 and 7 for the permanent proof link and the related PR's status before posting.

CHOICE: Validate both menu features rather than remove them. This preserves the existing capability while enforcing the project's stated boundary. Keep the direct question because the prototype's stricter filename policy is a separate compatibility decision. The repository explicitly [allows both features](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/services.py#L45-L48); its maintainer's preference between the proposed remedies remains unconfirmed.

VERDICT: ready after the non-blocking changes
