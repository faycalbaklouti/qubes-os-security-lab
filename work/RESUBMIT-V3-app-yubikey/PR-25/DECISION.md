# PR-25 decision: keep the code, new body

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T05:55Z
guide read: qubes-app-yubikey 2026-12-16T05:55Z (references/repos/qubes-app-yubikey.md)

PR: QubesOS/qubes-app-yubikey#25, head `yk-auth-refuse-unusable-key` 429312ef25010e092ad0ba5ae96047b1c69873f3, base `main` da8f9e368261 (still upstream main on 16 Dec, `git ls-remote`). One commit, 4 added lines in `bin/yk-auth`, tree 3e48ad9fe616c628a8219cf43c0a499038790912. No comments, no reviews, no labels (snapshot taken 2026-12-16T05:11:57Z). Already signed by the judge (`%G?` = E here: key not in this keyring).

## Who wrote the code

Claude Opus 5.5, session K1a-sub (ses_d95900172ffeSdqiebyM0cr8uA, OpenCode store 9-12 Dec), per RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB, evidence kind transcript, model_ids anthropic/claude-opus-5-5: 4). A Claude model, so the code may be kept without a rewrite.

## Owner note (C1.2)

1. Owner: `bin/yk-auth`, the only program in the PAM step; the YubiKey branch computes `correct_response` and the NitroKey3 branch computes `hmac`, then each compares with what the USB qube printed.
2. Existing helper: none. The script has no validation helper. The key is parsed by openssl (`hexkey:`), and for NitroKey3 first by `base32 -d`. A secret that decodes only partly still gives a key sys-usb doesn't know, so that isn't a fail open. Only an empty digest is.
3. Siblings: the two branches are the only entry points; each gets one guard right after its own expected value is computed.
4. Places this patch changes: those two spots.

Duplication (C3.7): guard on the computed expected value: 0 places on base, 2 on head, one per branch. They check different values (an HMAC-SHA1 response, and the length of an HMAC-SHA256 hex string before digits are taken from it), so no single place can do both without restructuring the script.

## Why keep

- It is the smallest change that stops the fail open: the guide's section 8 says an empty response, an empty hash or an unreadable config must never lead to `exit 0`.
- shellcheck 0.9.0 is clean on main and on the head (`logs/shellcheck.txt`), which is what CI runs.
- `style-check --kind shape`: 0 failures, 0 warnings (`logs/style-shape.txt`).
- The repository has no unit tests and no fixtures (guide: "Test: none; by hand in dom0"), so there is no test commit to split off (C4.7 n/a).
- The published proof's patch gives the PR's exact tree: `git am` of `patch/0001-...patch` on `origin/main` da8f9e3 yields tree 3e48ad9fe616c628a8219cf43c0a499038790912, the same as head 429312e. The proof README names the commit `f4dd1e1`: the same tree, committed again for the PR as 429312e.
- Commit message: style-check WARN `prefix` (12% of subjects here have one). Kept: the maintainer's own subjects use `rpm:` and `ci:`, and rewording would mean a new unsigned commit and a force push with nothing gained for the reader.

## No new end-to-end run

Code and tree are unchanged, and the 12 Dec proof ran on that exact patch: shipped 1.3.1-1.fc41 against an RPM built from the patch, on real Qubes OS 4.3.2 hardware. It still holds: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c8e9380799b9b9636e563e3f0e7e6114e2964d9e/proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md

## Kind

`[bug:mid]` kept. The missing ground is the precondition: the fail open needs a key file that dom0's administrator left unfinished or mistyped, and nothing outside dom0 can write it. In that state the YubiKey path needs no token at all. On the NitroKey3 path a compromised sys-usb can print `00000000`, but only while dom0 holds an unusable secret. A set `login-pass` is still required in both cases. Independent verdicts: SEC-KIND-SWEEP-20261214 (GPT 6.3 Astra, Gemini 4 Neon fallback) and SEC-KIND-XFAM (Claude Opus 5.5) both say "stays bug". Priority stays as judged when the PR was opened.

## Examples for prose_writer

Maintainer-written merged bodies in this repository are empty or one line (fepitre's build and CI PRs). So the examples are marmarek's open #24 (the only maintainer-written fix description) and the two merged bug-fix bodies by outside contributors, #16 (illikainen) and #14 (dramshackle).

## Not changed, noted

#23 (qtc-de, user report) and marmarek's #24 deal with a different fail open, the renamed password file. They are not a duplicate of #25 and not touched here.
