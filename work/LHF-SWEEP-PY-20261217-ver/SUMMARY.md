# LHF-SWEEP-PY-20261217-ver: verification of the Python sweep leads

This lane verifies the three leads of the Python static-analysis sweep LHF-SWEEP-PY-20261217. Gemini 4 Neon was the finder. The verification ran on Claude models from another family; the model record is at the end.

All three leads are real defects in current upstream code. None of them is a demonstrated security issue under the threat model that applies, so nothing goes to a PR, issue or mail, and there are no judge-queue items. Each lead gets a tracker note in `tracker-notes/`. The two with lab evidence also get a proof folder in `proof-for-publish/`.

| finding | verdict | evidence tier | kind:priority | where it should go | proof folder |
|---|---|---|---|---|---|
| openqa-tests-qubesos `api/gitlab_api.py:492`: the `openQArun` comment check never rejects anything, so on the `PR_LABEL` path 13 pipeline variables reach the GitLab trigger unchecked | downgraded: defect confirmed, no security impact demonstrated. Duplicate of tracker patch 03 (same fix, written earlier, not sent) | lab harness of the real module at upstream HEAD, before and after patch 03 (`raw/openqa-comment-validation.log`); not run against the production server | `bug:low` | tracker only: correct patch 03's note (`tracker-notes/openqa-comment-validation.md`) | `proof-for-publish/QubesOS__openqa-tests-qubesos__comment-validation/` |
| qubes-continuous-integration `scripts/start-openqa-repo`: `params.txt` is built with `echo` and no JSON escaping | downgraded: defect confirmed, hardening only | lab run of the real script with stubbed `curl` and `jq` (`raw/start-openqa-repo-params-json.log`) | `bug:low` | tracker only (same note) | same folder as above |
| maqp/tfc `install/requirements*.txt`: pinned urllib3 2.6.3, cryptography 46.0.6, certifi 2026.2.25 and idna 3.11 have advisories | downgraded: dependency hygiene. Only the urllib3 streaming advisories are reachable, and they only cost memory on the Relay, which TFC's own design treats as untrusted. Duplicate of the open dependabot PRs maqp/tfc#134, #135 and #138, and of the tfc lead in LHF-SWEEP-SH-RUST-20261217 | pip-audit rerun plus source read of the call sites (`raw/tfc-pip-audit.log`, `raw/s11.sh.out`, `raw/s15.tfc-reachability.out`); not reproduced | `bug:low` | tracker only (`tracker-notes/tfc-pinned-dependencies.md`); nothing to send, the upstream PRs already exist | none, raw logs only |
| Kicksecure/systemcheck `usr/libexec/systemcheck/canary-download`: the 10000-byte limit is checked only after the whole response is in memory | downgraded: defect confirmed, availability only | lab run of the real script against a local server (`raw/systemcheck-canary-size-limit.log`); not run in a live `sys-whonix` | `bug:low` | tracker only (`tracker-notes/systemcheck-canary-download-size-limit.md`) | `proof-for-publish/Kicksecure__systemcheck__canary-download-size-limit/` |
| Finder coverage: 4 dismissed rows in dom0-facing code (`qubes-receive-updates`, qrexec policy daemon, backup XML parsing, `qubes.VMExec`) | finder's triage holds | source read at the current clones (`raw/s9.sh.out`) | - | - | - |

## 1. openQA trigger API: comment validation (openqa-tests-qubesos)

**What the code does.** `run_test_pr()` checks the whole comment with `re.match(r"[a-zA-Z0-9_,= -]*", comment_body)`. The comment above the check says it is there "to avoid command injection". The pattern matches an empty string at the start of any text, so the check passes for every comment. When the comment sets `PR_LABEL`, only `PR_LABEL` gets its own anchored check. The other 13 allowed variables (`WHONIX_REPO`, `TEST_TEMPLATES`, `DEFAULT_TEMPLATE` and the rest of `allowlist_params`) go to the GitLab pipeline trigger as written. Without `PR_LABEL`, `VERSION`, `TEST`, `MACHINE` and `FLAVOR` have their own anchored checks, so that path is fine. Upstream main is b80457c (16 Dec 2026) and still has the line.

**What was shown (lab, real module, network stubbed).** Excerpt from `raw/openqa-comment-validation.log`:

