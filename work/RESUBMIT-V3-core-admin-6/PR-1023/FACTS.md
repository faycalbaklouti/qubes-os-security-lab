# QubesOS/qubes-core-admin#1023: facts for the PR text

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6) on 16 Dec 2026 from the final branch, the published
proof page of 14 Dec (same tree) and this lane's unit runs. Proof:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af7cdf61766d6fbc1475618f462f57786aaf787e/proofs/QubesOS__qubes-core-admin__1023/README.md

## The change

- Symptom: any running qube can keep qubesd busy for many seconds with one request, and make
  qubes.xml grow. The request is qubes.FeaturesRequest; sentence 1 should name no code. Other callers wait meanwhile: qvm-ls in dom0 waited up to 21.7 s in the lab.
- Who: any running qube; the default policy allows qubes.FeaturesRequest from every qube. The qube first
  writes thousands of entries under /features-request/ in its own QubesDB.
- Cause: qubesd reads each requested feature with its own QubesDB call inside its event loop. An extension
  then sets every requested supported-rpc.* feature whose value is 1, and qubesd saves them in qubes.xml.
- Fix: a request with more than 1024 features is refused (ProtocolError "Too many features requested")
  before any value is read. One self.enforce() right after the key list, as the handler already does for its
  value check; 7 lines in qubes/api/misc.py.
- Why 1024: the four templates counted request 70 to 83 features. One check where the list enters bounds both
  the reads and what is stored.
- Limit: a request with exactly 1024 features still takes about a second, and a qube can repeat it.
- Commits: the fix, then "tests: check the qubes.FeaturesRequest entry limit" (test_004: one over the limit,
  refused, no value read; test_005: at the limit, accepted).
- release4.3 has the problem, but the commit doesn't apply there as it is.
- Kind: denial of service only, so [bug:low].

## Verification (for the Testing and verification fold; every number is on the proof page)

- 14 Dec 2026, Qubes OS 4.3.2 in a nested KVM lab (KSM on in the outer host, off in dom0, so times show the
  order of magnitude): stock qubes-core-dom0 4.3.53, a build of unmodified main d6f47cb4, a build of this tree
  (misc.py sha256 bb512bf8), stock again. Requests sent by the normal user of an app qube.
- 20,000 features: stock 22.5 s with the longest qvm-ls 21.7 s and qubes.xml 1.19 MB larger; unmodified main
  16.7 s, qvm-ls 16.2 s, 1.19 MB; with the change refused in 0.5 s, qvm-ls at most 0.14 s, nothing stored;
  stock again 21.0 s.
- 1025 features: refused, none stored, with the change; accepted elsewhere. 1024 features: accepted in all
  runs (1.3 s with the change).
- Normal use: the qube's own post-install scripts (70 features, 42 supported-rpc.*) store 42 in all runs.
- A refused request ends with exit code 2 in the qube, and qubesd logs ProtocolError('Too many features
  requested').
- Unit: the 23 tests of qubes/tests/api_misc.py pass; with the check removed only the over-limit test fails;
  with <= turned into < only the at-limit test fails (on the page). This lane checked the split commits again
  (X: lane record only).
- Not covered: real hardware in this run, a template sending its request during a package upgrade, a dom0 with
  the rest of 4.4.

## References

- No qubes-issues ticket.

## Disclosure facts (the sentence is added by the lane)

An AI model found the bug during the audit; Claude Fable 5.2 wrote the fix and the tests, Claude Opus 5.5 split
them into two commits; an AI model ran the test on a Qubes OS 4.3.2 lab and the unit runs.
