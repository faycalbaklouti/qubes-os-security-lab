import json

E2E_COMMON = (
    "No kit has an end-to-end run yet (all evidence is harness/container; the nested-lab dom0 call "
    "timed out for the lanes and for the judge on 12 Dec). Under the 12 Dec user rule nothing with a "
    "patch goes out until the plan below has run and its proof is published; otherwise hold, or draft "
    "PR naming what is untested."
)

kits = []

kits.append({
    "kit": "L1a/i-1",
    "target": "QubesOS/qubes-app-yubikey",
    "upstream_sha": "da8f9e368261c7e34e1cfd27ac048c34ca82aaaa",
    "lane_recommendation": "SUBMIT issue+PR, [low priority]",
    "verdict": "SEND_CHANGED",
    "form": "one PR to QubesOS/qubes-app-yubikey, no separate qubes-issues ticket",
    "low_priority_tag": True,
    "tag_reason": "Needs the opt-in package plus an unset or invalid key file; no attacker can create that state. Real fail-open, low likelihood.",
    "judge_checks": [
        "Re-ran the lane test in localhost/l1a-f41 (OpenSSL 3.2.6, PAM 1.6.1, pamtester): upstream 5 mismatches (Y1-Y4, N1 granted), patched 15/15 ok.",
        "openssl dgst -sha1 -mac HMAC -macopt hexkey:K prints nothing and exits 1 for K = '', 'abc', '0xINVALIDHEX'.",
        "Upstream HEAD still da8f9e3; no duplicate in the repo or in qubes-issues (yk-auth search); only open PR is #24 (spec file).",
    ],
    "claim_accuracy": "Accurate. The texts say plainly that it needs an unfinished or mistyped setup and that login-pass is still required when set.",
    "required_changes": [
        "Send only the PR; title '[low priority] yk-auth: refuse login when the key cannot be used'. Drop the 'Fixes QubesOS/qubes-issues#<ISSUE>' line.",
        "Move a reproducer into the PR body that was actually run (the issue's screen-locker steps were never run as written): after the e2e run, give those commands and their output.",
        "Replace 'Not tested on a live dom0 or with real tokens' with the e2e result and say exactly what stood in for the token.",
        "Link the raw before/after logs in the public repo.",
        "Tracker: apply the lane's correction to advisory 41 (with login-pass set the attacker still needs that password).",
    ],
    "e2e_plan": {
        "environment": "bare-metal perf2bm dom0 (ssh perf2bm), with orchestrator approval for the dom0 package install; nested lab (ssh dom0-raw) as fallback",
        "install": "Before: 'qubes-dom0-update qubes-yubikey-dom0' (shipped 1.3.1). After: build the RPM from the patched tree (rpm_spec/qubes-yubikey-dom0.spec.in) and 'dnf install' it in dom0; do not just copy the script.",
        "setup": "Throwaway qube e2e-j1-usb as the token qube (write its name to /etc/qubes/yk-keys/vm) so sys-usb is not touched. Back up /etc/pam.d/xfce4-screensaver, add 'auth include yubikey' as first line.",
        "before_after": "Shipped comment-only yk-secret-key.hex, no token: 'xfce4-screensaver-command --lock', type a wrong password (xdotool, wrapped in timeout), 'xfce4-screensaver-command --query'. Before: unlocked. After: still locked, normal dom0 password still unlocks. Repeat with key 'abc' and with login-pass set. Also 'echo -n x | /usr/bin/yk-auth; echo $?' for a CLI transcript.",
        "regression": "Valid key + token present must still unlock, with and without login-pass; NitroKey3 HOTP path must still accept the right OTP and advance the counter.",
        "screenshots": "Not a GUI change; the lock state from --query plus the transcript is enough. A screenshot of the still-locked screen is optional.",
        "blockers": "No physical YubiKey: no stock emulator for HMAC-SHA1 challenge-response, so a ykchalresp script in e2e-j1-usb that computes the HMAC with the same key stands in (say so in the PR). NitroKey3: try the Nitrokey 3 usbip simulator with real nitropy in e2e-j1-usb; if that fails, a nitropy stand-in, named in the PR. Remove the package and restore the PAM file afterwards.",
    },
    "text_check": "Clean: leads with what breaks, no AI tells, 1,477-byte PR body, disclosure line present. Placeholders #<ISSUE>/#<PR> must go.",
})

