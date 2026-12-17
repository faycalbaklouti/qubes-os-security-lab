1. Upstream fwupd’s Qubes wrapper can accept forged firmware metadata from the UpdateVM. The proposed fix brings upstream the signature check that Qubes already ships downstream.

2. Users of the upstream 2.1.x wrapper can have dom0 trust metadata supplied by a compromised UpdateVM. The harness also demonstrated staging an attacker-chosen firmware image for Heads, but nothing was flashed. The downstream Qubes package already has the check.

3. Dom0 uses OpenSSL to verify the detached PKCS#7 signature against the LVFS CA over the exact metadata file it intends to trust.

4. A successful `jcat-tool verify` doesn't establish that the signature covers that particular file. Even checking for a successful PKCS#7 verification message would be insufficient. OpenSSL checks the signature against the intended file directly.

5. I'd check whether the fix works with supported OpenSSL versions, whether the RPM dependency is sufficient, and what happens if LVFS changes the signature ordering. I'd also ask why the opening table says both commands pass with LVFS metadata when the detailed results require `--ignore-postquantum`. Does the unsigned metadata test exercise OpenSSL rejection or stop earlier because the signature file is missing?

6. I would have skimmed or skipped these sentences:

   - “The full package list and host settings are in `logs/00-environment.txt`.”
   - “The logs rename the throwaway qube to `test-updatevm` and the scratch directory to `/root/scratch`.”
   - “All six restored files passed `sha256sum -c`.”
   - “`rpm -V fwupd-qubes-dom0` was clean and the preference was back to its default, as the end of `logs/03-installed-files-runs.txt` shows.”
   - “Hash prefixes: `95ec51ef2abfc2ee` (forged), `399224bc744ca7b2` (LVFS-signed).”
   - “The tags run from 2.1.1 to 2.1.10, with no 2.1.4 tag.”
   - “`logs/` holds the runs above in order, the wait added to `main`, and the hashes of the LVFS files.”
   - “`scripts/` holds the stand-in server, the UpdateVM case switch, the dom0 case builder, the harness, the installed-files runner, the drivers and the unit-test runner.”
   - “`patches/` holds the two commits as `git format-patch` files.”
   - “Models used: original finding on 12 Dec 2026 by an earlier run of our audit, model not recorded; test preparation for the reproduction by Gemini 4 Neon and Gemini 4 Carbon; live reproduction by Claude Opus 5.5; verification of the finding by Gemini 4 Neon; plan, patch, tests, lab runs, this page and the PR text by Claude Opus 5.5; review of the plan, both patch rounds, the final tree and the PR text by GPT 6.3 Astra; correction of this line and of the PR's disclosure sentence by Claude Opus 5.5, reviewed by GPT 6.3 Astra.”

7. Yes. I'd want to distinguish what was demonstrated on an installed system from what required the harness, and confirm that legitimate LVFS metadata still works. This README already exposes that information directly; I don't see a collapsed “Testing and verification” section here.
