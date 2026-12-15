# QubesOS/qubes-issues#11378 (judge JQ7-QIfix, 12 Dec)
- First two lines claimed whitespace/newline injection (never tested; qrexec restricts arg chars) and "restrictive umask" 0600 (actually the dom0 default via qrexec-daemon umask(0077)). Both wrong/understated, so the summary was rewritten around the tested cases (+, *, empty service) and the real-dom0 0600 user:user.
- Visible "Corrected 12 Dec" paragraph retracts the spaces/newlines claim and the umask framing.
- Old visible block showed main failing for a missing /run/qubes/policy.d (not the bug); replaced by the real token-check failure (DID NOT RAISE + "u2f.Authenticate+injected ... argument allowed"), the PolicySyntaxError line, and the live stock/PR stat lines. One fold: the 52-line live run (qube names shortened). Container logs behind the proof link.
- Untested scope kept: bad tokens not run on the live dom0's own policy; needs a non-default policy rule. Pointer to PR #262's scratch-dir + case.
- 6 headings kept, AI line last. No comments, no maintainer quotes.