kits.append({
    "kit": "L1a/i-4",
    "target": "QubesOS/qubes-app-linux-split-gpg (+ QubesOS/qubes-issues)",
    "upstream_sha": "7cf73390709f547cfa5065d74b3c7849183d10ae",
    "lane_recommendation": "SUBMIT issue+PR, no tag",
    "verdict": "SEND_CHANGED",
    "form": "qubes-issues ticket first (official template), linking the tested patch in the public repo; open the PR only if a maintainer asks or agrees on the sops handling",
    "low_priority_tag": True,
    "tag_reason": "Opt-in classic Split GPG; the attacker is a client that policy already lets use the secret keys; the key must already be in the vault keyring; no key disclosure shown.",
    "judge_checks": [
        "Own probe with real GnuPG 2.4.5 (Fedora 41) and 2.4.7 (Debian 13), gpg-server's argument set: after '--trusted-key FPR -k' three later plain --verify calls report TRUST_ULTIMATE; '--trusted-key FPR --verify' alone also stores it. Logs: J1-judge/logs/i-4-probe*.log.",
        "The stored trust is NOT removed by 'gpg --batch --update-trustdb', by '--check-trustdb', or by a later key import. It is removed by resetting that key's ownertrust ('echo FPR:2: | gpg --import-ownertrust') or by recreating trustdb.gpg.",
        "After poisoning, 'gpg --with-colons --list-keys' shows the key with validity u AND ownertrust u, so the tracker's self-check (validity u, ownertrust not u) prints nothing.",
        "Upstream HEAD still 7cf7339; no duplicate found (org:QubesOS trusted-key / trustdb).",
    ],
    "claim_accuracy": "Core claim is right and persistence is stronger than written. One statement is wrong: issue.md, pr.md and the commit message say the trust stays 'until the trustdb is rebuilt (gpg --update-trustdb)'. On both tested GnuPG versions --update-trustdb leaves TRUST_ULTIMATE.",
    "required_changes": [
        "Fix the persistence sentence in issue.md, pr.md and commit-msg.txt: it survives --check-trustdb and --update-trustdb and stays until the owner resets that key's ownertrust or recreates trustdb.gpg. Give only a clean-up command that was run.",
        "Issue title: '[low priority] split-gpg: ...'.",
        "Do not open the PR with the issue. The fix changes behaviour for direct 'qubes-gpg-client --trusted-key' callers and adds a 248-line test file and a Makefile target, which is a design choice for the maintainers and not a 30-second review; the account has 81 open QubesOS PRs. Say in the issue that a tested patch exists and link it.",
        "If a PR is later wanted: tests that pass on main (test_000) in commit 1, fix plus failing-before tests in commit 2; run pylint/black on the new test file.",
        "'Steps to reproduce' must be the steps run in the e2e test between real qubes (the current steps were never run as written).",
        "Tracker (not upstream): advisories/WORKAROUNDS.md split-gpg section and advisory 07-LOW say the planted trust is found by the validity/ownertrust awk check and cleared by 'gpg --batch --update-trustdb'. On GnuPG 2.4.5 and 2.4.7 both fail (check prints nothing, clean-up leaves TRUST_ULTIMATE). Correct them after re-testing; a detection idea consistent with the probes is ownertrust u in --list-keys without a ':6:' line in --export-ownertrust (not run as one command yet).",
    ],
    "e2e_plan": {
        "environment": "bare-metal perf2bm; three throwaway qubes e2e-j1-vault (no netvm), e2e-j1-a, e2e-j1-b from the default template (qubes-gpg-split is preinstalled); temporary dom0 policy file /etc/qubes/policy.d/29-e2e-j1.policy allowing qubes.Gpg from both clients to the vault, removed afterwards",
        "install": "Before: the packaged qubes-gpg-split in the template (record rpm/dpkg version). After: build the RPM/DEB from the patched tree with the project's packaging (rpm_spec / debian), install it in e2e-j1-vault and the clients (or in a cloned template e2e-j1-tpl), and confirm with rpm -q / sha256 that the installed gpg-server and wrapper are the patched ones.",
        "before_after": "Vault: own key plus an imported third-party public key, no trust set; QUBES_GPG_AUTOACCEPT set so no prompt blocks the run. client-b: 'qubes-gpg-client --status-fd 1 --verify < signed.asc' -> TRUST_UNDEFINED. client-a: 'qubes-gpg-client --trusted-key FPR -k'. client-b again: before = TRUST_ULTIMATE, after = 'Forbidden option: --trusted-key' in client-a and TRUST_UNDEFINED in client-b. Also record the clean-up that works.",
        "regression": "From a client with the patched package: sign, verify, encrypt, decrypt through qubes-gpg-client; git commit -S through qubes-gpg-client-wrapper; real sops binary encrypt + decrypt with the wrapper as gpg (the patch's main risk is breaking sops).",
        "screenshots": "None needed (command-line behaviour).",
        "blockers": "Packaging build for the template's distro (use a container of the same Fedora/Debian release); if sops is not packaged, use the upstream release binary and record its version.",
    },
    "text_check": "Issue 2,019 bytes, PR 1,516 bytes, plain prose, official six headings present, disclosure line present. Besides the wrong --update-trustdb sentence, 'Qubes OS 4.3 (qubes-gpg-split 2.0.89 ...)' should name the package version actually installed in the e2e template.",
})

