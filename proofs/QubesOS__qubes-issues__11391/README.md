# qubes-issues#11391: the ISO template cache accepted template RPMs without a valid Qubes signature

An attacker who can alter downloads in transit, or who controls a mirror, could put template RPMs without a valid Qubes signature into the ISO build cache of qubes-builderv2 ([QubesOS/qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391)). This needs the `cache.templates` setting. The real installer Makefile target `iso-templates-cache` ran against a local repository in Fedora 41 and 44 containers. It cached an unsigned template RPM and one signed with an unrelated key, although the repository file had `gpgcheck=1`. There was no full ISO build. The issue reasons that a signed ISO built from that cache would likely contain such RPMs.

As of 18 December 2026 this is fixed upstream. The maintainers labelled the issue `security` and `P: major`. Frédéric Pierret wrote the fix, commit [`4a983213`](https://github.com/QubesOS/qubes-builderv2/commit/4a98321301e86c958e155f8b0daad25266f5ae34) ("installer: verify templates cache signatures"), and marmarek merged it through QubesOS/qubes-builderv2#275 on 16 December 2026. Its message says "Supersedes QubesOS/qubes-builderv2#273" and "Closes QubesOS/qubes-issues#11391", and the issue was closed as completed the same day. Our pull request, [QubesOS/qubes-builderv2#273](https://github.com/QubesOS/qubes-builderv2/pull/273), was closed without merging, and its own run is in [its record](../QubesOS__qubes-builderv2__273/README.md). This page tested two earlier versions of the fix, not the merged commit.

## Result

The second run, `verify-v2-fc41.log`, has the most cases. The Fedora 44 run gave the same results.

| RPM | Before | v1 | v2 |
|---|---|---|---|
| (a) | cached | rejected | rejected |
| (b) | cached | rejected | rejected |
| (c1) | cached | rejected | rejected |
| (c2) | cached | cached | rejected |
| (d) | cached | cached | cached |

The cases:

- (a) an unsigned template RPM
- (b) a signed template RPM with a tampered payload
- (c1) a template RPM signed with an unrelated key
- (c2) a template RPM signed with a key that the builder imports for the Fedora repository
- (d) two templates with valid signatures, one from the templates key and one from the community templates key

Rejected means the target fails with make exit code 2 and stops the build. The downloaded file can stay in the cache directory, as the first run shows.

The first run, `prefix.log` and `postfix.log`, covers the unsigned case and an unrelated key. Before the fix, the target exits 0 and caches the unsigned RPM:

```text
--- [unsigned] make exit=0 ; cached files:
    qubes-template-fake-4.3.0-4.3.0-1.noarch.rpm
RESULT[unsigned]: ACCEPTED into ISO template cache
```

With the fix, the failed signature check makes the target fail and stops the build. The downloaded RPM is still listed in the cache directory:

```text
    /work/builder/repository/templates/qubes-template-fake-4.3.0-4.3.0-1.noarch.rpm: digests SIGNATURES NOT OK
    make: *** [Makefile:152: iso-templates-cache] Error 1
--- [unsigned] make exit=2 ; cached files:
    qubes-template-fake-4.3.0-4.3.0-1.noarch.rpm
RESULT[unsigned]: REJECTED
```

## Files

The files are unchanged copies from the test run. Only lab host names, addresses and instance IDs would have been replaced.

- [`prefix.log`](prefix.log), 3931 bytes, and [`prefix-fc44.log`](prefix-fc44.log), 3738 bytes: the first run before the fix, Fedora 41 and 44
- [`postfix.log`](postfix.log), 4266 bytes, and [`postfix-fc44.log`](postfix-fc44.log), 4135 bytes: the same with the fix
- [`verify-v2-fc41.log`](verify-v2-fc41.log), 3209 bytes, and [`verify-v2-fc44.log`](verify-v2-fc44.log), 3209 bytes: the second run, before the fix and with v1 and v2

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.

<!-- models: QubesOS/qubes-issues#11391 -->
## Models used for each step of QubesOS/qubes-issues#11391

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (no entry in RESUBMIT-ATTRIB/attribution.json or DEEP-ATTRIB) |
| verification | unknown for the original container runs (attribution.json has no entry) |
| review | earlier review: unknown; this rework: GPT 6.3 Astra (this lane's council: round 1 plan critic, rounds 2-4 cuts and readers) |
| text | earlier text: unknown; this rework: Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), cuts by GPT 6.3 Astra, restorations by Claude Opus 5.5; round 4: one restoration by Claude Opus 5.5 ('I reproduced this ... where', the 'what was shown' ground) |
| kind judgement | [sec:high]: Claude Opus 5.5 (SEC-KIND-XFAM, confirmed [sec:high]) matching the maintainers' labels security and P: major; orchestrator decision 2026-12-16T04:26Z |
<!-- /models: QubesOS/qubes-issues#11391 -->
