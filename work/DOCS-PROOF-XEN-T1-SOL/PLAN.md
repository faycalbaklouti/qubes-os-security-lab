# XenStore reliability proof

The recorded failure stopped the C XenStore daemon after a request by a client with privileged access to its local dom0 socket. The evidence is for that trusted path on one unmodified release image; it does not demonstrate a guest crossing an isolation boundary.

## Options

1. Add a standalone proof with a short scope statement, a test-results section, and one linked plain-text excerpt. Fold the build fingerprints and decisive console output. This keeps the failure and limits visible while making exact evidence available.
2. Put all evidence in one README. That would keep everything in one file, but it would make the narrow result harder to find on a phone and leave no separate plain-text copy for checking the quoted lines.
3. Add a row to the tracker front page. That would make the finding easier to find from the index, but it would change an unrelated page and give this privileged-only observation more prominence than its scope warrants.

Choose option 1. The tracker guide separates evidence from security ranking and requires plain-language scope. Xen's `AGENTS.md` §5.1 classifies a defect that requires the trusted control domain as an ordinary bug. State that distinction without making claims about untested guest paths.

## Facts and boundaries

- The source reports three CLI runs on fresh boots and one additional run using the client library. The normal-use control passed. The recorded faults were segmentation faults, not assertions. The unit still showed `active (exited)` after the daemon disappeared.
- Quote only the normal-use control and outcome evidence from the original logs. Do not include fault-triggering commands, request arguments, socket paths, payloads, or private lab identifiers. Preserve the selected lines byte for byte.
- Record the version, release image checksum, Xen tag and packaging revision as distinct items. Do not infer a Xen source commit from a binary build ID or the packaging revision.
- Report KSM `0` for both host and dom0. Report only the tests already run. There is no fix or post-fix test in this proof.
- Keep `README.md` and `observed-output.txt` in `proofs/xenproject__xen__xenstored-domid-any-socket/`.
- Link to Xen's `AGENTS.md` §5.1. State the exact tested build visibly and fold the longer fingerprints. State that no alternate implementation, bare-metal host, or Qubes OS installation was tested in these runs.
- Include a folded per-step model table and a final disclosure that names the writer, proof reviewer, and lab verifier. Confirm both critic passes actually used the stated reviewer before handing off.
- Render both files on desktop and phone in light and dark. Inspect the captures, including open folds. Run `render_md.py --check`, `style-check --kind issue`, `git check-ignore`, and the evidence and scrub checks. Review and hand off the exact diff. No upstream post or direct push.