kits.append({
    "kit": "L3a/rudd-o-qubes-vpn-ipv6",
    "target": "Rudd-O/qubes-vpn",
    "upstream_sha": "843fe1f29509b1fd70b570981a0af95c0d169a26",
    "lane_recommendation": "ISSUE_ONLY",
    "verdict": "DO_NOT_SEND",
    "low_priority_tag": None,
    "judge_checks": [
        "GitHub API: last push 2 Nov 2017; 8 open issues from 2016-2019 without maintainer action, including #9 'No longer working on fedora 26 template' (Jan 2018).",
        "Source: only iptables (no nft), and the up script needs OpenVPN's link_mtu variable.",
    ],
    "claim_accuracy": "The missing IPv6 handling is real by source reading and the lane's netns run. Whether the package still brings up a tunnel on a current template was not tested by anyone in this pass.",
    "not_sent_reason": "Repository untouched since Nov 2017 and its issues go unanswered, so a report reaches no maintainer; IPv6 is off by default in Qubes; no end-to-end run on a real Qubes VPN qube exists. Finding, 7-line patch and the workaround (keep IPv6 off on the VPN qube) stay in the public tracker.",
})

kits.append({
    "kit": "L3a/tasket-qubes-vpn-support-boot-window",
    "target": "tasket/Qubes-vpn-support PR #71",
    "upstream_sha": "c1012e055067bc30d37042f5d63159ebcad49624",
    "lane_recommendation": "COMMENT_ON_EXISTING (or DO_NOT_SEND)",
    "verdict": "DO_NOT_SEND",
    "low_priority_tag": None,
    "judge_checks": [
        "GitHub API: #72 (open, 2023) already says master is broken on 4.2 because of the nftables port; PR #71 (open since May 2023) is the fix; tasket's last word there is from 2023; the last five comments on #71 are users, one asking in May 2025 whether the project is still maintained.",
        "The lane's own VERDICT says the precondition (a current Qubes template without the iptables binary) was not checked.",
    ],
    "claim_accuracy": "The netns result is plausible, but the comment would state a leak for 'Qubes 4.2/4.3' whose precondition was never checked on a real template.",
    "not_sent_reason": "Symptom of the known breakage in #72, already fixed by the open community PR #71; maintainer silent since 2023, so a comment would only notify bystanders; precondition unverified and no end-to-end run. Recorded in the tracker.",
})

kits.append({
    "kit": "L3a/certainlach-nixos-qubes-getdate",
    "target": "CertainLach/nixos-qubes",
    "upstream_sha": "d50ecf2185ed5232c63845d7fe8e16395e5096d7",
    "lane_recommendation": "SUBMIT PR only",
    "verdict": "DO_NOT_SEND",
    "low_priority_tag": None,
    "judge_checks": [
        "Read the project's AGENTS.md through the API: 'Suffix your commit messages with (slop) ... also never forget Co-Authored-With: trailer with your model name.'",
        "qubes-rpc-multiplexer on origin/main passes the argument only when it is non-empty, and upstream's Python qubes.GetDate accepts len(sys.argv) 1 or 2, so the bash port's '$# -lt 1' check does reject the plain call and never selects nanoseconds.",
    ],
    "claim_accuracy": "Script behaviour is right. 'Windows qubes can't sync their clock on a NixOS dom0' was not observed on any NixOS dom0.",
    "not_sent_reason": "Confirmed: the project requires a commit trailer naming the AI model, and our rule forbids naming models, so a PR would have to break one of the two rule sets. Impact is small (whole seconds instead of nanoseconds; the Windows case is unobserved) on an experimental NixOS-dom0 setup, and there is no NixOS dom0 to run it end to end. The 2-line patch stays in the public tracker.",
})