```
### 2. webhook harness, upstream HEAD, USER_ALLOWLIST unset (default)
config user_allowlist: None
200 'done'  user=lab-outside-user comment='openQArun PR_LABEL=lab-test WHONIX_REPO=a;b'
    forwarded to GitLab trigger: {'variables[WHONIX_REPO]': 'a;b', 'variables[PR_LABEL]': 'lab-test'}
### 3. webhook harness, upstream HEAD + tracker patch 03, USER_ALLOWLIST unset
400 'invalid parameters format'  user=lab-outside-user comment='openQArun PR_LABEL=lab-test WHONIX_REPO=a;b'
    forwarded to GitLab trigger: nothing
### 4. webhook harness, upstream HEAD, USER_ALLOWLIST=lab-trusted-member
200 'comment of this user ignored'  user=lab-outside-user comment='openQArun PR_LABEL=lab-test WHONIX_REPO=a;b'
```

With patch 03, ordinary values (`fedora-42`, `6.12.40`, `VERSION=4.3`) still pass.

**Why it isn't a security finding.** Who can reach this code depends on the server's `USER_ALLOWLIST`. It defaults to unset, and then every GitHub user's comment is processed. The production value isn't in any public repository, and nobody has said it on PR QubesOS/openqa-tests-qubesos#70, which has the same precondition and no reply yet (`raw/github-dup-search.json`). With an allow-list, only listed members reach this path, and they choose test settings by design. Without one, the effect lands on the project's test infrastructure and not on a Qubes user's system. The lab shows only that the values get through. It doesn't show what they do downstream, and that wasn't tested, so no security claim meets the bar. The non-constant-time HMAC comparison on line 228 is hardening; patch 03 already changes it to `hmac.compare_digest`.

**Duplicates.** Tracker patch 03 (`patches/verified/final-completion-20261212/03-openqa-tests-qubesos-comment-validation.diff`, "Tracker only, not sent") is the same fix. Its note says "only allow-listed Qubes members can trigger it". The code doesn't guarantee that, so the tracker note asks to replace the sentence with the real precondition. No issue or PR by anyone else covers the line: the open PRs in the repository are #56, #64, #66 and ours, #70, and a qubes-issues search found nothing.

**Second defect on the same path (qubes-continuous-integration 47b178b8, upstream HEAD).** `scripts/start-openqa-repo` writes `params.txt` with `echo` and no escaping. A value with a double quote makes the file invalid JSON: `json.decoder.JSONDecodeError: Expecting ',' delimiter: line 2 column 32` (`raw/start-openqa-repo-params-json.log`). With patch 03 a comment can no longer carry a quote. Otherwise these variables are set only in the GitLab project, which takes project access. This is hardening behind the same precondition, so it stays in the tracker note.

**Recommendation.** Keep it in the tracker. Re-judge both defects if a maintainer says the production server runs without `USER_ALLOWLIST`.

## 2. maqp/tfc pinned dependencies

**Reproduced:** `pip-audit` on `install/requirements.txt` and `install/requirements-relay.txt` (tfc ab76f2d8, last commit 21 Jul 2026) lists the same advisories as the finder (`raw/tfc-pip-audit.log`). It also lists werkzeug 3.1.8 and setuptools 82.0.1, which the finder triaged correctly as Windows-only or macOS-only (`raw/s12.sh.out`).

**Reachable:** only the urllib3 streaming advisories (CVE-2026-44432, fixed in 2.7.0; CVE-2026-97688 and CVE-2026-97689, fixed in 2.8.0). The Relay fetches from contacts' onion services with `stream=True` and `iter_content(chunk_size=64 KiB)` (`src/relay/client/get_files.py:51,94`, `get_messages.py:68`). A contact who controls their own onion service could make the Relay use far more memory than the chunk size suggests. That costs availability and nothing else, on the Relay or Networked Computer. TFC's README says that computer "is operated under the assumption it can be compromised", and the same holds for the Relay qube in TFC's Qubes configuration. No qube boundary is crossed.

**Not reachable (source read):**

- cryptography CVE-2026-39892 needs non-contiguous buffers, but TFC passes `bytes`.
- CVE-2026-69247, CVE-2026-69248 and CVE-2026-69249 are in PKCS#7 decryption and X.509 verification. TFC imports only `x448`, `ed25519` and `padding` from cryptography.
- GHSA-537c-gmf6-5ccf covers the OpenSSL issues of 9 June 2026, which are in PKCS#7 and CMS, QUIC, OCSP stapling, ASN.1 parsing, PKCS#12, CMP, DHX, AES-SIV and AES-OCB. TFC loads only raw X448 and Ed25519 keys (no DER or PEM loading) and uses no TLS.
- certifi doesn't matter, because the Relay speaks plain HTTP to `.onion` addresses through a `socks5h` proxy.
- idna doesn't matter, because the host names are ASCII onion addresses.
- urllib3 CVE-2026-44431 and CVE-2026-97687 need auth headers or an HTTPS proxy, and TFC uses neither (`raw/s15.tfc-reachability.out`).

