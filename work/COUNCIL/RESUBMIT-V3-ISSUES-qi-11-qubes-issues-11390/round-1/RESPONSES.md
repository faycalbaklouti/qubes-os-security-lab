# Responses, round 1 (plan), qubes-issues#11390

BLOCKING
1. Hardening rationale conflates signing with reading host files. Accepted. The categorical sentence goes. The body states only what was shown: the signed file carries the checksum and size of a file outside the build directory, and no security impact was shown. The kind stays bug:low (SEC-KIND-SWEEP-20261214 kept it); the item's notes say this.
2. Reproduction incomplete. Accepted. The steps are now five commands against the stock script, run as written on 16 Dec (proof-for-publish/QubesOS__qubes-issues__11390-steps/run.log): a buildinfo with the name `../outside.txt`, `update-rpmbuildinfo`, then the signed checksum compared with `sha256sum`. No placeholders except the reader's own key id.

NON-BLOCKING
- Title: accepted in part: `qubes-builderv2 signs checksums of files outside the build directory [bug:low]`.
- Lead with the consequence: accepted.
- Release vs test environment: accepted; one clause says the steps ran outside Qubes OS (a shell host and the CI container).
- Expected as observation, not policy: accepted ("signing refuses a name outside the build directory" is framed as the fix in the PR; Expected says the file outside isn't hashed).
- One fold, one decisive line set: accepted; the fold quotes the run of these steps. The symlink and missing-file cases stay in the PR record.
- Links: cause permalink, PR, proof: accepted.
- Disclosure: Accepted in substance: the disclosure is one sentence without a semicolon.
- "Human minor reports": accepted, citation changed to human bug reports.