kits.append({
    "kit": "L3b/shared-folders",
    "target": "Rudd-O/qubes-shared-folders",
    "upstream_sha": "0a2fd6075a7d278feca9c154653ee37b5f37b198",
    "lane_recommendation": "SUBMIT issue+PR, no tag",
    "verdict": "SEND_CHANGED",
    "form": "one PR that carries the reproducer; no separate issue",
    "low_priority_tag": False,
    "tag_reason": "A client gets read/write access outside its grant without a prompt; the maintainer already treats share-root escapes as security bugs (README announcement). The precondition (an outside-pointing symlink already in the share) is stated.",
    "judge_checks": [
        "Read ruddo.ConnectToFolder and contains()/valid_path() at 0a2fd60: dom0 compares os.path.abspath strings and the server runs 'qfsd 0 1 \"$requested_folder\"' on the path.",
        "Lane log qfsd-pre-vs-fix.log matches the table (Q2 outside folder exported and written, Q3/Q5 via rename, Q4 30/400; fix 0/400, normal mounts work).",
        "Upstream HEAD unchanged; nothing about symlinks in the repo's 28 issues/PRs; maintainer active (Sep 2026) and merges outside PRs.",
    ],
    "claim_accuracy": "Accurate, with the precondition stated (clients cannot create symlinks over 9P). The harness used a Python 9P client and a qrexec stand-in, which the texts say.",
    "required_changes": [
        "Fold the 4-line reproducer and the precondition sentence from issue.md into the PR body, drop 'Fixes #ISSUE', keep it under 2,200 bytes.",
        "Replace 'Not tested on a live Qubes system' with the e2e result and link the logs.",
        "Send this one before the qubes-pass PR: the same maintainer still has our ansible-qubes #22/#23 from 11 Dec unanswered.",
    ],
    "e2e_plan": {
        "environment": "nested lab dom0 (ssh dom0-raw) or perf2bm with orchestrator approval, because the dom0 half is a third-party RPM; two throwaway qubes e2e-j1-sfsrv and e2e-j1-sfcli",
        "install": "Build the RPMs from 0a2fd60 as doc/building-from-source.md describes (dom0 package for Fedora 41, qube packages for the template's Fedora release) and install them; this is how users install it. After: rebuild only the qube package from the patched tree and install it in the server qube.",
        "before_after": "In the server qube: mkdir -p ~/outside/private; echo secret > ~/outside/private/key.txt; ln -s ~/outside ~/shared/link. In the client: 'qvm-mount-folder e2e-j1-sfsrv /home/user/shared /mnt/a' and answer the dom0 prompt with allow always (real prompt, real kernel v9fs). Then 'qvm-mount-folder e2e-j1-sfsrv /home/user/shared/link/private /mnt/x && cat /mnt/x/key.txt'. Before: no prompt, prints secret. After: refused. Also the rename variant from the PR table through /mnt/a.",
        "regression": "Mount the granted folder and a real subfolder; list, read, write, unmount, remount; a second client without a grant still gets the prompt.",
        "screenshots": "One screenshot of the dom0 authorization prompt for the first mount (shows the real flow was used); the patch changes no UI.",
        "blockers": "Rust build of qfsd needs the p9 crate with Rudd-O's patches (the lane already built it); the dom0 prompt needs a click (xdotool with timeout, or a person). Remove the dom0 package and qubes afterwards.",
    },
    "text_check": "Plain and direct. Trade-off (paths through a symlink can no longer be shared) is stated up front, which is what this maintainer needs to decide.",
})

