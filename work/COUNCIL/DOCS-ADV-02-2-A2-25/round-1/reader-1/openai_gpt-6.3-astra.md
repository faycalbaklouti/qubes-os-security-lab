1. The advisory describes how a compromised update qube can override the user's choice of template repository while still supplying a validly signed package. It also collects smaller bugs across Qubes components, explains their impact and records which fixes went upstream.

2. Users who select stable templates can receive signed testing or community templates instead, even when the GUI shows the stable repository. Other affected users include those who explicitly allow U2F PIN operations, who can lose access to their security key, and those whose qubes lose qrexec after an oversized call. The backup race was reproduced in a harness, but its effect on a completed restore is unknown.

3. The proposed `qvm-template` patch makes dom0 determine which repositories are enabled and reject disabled or unknown repositories. The advisory also links fixes for other findings, retracts the claim that an earlier patch fixed the backup race, and corrects which qube loses qrexec.

4. Dom0 knows which repositories the user enabled. The update qube is untrusted, and a valid signature alone doesn't establish that the user selected the package's distribution channel.

5. I'd check whether stable and testing repositories share a signing key. If they do, what prevents the update qube from naming an enabled repository while supplying a testing package signed with that same key? I'd also ask for a live install test covering both the CLI and GUI. The mocked test leaves that central question open.

6. I would have skimmed these sentences:

   - “These bugs are worth fixing because several silently override user choices.”
   - “An independent review downgraded this to LOW, as defence in depth.”
   - “Rated MEDIUM in this narrow context.”
   - “This weakens schema filtering and breaks functionality.”
   - “An independent review downgraded the third-pass report to LOW and folded it into that item.”
   - “Rated LOW and outside the Qubes threat model.”
   - “This only denies service.”
   - “The review rated it MEDIUM race hardening, not at the QSB bar (`qsb_worthy: false`).”

7. There is no “Testing and verification” fold in the rendered text. I'd open one for the template finding because I'd want to see exactly what the mocked test establishes about repository selection and signature verification.
