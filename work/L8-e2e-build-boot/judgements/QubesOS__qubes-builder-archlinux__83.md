# Clarity judgement: QubesOS/qubes-builder-archlinux#83

SIMPLIFIED (planned body): the lead, mechanism and Change bullets were already clear and are unchanged. Two decisive verbatim lines (stock: leaked_secret_keys=1 leaked_rev_certs=1; patched: 0/0, mode 0, +i) now sit above the fold, and the 150-word E2E sentence is a short paragraph.

The planned body set the old "Verified with full R4.3 template builds" bullet next to the container E2E paragraph without saying which run was which. The Verification section now says the E2E run used the real scripts in a privileged CI container, and the full template build checks are a separate earlier verification. Turned the one-item bullet list into prose. Mentioned the 2nd 00_prepare.sh on the +i bootstrap (rc=0 in the trace).

Kept: f077e5e root cause, the key fingerprint, versions, record link, companion PR, Related-to line, both folds verbatim, the AI line.

Final body: QubesOS__qubes-builder-archlinux__83.final-body.md (not PATCHed by this reviewer).