kits.append({
    "kit": "L3b/shaker-git",
    "target": "unman/shaker",
    "upstream_sha": "963a992539822518245dfb40533f909e33cac51e",
    "lane_recommendation": "SUBMIT issue+PR, no tag",
    "verdict": "SEND_CHANGED",
    "form": "one PR that carries the one-line reproducer; no separate issue",
    "low_priority_tag": False,
    "tag_reason": "The documented per-repository policy does not restrict anything: a qube allowed one repository can read and push all of them. Opt-in formula, but a real access-control failure in it.",
    "judge_checks": [
        "Read git/qubes.Git at 963a992: the repository name comes from stdin, QREXEC_SERVICE_ARGUMENT is never used; git-qrexec sends 'qubes.Git+$3'; git/README.md lines 70-78 promise 'but no other'.",
        "Lane logs: pre = clone and push into 'secret' through the 'public' grant; fix = refused, normal clone/push pass.",
        "HEAD unchanged; no duplicate in the repo's issues/PRs.",
    ],
    "claim_accuracy": "Accurate.",
    "required_changes": [
        "Put the reproducer line from issue.md into the PR body and drop 'Fixes #ISSUE'.",
        "Replace 'Not tested on a live Qubes system' with the e2e result and link the logs.",
    ],
    "e2e_plan": {
        "environment": "bare-metal perf2bm with real qrexec and dom0 policy",
        "install": "Preferred: apply the formula as shipped (git.create, git.install, git.install_client via qubesctl); it creates a qube named sys-git, so get the orchestrator's approval and delete it afterwards. Otherwise place exactly the files those states install (qubes.Git, git-qrexec, add-remote) into throwaway qubes e2e-j1-git and e2e-j1-gitc and say so. After: same with the patched qubes.Git.",
        "before_after": "Two bare repos 'public' and 'secret' in the server. dom0 policy as in the README, limited to the client: 'qubes.Git +public e2e-j1-gitc @anyvm allow target=<server>' and a deny for the rest. In the client: printf 'git-upload-pack 3 secret\\n0000' | qrexec-client-vm <server> qubes.Git+public | head -c 200. Before: ref advertisement of secret; a forced push into secret also works. After: nothing, exit 1.",
        "regression": "git clone, fetch and push of 'public' through the shipped git-qrexec remote; clone of 'secret' denied by policy, as before.",
        "screenshots": "Optional: one run with 'ask' to show the dom0 prompt naming qubes.Git+public.",
        "blockers": "None expected; remove the policy file and qubes afterwards.",
    },
    "text_check": "Short and clear. No tag in the title.",
})

kits.append({
    "kit": "L3b/shaker-gh-key",
    "target": "unman/shaker",
    "upstream_sha": "963a992539822518245dfb40533f909e33cac51e",
    "lane_recommendation": "SUBMIT PR only, [low priority]",
    "verdict": "SEND_CHANGED",
    "form": "PR only",
    "low_priority_tag": False,
    "tag_reason": "Not security, but for users of these two formulas the install simply fails today; that is an ordinary functional fix, not a low-impact one. The title already says what it is.",
    "judge_checks": [
        "gpg --show-keys on the repo's gh.asc: only 2C6106201985B60E6C7AC87323F3D4EA75716059, expired 2026-09-05.",
        "GitHub's keyring fetched now has sha256 cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd (same as the kit) and adds 7F38BBB59D064DBCB3D84D725612B36462313325; GitHub's own gh-cli.repo uses the same gpgkey URL as the patch.",
        "Own run in a Fedora 44 container with the repo files from 963a992: 'dnf install gh' fails with 'Signature verification failed ... Import of the key didn't help, wrong key'; with the kit's files it completes and /usr/bin/gh exists.",
    ],
    "claim_accuracy": "Accurate; the PR's first sentence ('Installing gh ... fails now') is now backed at dnf level, not only by rpmkeys --checksig.",
    "required_changes": [
        "Title without '[low priority]'.",
        "Add the keyring's sha256 and both fingerprints so the maintainer can check the key blob without trusting the PR.",
        "Show the dnf result (fails / Complete!) in place of the rpmkeys-only lines, then the e2e result of the real state.",
    ],
    "e2e_plan": {
        "environment": "bare-metal perf2bm; a clone of a Fedora template named e2e-j1-ghtpl (the formulas install into a template)",
        "install": "Put the formula directory from main (before) and from the patched tree (after) into dom0's salt tree and apply the real state to the clone: 'qubesctl --skip-dom0 --targets=e2e-j1-ghtpl state.apply qubes-builder.install' (and qubes-doc.install).",
        "before_after": "Before: the state fails at the gh package with the signature error. After: the state succeeds and 'gh --version' runs in the clone.",
        "regression": "The other packages of the state install as before; 'rpm -q gpg-pubkey' shows the new key next to the old one.",
        "screenshots": "None.",
        "blockers": "The state may target a fixed template name; if so, apply it to the clone with the same pillar/targets the formula expects and say what was changed. Templates reach cli.github.com through the update proxy. Delete the clone afterwards.",
    },
    "text_check": "Fine. A PR that replaces a signing key from an unknown account needs the independent check values in the text.",
})

