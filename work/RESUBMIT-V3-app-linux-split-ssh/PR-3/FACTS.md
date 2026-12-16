# FACTS: QubesOS/qubes-app-linux-split-ssh#3 (revision of 16 Dec 2026)

Fact list for the PR body (qubes-description-quality D1.1), written by Claude Opus 5.5 from the final diff (tree `e519a7d4912ea96868ddf7c09f0b683fe887975f`, commits `cc44824fef4d` and `541cc52ebb4a` on `main` `b7082e9c22cf`) and this lane's lab logs. Each fact has a place: V visible, T the bold Testing and verification fold, F a plain trace fold, P proof page only, X leave out. Write the body from scratch; nothing of the old body is kept.

## Title

`Read .ssh-add-option whenever it exists [sec:mid]` (the fix commit's subject plus the tag that the cross-family kind review confirmed for this PR and for QubesOS/qubes-issues#11396).

## Facts

1. Symptom (V, first sentence, no file, function or variable names). In a Fedora-based vault, the split-ssh agent service loads every key without the options in its option file. A key meant to ask for confirmation, to work for one host only, or to expire after a while gets none of these limits. The service loads the keys every time it starts, which is at every vault boot when the agent is started at boot (the Ansible role's boot hook, or the lines `split-ssh enroll` adds to rc.local).
2. Security grounds (V, right after the symptom). Attacker: a compromised client qube that the user's qrexec policy allows to use the vault's agent (`qubes.SshAgent+<agent>`); it controls only its own qube and sends sign requests through the forwarded socket. Boundary: the per-key limits the vault's agent enforces (confirmation `-c`, destination `-h`, lifetime `-t`); the private key never leaves the vault, and these limits are what keeps a compromised client from using it freely. Precondition: qubes-split-ssh (opt-in package) with option files in a Fedora-based vault; SELinux enforcing is Fedora's default. What was shown: RESULT-S (to be filled from the scenario log).
3. Second case (V, one sentence). On every template, `split-ssh add` and `split-ssh reload` also load a key without its options when the option file exists but can't be read (for example mode 000, or a dangling link), and say nothing. DemiMarie asked on the PR for that to be an error: "Can you treat “file exists but cannot be read” as an error?"
4. Cause (V, one or two sentences). Both scripts check the option file with the shell's `-r` test before reading it. The service's script is installed in `/usr/lib/split-ssh/` with the label `lib_t`, so systemd runs it as `init_t`; the Fedora policy lets `init_t` see files in `~/.ssh` (`ssh_home_t`) but not read them, so the test is false and the options are skipped. `cat`, started from the script, runs as `unconfined_service_t` and can read them.
5. The change (V, behaviour terms). Both places now only test that the file exists (`-L` or `-e`) and let the existing `cat` read it. A missing file still means no options. `-L` also counts a link the shell can't follow, which `-e` alone reports as missing. If the file exists but can't be read, `cat` prints the file and the reason, and `set -e` stops the script before the key is loaded.
6. Behaviour change beyond the fix (V, one or two sentences). An unreadable option file now stops the agent service; its unit is set to restart it after 5 seconds (`Restart=on-failure`, `RestartSec=5`, unchanged), so that agent offers no keys until the file is fixed. `split-ssh reload` clears the agent first (`ssh-add -D`), so after such a failure the agent holds only the keys loaded before the bad one.
7. Design (V only if short). Two one-line changes, one in each of the two places that read the option file; the two scripts share no code, so there is no common helper to put it in. Fails closed through the existing `cat` under `set -eu`, the repository's idiom for a file that must be readable. No code comment; the commit message explains it.
8. What stays out (V, one sentence). The SELinux labelling of the helper scripts is unchanged; DemiMarie called the issue "both an SELinux labeling bug and an error-handling bug". Moving the scripts or adding a file context is a separate change (it changes paths the Ansible collection's tests check), asked about in the reply. So the PR is `Related to`, not `Fixes`.
9. Tests (V, one sentence; details T). The second commit adds three integration tests to `TC_00_Direct`: the service enforces `-c` (the agent refuses to sign), `split-ssh reload` fails on a mode-000 option file and on a dangling link, and the service fails on a dangling option link and loads the key again once the link is removed. The first commit changes only the two scripts.
10. Verification (T: three to five plain sentences; F: decisive lines only; P: everything). RESULT-T (to be filled from the lab logs).
11. Limits (T, one sentence each; P the rest). RESULT-L.
12. Issue line (V, last before the disclosure). `Related to QubesOS/qubes-issues#11396`.
13. Disclosure (the lane adds it after the prose step, not the writer). One sentence: `Written with AI assistance: ...`.

## Proof link

`PROOF_URL` (the publisher replaces it with the tracker permalink of `proof-for-publish/QubesOS__qubes-app-linux-split-ssh__3-r3/README.md`).

## Never in the text

Lab or host names, lab qube names (vault and client are the roles), lane or council names, KSM (not a timing test), the openQA stub change and the aborted runs (proof page only), the history of this PR, numbers from the 12 Dec or 15 Dec runs.