**Duplicates:** dependabot already has the bumps open upstream: maqp/tfc#134 (urllib3 2.7.0, since 11 May), #135 (idna 3.15) and #138 (cryptography 48.0.1). urllib3 2.8.0 isn't proposed yet. The sibling sweep LHF-SWEEP-SH-RUST-20261217 filed the same lead (`leads/maqp-tfc-pinned-requirements-cves.md`) and has no verifier lane, so this verdict covers both.

## 3. Kicksecure/systemcheck canary-download

**What the code does (53be64f2, upstream HEAD):** `requests.get(url, proxies=proxies)` has no `stream=True`, no `timeout` and no `allow_redirects=False`, so `requests` reads the whole response before `len(data.content) > 10000` is checked.

**What was shown (lab, real script, local HTTP server, SOCKS proxy argument dropped because the lab has no Tor):** peak memory grows with the response, so the limit doesn't bound memory (`raw/systemcheck-canary-size-limit.log`):

```
== body 4000 bytes: exit 1, peak RSS 28 MiB
== body 50000000 bytes: exit 9, peak RSS 123 MiB
    data_content_length too large: 50000000
== body 200000000 bytes: exit 9, peak RSS 411 MiB
    data_content_length too large: 200000000
```

The 4000-byte run exits 1 only because the lab has no `/var/lib/canary`.

**Why it isn't a security finding:** the URL is a dedicated Whonix onion service (`canary` lines 83-89), so only whoever holds that onion service's key can answer. The body is then checked against the project's signify key. The process runs as user `canary` under `timeout 180`, once an hour, on Whonix-Gateway and Kicksecure, and it has an AppArmor profile. The worst case is memory pressure in `sys-whonix` until the timeout or the kernel's OOM killer ends the download. That is availability only, and confidentiality and integrity are untouched. It is the same class as advisory 34's sdwdate item, which got the `stream=True, allow_redirects=False, timeout=...` fix in the tracker.

**Duplicates:** none upstream. Kicksecure/systemcheck#3 and #4 (closed, April 2026) changed `canary-download` but not the size limit (`raw/systemcheck-prior-prs.json`). Our own systemcheck items, #7 and #8, are about sudoers rules.

## 4. Coverage spot-check

I read four rows that the finder dismissed in dom0-facing code, at the current clones (`raw/s9.sh.out`):

- `qubes-receive-updates` uses `chmod 0o775` with group `qubes` on the update cache, and `TemporaryDirectory(dir='/var/tmp')` creates a random 0700 directory. dom0 has no untrusted local users.
- `qrexec_policy_daemon.py` sets 0660 on its sockets.
- Backup restore parses `qubes.xml` with `lxml.etree.parse`. `xml.parsers.expat` is imported only to catch its exception, and the parsing itself was covered by an earlier lane.
- `qubes.VMExec` executes the decoded command by design, under qrexec policy.

All four dismissals hold.

## Model record

| step | model |
|---|---|
| finding (sweep, triage, leads) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`), per the finder's SUMMARY |
| verifier intake: brief, finder files, rules, first duplicate searches (`raw/s4`-`s8`) | Claude Opus 5.5 and Claude Fable 5.1. Five attempts were declined by provider safety filters; one declined attempt ran on GPT 6.3 Astra (3 messages, read-only, nothing kept) |
| verification, lab harnesses, duplicate checks, verdicts, this summary, tracker notes, proof READMEs | Claude Fable 5.1 (`anthropic/claude-fable-5-1`, refusal-fallback retry 3) |

Message counts in the lane transcript (`out.jsonl`, counted during the final attempt): 63 Opus 5.5, 21 Fable 5.1 (two routes), 3 GPT 6.3 Astra (`raw/s14.model-mix.out`). The finder and verifier are from different families (Gemini and Claude).

## Style check

`style-check --kind issue` was run on the two proof READMEs and the three tracker notes (`raw/style-check-round1.txt`, `round2`, `final`). The final round has no FAIL. One WARN remains, in both openQA texts: the first sentence names `openQArun`. That is the comment command maintainers type, so it stays. This summary is an internal lane note and wasn't checked.

## Queue items

None. No finding is a demonstrated security issue, and non-security submissions are on hold (decision of 14 Dec). The tracker notes in `tracker-notes/` and the proof folders in `proof-for-publish/` are for the orchestrator or the docs lane to fold into the tracker.

## Lab and hygiene

Everything ran in this lane's directory on the aws lab host (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM off; no timing or memory-sharing claim). No VM was started. The harnesses stub every network call. In the CI script run, `curl` was a stub and nothing was sent to `openqa.qubes-os.org`. At the end I removed the Python venv, the patched copy and the 697 MB openqa-tests-qubesos clone (b80457c, recorded in the logs). The harness scripts and the two copied upstream scripts stay in `lab/` as part of the evidence.