kits.append({
    "kit": "L3b/qubes-pass",
    "target": "Rudd-O/qubes-pass",
    "upstream_sha": "528bff5e61d985011418955de5f68c18856a7e51",
    "lane_recommendation": "SUBMIT PR only, [low priority]",
    "verdict": "SEND",
    "form": "PR only, as proposed",
    "low_priority_tag": True,
    "tag_reason": "Wrong exit status in one failure path; functional, nothing crosses a qube boundary.",
    "judge_checks": [
        "Read ruddo.PassRead at 528bff5: 'cat \"$tmp\" >&2; exit $?' returns cat's status, not pass's.",
        "Lane logs: decrypt failure exits 0 before, 2 after; good entry and missing entry (8) unchanged.",
    ],
    "claim_accuracy": "Accurate and modest.",
    "required_changes": [
        "Only the e2e proof: add the real two-qube result and log links to the PR body.",
        "Repo has had no commit since Aug 2023 and one unanswered issue since 2022: expect no quick reply and do not ping.",
    ],
    "e2e_plan": {
        "environment": "bare-metal perf2bm; throwaway qubes e2e-j1-passv (vault side) and e2e-j1-passc (client)",
        "install": "Build the project's RPMs from 528bff5 and install the service package in the vault qube and the client package in the client; after: rebuild the service package from the patched tree and install it. Temporary dom0 policy for ruddo.PassRead/ruddo.PassManage between the two qubes.",
        "before_after": "Vault: pass store with one good entry and one entry encrypted to a key the vault does not have. Client: 'qvm-pass get broken; echo $?'. Before: 0 with empty output. After: non-zero.",
        "regression": "'qvm-pass list', 'qvm-pass get good' (prints the password, 0), missing entry (8), and inserting a new entry.",
        "screenshots": "None.",
        "blockers": "None expected.",
    },
    "text_check": "Good: three short paragraphs and a table.",
})

kits.append({
    "kit": "L3b/v4l2loopback",
    "target": "v4l2loopback/v4l2loopback",
    "upstream_sha": "10231486c47a264f850f148051bc23325034bcb7",
    "lane_recommendation": "SUBMIT PR only, no tag",
    "verdict": "SEND_CHANGED",
    "form": "public PR (not a confidential git.iem.at issue)",
    "low_priority_tag": False,
    "tag_reason": "A local user with access to the device can oops the kernel (demonstrated); not low for upstream. On Qubes it is same-qube only, which the tracker should keep saying.",
    "judge_checks": [
        "Read v4l2loopback.c at 1023148: vidioc_qbuf() stores buf->bytesused unchanged when pix_format_has_valid_sizeimage is false (line 1925); v4l2_loopback_read() clamps count only to bytesused (line 2503).",
        "Lane serial logs show 'usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)' and 'kernel BUG at mm/usercopy.c:102' before, bytesused 1228800 after.",
        "No duplicate (bytesused/usercopy search); PR #543 (2023) clamped only the fixed-size path. Issue #678 (uncleared frame buffers) was filed publicly on GitHub on 1 Dec and fixed the same day.",
    ],
    "claim_accuracy": "Accurate for hardened-usercopy kernels. The text is silent on kernels without it, where nothing was run.",
    "security_md_decision": "Public PR is right here. SECURITY.md asks for confidential reports, but the bug and a fix have been public in our repo since 4 December, so a confidential report would hide nothing and only delay the fix; the user's rule is public-only; and the maintainer handled the comparable #678 in public. Say so in one sentence in the PR instead of ignoring the policy.",
    "required_changes": [
        "Add one sentence: SECURITY.md asks for confidential reports; this one is already described publicly (link), so the fix comes as a normal PR.",
        "Add one sentence that the behaviour without CONFIG_HARDENED_USERCOPY (read past the frame buffer) was not tested.",
        "Replace 'The test program and serial logs are available if useful' with permalinks to poc.c and the four serial logs.",
        "Add the normal-streaming regression result (see e2e_plan); today it exists only for the older, larger patch.",
    ],
    "e2e_plan": {
        "environment": "KVM VM on AWS booting a real distro kernel; this is the real environment for a kernel module (the lane's QEMU boots of 7.0.0-1018-aws already are before/after runs of the PoC)",
        "install": "Build main and main+patch the way users do (make && make install, or dkms from the tree) against the guest kernel and modprobe the module in the guest.",
        "before_after": "Already done and logged: tests/poc for MJPEG and for the default format, one fresh boot each: kernel BUG before, read() returns 1228800 and no kernel message after. Keep these logs as the proof.",
        "regression": "Missing, must be run on the patched one-line build: a raw writer (ffmpeg or gst-launch v4l2sink, YUYV 640x480) and an MJPEG writer, each read back for at least 30 frames with ffmpeg/v4l2-ctl --stream-mmap, frame sizes as expected, dmesg clean; run the repo's tests/ programs if they build.",
        "screenshots": "None.",
        "blockers": "The busybox initramfs has no ffmpeg/GStreamer: boot a small Debian or Fedora cloud image instead (throwaway, modest RAM, deleted afterwards).",
    },
    "text_check": "Clear, leads with the effect, table is short. No AI policy, CONTRIBUTING or PR template in the repo.",
})

