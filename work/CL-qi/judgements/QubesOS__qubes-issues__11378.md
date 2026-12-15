# qubes-issues#11378 (policy.RegisterArgument)
- The "before" fold looked like proof, but the test fails on main with AccessDenied on /run/qubes/policy.d (container lacks it), before any token validation; pylint fold was 10 KB of git clone output.
- Applied: plain statement of what the logs do and do not show, verbatim AccessDenied line, post-fix pass, links instead of folds. Claim unchanged; evidence for main behaviour now labelled code reading.
- Follow-up for the owning lane: re-run the new test on main with /run/qubes/policy.d present to get a real before-fix failure.