kits.append({
    "kit": "L3c/nil0x42__qubes-screenshooter",
    "target": "nil0x42/qubes-screenshooter",
    "upstream_sha": "8ac06ad8e06a56d710f1b2b40d07395c57651de7",
    "lane_recommendation": "SUBMIT PR only (refs #3), [low priority]",
    "verdict": "SEND_CHANGED",
    "form": "PR only",
    "low_priority_tag": True,
    "tag_reason": "Only bites when a documented dependency is missing, the user can see the border in the result, and nothing crosses a boundary the user did not choose.",
    "judge_checks": [
        "Read send-screenshot-to-active-vm at 8ac06ad: no exit-status check after xwininfo or mogrify; the screenshot is moved to the qube regardless.",
        "Lane log pre-fix-noxwininfo.log: 389x168 image with title bar '[work]' sent.",
        "Read issue #3 through the API: the reporter ran rpm -q for xfce4-screenshooter, ImageMagick, zenity, notify-send and xfce4-notifyd. xwininfo was not queried at all.",
    ],
    "claim_accuracy": "The fail-open is real. One sentence in pr.md overreaches: 'their rpm -q list shows ImageMagick but not xwininfo' reads as if xwininfo were shown missing, but it was never queried. The link to #3 is a guess.",
    "required_changes": [
        "Reword the #3 sentence: the reporter checked ImageMagick and did not say whether xwininfo is installed; without it the crop silently does nothing ('rpm -q xwininfo' tells). Use 'Refs #3', never 'Fixes'.",
        "Title '[low priority] Don't send the screenshot if border or EXIF stripping fails'.",
        "Optional, one line: also stop when the geometry was not parsed (empty width), since mogrify accepts 'x++' and returns 0; otherwise the commit message promises slightly more than the checks cover.",
        "Replace 'I haven't tested it in a real dom0' with the e2e result, real screenshots and log links.",
        "Maintainer has not committed since Nov 2024 and #3 is unanswered since May: do not ping.",
    ],
    "e2e_plan": {
        "environment": "dom0 Xfce session with a visible display: nested lab (ssh dom0-raw) or perf2bm with orchestrator approval, since the README needs 'qubes-dom0-update xwininfo ImageMagick' and xfce4-screenshooter in dom0; one throwaway qube e2e-j1-shot",
        "install": "As the README says: copy both scripts to the dom0 path and register them as xfce4-screenshooter custom actions. Before: scripts from 8ac06ad. After: scripts from the patched tree.",
        "before_after": "Focus an xterm of e2e-j1-shot and run 'timeout 60 xfce4-screenshooter -w -o <script>' in three states: all tools installed; xwininfo removed; ImageMagick removed. Fetch the file from ~/QubesIncoming/dom0 in the qube and look at it. Before: bordered image with the qube name arrives in the two broken states and a success notification shows. After: nothing arrives and the failure notification shows.",
        "regression": "With all tools installed the cropped, stripped image still arrives and the clipboard copy still works, for both scripts (active-vm and chosen-vm).",
        "screenshots": "Required: the received images (bordered before, none after, cropped in the normal case) and the failure notification, each opened and checked to be non-blank. Make sure the screen is not locked or covered by the screensaver.",
        "blockers": "Removing and reinstalling dom0 packages needs approval; restore them afterwards. Wrap every X client in timeout; no click-to-select tools.",
    },
    "text_check": "Readable; 1,535 bytes. Only the #3 sentence needs the fix above.",
})

kits.append({
    "kit": "L3c/codewhitesec__qubes-keepass",
    "target": "codewhitesec/qubes-keepass",
    "upstream_sha": "cd22a3850988360c788c8aa3b24f31e185db86a9",
    "lane_recommendation": "SUBMIT PR only (fixes #10), [low priority]",
    "verdict": "SEND_CHANGED",
    "form": "PR only",
    "low_priority_tag": False,
    "tag_reason": "Not security, but the tool does nothing at all on Xfce, the default Qubes desktop, and a user reported it in open issue #10; that is a plain functional bug, not a low-impact one.",
    "judge_checks": [
        "Read qubes-keepass-dom0.sh at cd22a38: get_id() returns '${ID##* }', which is '0x0' for xfwm4's 'window id # 0x60000c, 0x0'.",
        "Independent confirmation that Qubes' xfwm4 prints the two-value form: nil0x42's dom0 script matches exactly ', 0x0$' on the same property.",
        "Issue #10 through the API: user cannot get it to work on xfce4; maintainer answered in Mar 2024 that he never tried Xfce but expected it to work. No competing PR (#11 is TOTP).",
    ],
    "claim_accuracy": "The dom0-side bug is right. 'Fixes #10' claims more than was tested: nobody ran the whole tool on Xfce (the vault side with rofi and KeePassXC was not exercised), and the keyword would close the user's issue on merge.",
    "required_changes": [
        "Title without '[low priority]'.",
        "'Fixes #10' in pr.md and in the commit message becomes 'Refs #10', unless the e2e run shows the complete flow working on Xfce; then keep 'Fixes #10' and say that it was run end to end.",
        "Replace 'I haven't tested it in a real dom0 or with the vault side' with the e2e result, a screenshot and log links.",
    ],
    "e2e_plan": {
        "environment": "dom0 Xfce session on perf2bm (the dom0 side is one script and a keyboard shortcut, no package); throwaway qubes e2e-j1-kpvault (KeePassXC, rofi, qubes-keepass.py and its ini, as the README installs them) and e2e-j1-kpapp",
        "install": "Follow the README: script in dom0 bound to a shortcut (or run from a dom0 terminal with the app qube's window focused via a short sleep), VAULT set to the throwaway vault, a test KeePassXC database unlocked in the vault. Before: script from cd22a38. After: patched script.",
        "before_after": "Focus a window of e2e-j1-kpapp and trigger the script. Before: 'bash -x' trace shows ID=0x0 and no qvm-run. After: the rofi prompt opens in the vault, pick the test entry, and the credential reaches e2e-j1-kpapp the way the README describes.",
        "regression": "Same run under i3 if it is installed in that dom0; otherwise keep the lane's container result for i3 and say that i3 was not run live.",
        "screenshots": "Required: the rofi prompt appearing after the fix (visually checked), plus the before/after traces.",
        "blockers": "KeePassXC needs its secret-service/database setup in the vault qube; rofi needs a display in that qube. If the vault side cannot be made to work, the PR text stays 'Refs #10' and names exactly what was not run.",
    },
    "text_check": "Short and concrete, shows the two xprop outputs. Good as is apart from the #10 keyword.",
})

doc = {
    "lane": "J1-judge",
    "date": "2026-12-12",
    "posted": "nothing",
    "e2e_gate": E2E_COMMON,
    "counts": {
        "SEND": sum(k["verdict"] == "SEND" for k in kits),
        "SEND_CHANGED": sum(k["verdict"] == "SEND_CHANGED" for k in kits),
        "DO_NOT_SEND": sum(k["verdict"] == "DO_NOT_SEND" for k in kits),
    },
    "context": {
        "open_qubesos_prs_by_account": 81,
        "all_upstream_heads_rechecked": "git ls-remote on 12 Dec: all 11 target repos still at the SHA the kits used",
        "live_lab": "dom0-exec-locked.sh did not answer within 120 s at about 08:30 UTC (waiting on the lock or the transport); no live check by the judge",
    },
    "kits": kits,
    "tracker_corrections": [
        "advisories/WORKAROUNDS.md (split-gpg) and advisory 07-LOW: the 'Am I affected?' awk check and the 'gpg --batch --update-trustdb' clean-up do not work on GnuPG 2.4.5 and 2.4.7 (J1-judge/logs/i-4-probe3-*.log). Re-test and correct; resetting the key's ownertrust with --import-ownertrust did clear it.",
        "advisory 41 (yubikey): with login-pass set the attacker still needs that password (lane L1a's correction).",
        "advisory 42: qubes-remote-support is not installable on R4.2/R4.3 (lane L1a).",
        "v4l2loopback's repository is now v4l2loopback/v4l2loopback (lane L3b).",
    ],
    "not_done": [
        "No end-to-end run by the judge; every e2e_plan is still open.",
        "Public texts were not rewritten; the required text changes still need the prose step.",
        "No second-model adversarial review of these verdicts.",
    ],
}

with open("/tmp/opencode/completion-20261212/J1-judge/verdicts.json", "w", encoding="utf-8") as f:
    json.dump(doc, f, indent=2, ensure_ascii=False)
    f.write("\n")
print(doc["counts"], len(kits))
