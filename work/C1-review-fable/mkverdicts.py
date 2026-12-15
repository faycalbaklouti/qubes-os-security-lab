#!/usr/bin/env python3
# Writes verdicts.json for lane C1 (second review, Fable). Run on AWS in the lane dir.
import json, pathlib
L = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/C1-review-fable")
logs = "logs/"
V = {
 "lane": "C1-review-fable",
 "date_utc": "2026-12-12",
 "reviewer_model": "anthropic/claude-fable-5-2",
 "scope": "independent second review of 9 submitted pull requests; read-only toward GitHub",
 "lab": {"dom0": "Qubes OS 4.3.2 in KVM on AWS (nested, host under load ~20)", "dom0_packages": "qubes-core-dom0-4.3.53-1.fc41, qubes-core-dom0-linux-4.3.26-1.fc41, xen-hypervisor-4.19.6-7.fc41, kernel-6.18.64-1.qubes.fc41, dracut-103-4.fc41, salt-3007.15-2.fc41",
         "note": "dom0 was only read (lsinitrd, sysfs, salt-call slsutil.renderer on files in /tmp, five ordinary qubes.GetDate calls); nothing was installed or reconfigured"},
 "verdict_counts": {"PASS": 0, "PASS_WITH_NITS": 6, "FAIL": 3},
 "prs": [
  {
   "pr": "QubesOS/qubes-antievilmaid#49", "title": "aem: validate label, refuse symlinks, harden mounts",
   "head_sha": "934af7ec77d29e61b78814319cc9534df6a4c731", "base_sha": "c085d776c499618cffbb4de062a43c39dd85920d", "upstream_ci": "continuous-integration/pullrequest: success",
   "verdict": "FAIL",
   "verdict_reason": "Everything in the PR is correct, but it is incomplete: the same device label is still used unchecked in a path in anti-evil-maid-install, and the new initramfs check depends on a binary the dracut module does not install.",
   "problem_real": True, "impact_accurate": True,
   "impact_note": "The PR text only says paths can be traversed. Shown here: lsblk reports an ext4 label containing '/' verbatim, the old prefix check accepts it, and the base seal code mounts the device on <root>/lib. No AEM boot was run.",
   "defects": [
     {"id": "49-1", "severity": "should fix before merge",
      "what": "sbin/anti-evil-maid-install reads OLD_LABEL from the device (line 159) and runs mv -v \"$AEM_DIR/$OLD_LABEL\" \"$AEM_DIR/$LABEL\" (line 185) without validlabel. A stick labelled ../../../etc makes a first install (or an install with a new suffix) move /etc into /var/lib/anti-evil-maid/aem<suffix>.",
      "reproducer": "bash aem-test3.sh  (log: logs/aem-49-harness-3-install.log; real lines of the script, fake root, label read back from a real ext4 loop device)",
      "fix": "suggested/antievilmaid-49-followup-on-top-of-pr-head.diff (1 changed line)"},
     {"id": "49-2", "severity": "should fix before merge",
      "what": "anti-evil-maid-unseal now calls find, but 90anti-evil-maid/module-setup.sh does not list find in dracut_install. On the 4.3 dom0 find is in the initramfs only because the fips dracut module is pulled in by fips-crypto-policies. Without it the check prints 'find: command not found' and passes (fails open). A Fedora 37 dracut-059 generic initramfs has no find.",
      "reproducer": "logs/aem-49-harness.log section 4, logs/aem-dom0-initrd-find*.log (live dom0, read-only), logs/aem-fc37-dracut-find.log (container)",
      "fix": "same diff (1 added line)"}],
   "nits": [
     "The freshness slot glob fix is a separate functional bug bundled into a hardening PR; it is correct (logs/aem-49-harness.log section 6) and worth its own line in the description or its own commit.",
     "[[ =~ ]] with [a-zA-Z] is locale dependent: under en_US.UTF-8 'aemé' passes validlabel while the installer's case pattern rejects it. Harmless (no path characters), but the two checks are not the same.",
     "validlabel() sits between LABEL_PREFIX= and the other variable assignments; the installer keeps its own copy of the character set (LABEL_SUFFIX_CHARS).",
     "The [ -L \"$_mnt/aem/tpms\" ] half of the synctpms check is not needed (rm -rf removes a symlink without following it); only the aem component matters."],
   "tests_run": ["project CI shellcheck commands at base, head and follow-up: clean", "bash -n", "validlabel matrix vs installer rule", "real ext4 label through lsblk on a loop device, base vs PR check, base seal mount lands on <root>/lib", "unseal symlink check with and without find", "synctpms symlink base vs PR", "slot assignment base vs PR", "install mv traversal PR vs follow-up", "live dom0 lsinitrd/dracut module check", "Fedora 37 dracut container"],
   "evidence_tier": "harness (real script lines and functions, real ext4 labels, real mount in a private mount namespace) + live read-only dom0 facts + container",
   "not_tested": ["a real AEM boot with a TPM (seal/unseal services end to end)", "anti-evil-maid-install run end to end"],
   "logs": [logs+"aem-49-harness.log", logs+"aem-49-harness-2.log", logs+"aem-49-harness-3-install.log", logs+"aem-dom0-initrd-find.log", logs+"aem-dom0-initrd-find-4.log", logs+"aem-dom0-initrd-find-5.log", logs+"aem-fc37-dracut-find.log"]
  },
  {
   "pr": "QubesOS/qubes-builderv2#272", "title": "[low priority] sign_rpm: validate filenames in update-rpmbuildinfo",
   "head_sha": "5577325734ef9b618207d218a3224f7bf8f7345b", "base_sha": "12fc331b832e7384ceeba902a2af6978464857cc", "upstream_ci": "continuous-integration/pullrequest: success, codecov: success",
   "verdict": "PASS_WITH_NITS",
   "problem_real": True, "impact_accurate": True,
   "impact_note": "Base signs the sha256 and size of any file the signing user can read when the buildinfo names it with ../ or through a symlink (reproduced). Hash and size only; the low priority tag is right.",
   "nits": [
     "Behaviour change not mentioned in the description: a buildinfo entry whose file was not copied out is now a hard signing error. Base wrote a signed list truncated at the first missing file and exited 0 (logs section 6). This can only happen for an rpm the build produced but the spec query did not predict (copy-out already fails for a predicted non-debug rpm), so it is rare, but a release build that hits it now stops at sign.",
     "The check parses the buildinfo a second time with the same sed expression; fine, but a short helper or one shared variable would avoid the duplication.",
     "No test added; tests/test_scripts.py would be the place."],
   "tests_run": ["sh -n, dash -n, shellcheck: clean at base and head", "real script under dash and bash: identical output for a normal buildinfo", "../ traversal and symlink: leak at base, rejected at head, buildinfo left untouched", "names with space, leading dash, backslash still work", "real gpg clearsign and re-sign of an already signed file", "pytest subset (test_scripts, test_functions, test_objects, test_log): 111 passed / 4 failed at both base and head, the same 4 fail at both (git signature tests in test_scripts.py that depend on the environment)"],
   "evidence_tier": "harness (real script, real gpg)",
   "not_tested": ["a real qb sign stage with a build executor and reprepro/createrepo"],
   "logs": [logs+"builderv2-272-harness.log", logs+"builderv2-272-unit-subset.log"]
  },
  {
   "pr": "QubesOS/qubes-builderv2#273", "title": "installer: verify RPM signatures on downloaded templates",
   "head_sha": "988b6b6a5ebef0d3127759fd134e6ab34536e525", "base_sha": "12fc331b832e7384ceeba902a2af6978464857cc", "upstream_ci": "continuous-integration/pullrequest: success, codecov: success",
   "verdict": "PASS_WITH_NITS",
   "problem_real": True, "impact_accurate": True,
   "impact_note": "Confirmed by code path and container run: dnf-3 download accepts unsigned, wrong-key and tampered packages with gpgcheck=1; at prep the template cache is served through the qubes-host repo, which has no gpgkey (gpgcheck=0); first boot installs with qvm-template --nogpgcheck. The official R4.3 ISO config uses cache:templates with http:// metalinks. The PR table reproduces exactly on rpm 4.20.1 and rpm 6.0.2.",
   "nits": [
     "Not mentioned: a kickstart whose template repo has no gpgkey, or that serves unsigned templates (private ISO builds), now fails init-cache. Probably wanted, but say so.",
     "All imported keys are accepted for every template (one rpm keyring), unlike dnf's per-repo gpgkey. A template signed with the community key passes as an ITL template.",
     "The awk one-liner hard-codes [fedora] and [fedora-updates]; it mirrors the --disablerepo list in DNF_OPTS_TEMPLATES but will silently go stale if a Fedora repo is renamed or added (for example updates-testing). The other rpmkeys --import line in iso-packages-anaconda keeps the old sed.",
     "Repo metadata is still unauthenticated, so an old but correctly signed template can be served (rollback). Out of scope, same as any repo without repo_gpgcheck."],
   "tests_run": ["real Makefile target iso-templates-cache at base and head (make -o iso-prepare -o iso-parse-kickstart), repo file rendered by the real ksparser, dnf-3 download from a local repo: good / unsigned / attacker key / Fedora-section key / tampered payload", "same check with the Fedora stand-in key imported, to show why the import filter matters", "real RPM-GPG-KEY-qubes-4.3-primary and -templates-community keys with the exact rpmkeys line: real qubes-release-4.3-6.fc41 rpm fully verified; header signature of a real ITL template (RSA-4096) and a real community template (Ed25519) accepted on both rpm versions"],
   "evidence_tier": "container (Fedora 41 rpm-4.20.1 and Fedora 44 rpm-6.0.2, real Makefile target, real keys)",
   "not_tested": ["qb installer init-cache inside the real qubes-builder-fedora image or a qubes executor", "a full ISO build and install", "full-file verification of a real template rpm (only the first 4 MiB were fetched, so only the header signature result is meaningful)"],
   "logs": [logs+"builderv2-273-container-f41.log", logs+"builderv2-273-container-44.log"]
  },
  {
   "pr": "QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101", "title": "[low priority] sys-gui: quote password hash in YAML and lock if unset",
   "head_sha": "400dd3cbb7e2f77a5b4c4f79e71c40dd89ff7561", "base_sha": "e0836d5424d984fa4e3ba69509889efd44bb7dfe", "upstream_ci": "continuous-integration/pullrequest: success",
   "verdict": "PASS_WITH_NITS",
   "problem_real": True, "impact_accurate": True,
   "impact_note": "Real Salt 3007.15 in the lab dom0 fails to render the base pillar for '!!', '!<hash>' and '*' and renders all of them at the PR head. The '123456' fallback is in the base file and is not in the public GUI domain documentation.",
   "nits": [
     "A dom0 user with an empty password now gets a locked account in sys-gui-gpu, so lightdm login there is impossible until a dom0 password is set and the state re-applied. The description says this; it is the one user-visible change a maintainer may want to discuss.",
     "The state uses file.append on /rw/config/rc.local, so an existing GUI qube keeps the old usermod line and gets the new one appended on re-apply (last one wins). Not new, but worth knowing when testing.",
     "Jinja has yaml_squote / yaml_dquote filters; plain single quotes are fine for crypt(3) strings (no quote character in that alphabet)."],
   "tests_run": ["Jinja2 + PyYAML render of both pillar files at base and head for sha512, yescrypt, '!!', '!<hash>', '*', empty", "the same files rendered by real Salt in the live lab dom0 (slsutil.renderer, getent replaced by an echo of a fixed shadow line; the unmodified files too)"],
   "evidence_tier": "live (real Salt render in the lab dom0, render only) + harness",
   "not_tested": ["applying the state", "a sys-gui-gpu or sys-gui-vnc qube and a login in it"],
   "logs": [logs+"salt-101-jinja-pyyaml.log", logs+"salt-101-dom0-real-salt-render.log", logs+"salt-101-dom0-real-salt-values.log"]
  },
  {
   "pr": "freedomofpress/securedrop-workstation#2071", "title": "[low priority] copy_pub_key_to_usb: check /media/ before shlex.quote",
   "head_sha": "9f77268572f429ade6700db11b90accdf7d8682e", "base_sha": "b7f8edbd553f5f133546ec22c94fc290dfacb87e", "upstream_ci": "ci: success (local-tests, lint, build-rpm), dependency-review: success",
   "verdict": "PASS_WITH_NITS",
   "problem_real": True, "impact_accurate": True,
   "impact_note": "Functional bug, no security claim. A maintainer (legoktm) asked for this PR on the issue.",
   "nits": [
     "The diff also changes decode('ascii', errors='ignore') to decode('utf-8', errors='ignore'). That fixes a second real bug (a non-ASCII label was silently shortened, and the key was then written to a new directory on the qube's own disk and reported as exported), but the description does not mention it, and it changes what untrusted qube output can reach a dom0 print().",
     "The description says it 'preserves sudo for root-owned USB filesystems'; nothing about sudo is in the diff.",
     "No test added, although tests/test_submission_key.py exists.",
     "Two fixes in one PR (path check and the unmount message); small enough, but say so in the title or body."],
   "tests_run": ["real copy_pub_key_to_usb at base and head with a fake qube whose run() executes the generated commands in /bin/sh: plain label, space, apostrophe, '$ ; `', non-ASCII, sub-folder, path outside /media, existing key without --overwrite", "ruff 0.8.5 format and check with the project config: clean"],
   "evidence_tier": "harness (real function, real shell) + upstream CI",
   "not_tested": ["a real vault qube, qubes.SelectDirectory dialog, USB drive and udisksctl unmount", "the project's pytest suite locally (needs dom0 modules); upstream CI ran it"],
   "logs": [logs+"sdw-2071-harness.log", logs+"sdw-2071-ruff.log"]
  },
  {
   "pr": "QubesOS/qubes-core-admin#1016", "title": "rpc/GetDate, qvm-sync-clock: add lock and timeout",
   "head_sha": "09163b4f803199e79c8833188ec8220bbc0f7bba", "base_sha": "d6f47cb426bfe65aff8cc444d37cde7e147d5c3d", "upstream_ci": "continuous-integration/pullrequest: success, codecov/patch: success, codecov/project: FAILURE (-0.05%)",
   "verdict": "FAIL",
   "verdict_reason": "The fix stops the pile-up, but it makes healthy concurrent callers fail, and it is about 15 times larger than it needs to be.",
   "problem_real": True, "impact_accurate": "mostly",
   "impact_note": "The stall and the one-client-per-call cost are reproduced with real processes (40 of 40 stalled at base). The '33 pages' figure matches VCHAN_BUFFER_SIZE 65536 in qrexec-client.c and the live dom0 limit is 1024. The exhaustion itself has never been run; the PR says 'Not tested live', but the sentence '31 stalled calls ... exhaust dom0 gntalloc' reads as observed. It is availability only.",
   "defects": [
     {"id": "1016-1", "severity": "blocking",
      "what": "One 10 s deadline covers both the wait for the lock and the clockvm call. Callers are served one at a time, so caller N fails when N x (time of one call) exceeds 10 s, although the clockvm is healthy. Base serves all of them. Every running qube calls qubes.GetDate at the same moment after resume from suspend (core-agent-linux qubes-rpc/suspend-post.d/qvm-sync-clock.sh restarts qubes-sync-time.service), and a qube that fails keeps the pre-suspend clock until the 6 h timer.",
      "reproducer": "bash ca1016-test.sh, section B (logs/core-admin-1016-harness.log): 30 callers at 0.3 s per call: base 30/30, PR 28/30; 60 at 0.3 s: 60/60 vs 27/60; 30 at 0.6 s: 30/30 vs 14/30. In the lab dom0 (nested, loaded) one dom0->sys-net qubes.GetDate qrexec call took 1.1-1.5 s and whole calls took 1.3-20.7 s (logs/dom0-probe-getdate-gntalloc.raw.log).",
      "fix": "suggested/core-admin-1016-on-top-of-pr-head.diff (separate 60 s budget for the lock, 10 s for the clockvm call; +8/-4, PR tests still 10/10; harness: 60/60 in every case, still at most one stalled qrexec-client)"},
     {"id": "1016-2", "severity": "maintainer will object",
      "what": "+596/-58 for 'add lock and timeout'. About 130 changed lines in qvm-sync-clock are quote-style and f-string rewrites of untouched logic; 343 lines of tests are appended to qubes/tests/rpc_import.py (the tests of the volume import script) with a second import block in the middle of the file; a selectors read loop replaces a 2-line read. The same behaviour fits in +34/-4.",
      "reproducer": "git diff --stat d6f47cb..09163b4; suggested/core-admin-1016-minimal-alternative-against-base.diff passes the same harness sections A-D",
      "fix": "suggested/core-admin-1016-minimal-alternative-against-base.diff (illustration, not a drop-in: it has no unit test)"}],
   "nits": [
     "The description says pytest 9/9; the file now has 10 tests.",
     "codecov/project is red on the PR.",
     "With the PR, every caller queued behind a stalled clockvm fails after 10 s with 'Timed out waiting for qubes.GetDate lock'; with the suggested 60 s lock budget they wait up to 60 s. Either way a stalled clockvm means no qube gets the time, as before.",
     "dom0 qrexec services run as the dom0 user here (qrexec-daemon runs as 'user'), /run/qubes is root:qubes 2770, so the 0660 lock file works for both that user and root."],
   "tests_run": ["PR's own tests: 10 passed", "real scripts as real processes against a stand-in qubesadmin: hung clockvm x40 callers, healthy clockvm x10/30/60 callers at 0.1/0.3/0.6 s, partial answer then stall, dom0 qvm-sync-clock hung/second instance/healthy", "same harness on the two suggested variants", "live read-only latency and permission probe in the lab dom0"],
   "evidence_tier": "harness (real scripts, real processes, real flock) + live read-only measurements",
   "not_tested": ["gntalloc exhaustion in a real dom0", "a real suspend/resume with many qubes", "the scripts installed in dom0"],
   "logs": [logs+"core-admin-1016-pr-tests.log", logs+"core-admin-1016-harness.log", logs+"core-admin-1016-harness-D.log", logs+"dom0-probe-getdate-gntalloc.raw.log"]
  },
  {
   "pr": "QubesOS/qubes-core-admin-linux#253", "title": "dom0: raise default xen_gntalloc limit to 65536 pages",
   "head_sha": "6b501059a2687d66108091469b658ff1cdeec568", "base_sha": "f2120f69f8fa906698d994c68880c48a2ee87ddd", "upstream_ci": "continuous-integration/pullrequest: success",
   "verdict": "PASS_WITH_NITS",
   "problem_real": True, "impact_accurate": True,
   "impact_note": "Live dom0: limit is 1024, xen_gntalloc is a module, no modprobe option is set. 'VMs already raise it' is true through qubes-gui-agent-pre.sh (echo 1073741824 > .../limit).",
   "nits": [
     "The udev rule is the part that does the work on the first boots after the update: in the live dom0 xen-gntalloc is loaded inside the initramfs (usr/lib/modules-load.d/xen.conf is in it), and the new modprobe.d file only gets into the initramfs when it is regenerated. Nobody has run the rule; 'udevadm verify' only checks syntax. Run it once on a real dom0 (reboot with the old initramfs, read the limit) before a maintainer asks.",
     "The description does not explain why three mechanisms are needed (modprobe.d, udev rule, %post). The reason above is a good one; write it down, or a reviewer will ask for the modprobe.d file only.",
     "130 of the 150 added lines are a test file placed in vmupdate/tests (the VM updater's tests), which mostly re-reads the three small files as text. It is there because run-tests.sh only collects that directory. Expect to be asked to drop or move it.",
     "65536 pages lets stalled dom0->qube calls pin up to 256 MiB of dom0 memory instead of 4 MiB. No number between 1024 and 65536 is discussed. Until #1016 (or something like it) lands, raising the cap also raises what a stalling clock qube can hold."],
   "tests_run": ["PR tests: 4 passed", "real kmod: shipped file plus an admin file -> 'limit=65536 limit=2048' (admin wins); with a later-sorting name the order flips", "udevadm verify (systemd 255): 1 file, 0 fail", "live read-only dom0 facts: limit, module, initramfs contents, udev trigger command line"],
   "evidence_tier": "harness (real modprobe, udevadm verify, PR unit tests) + live read-only dom0 facts",
   "not_tested": ["the udev rule taking effect", "the %post scriptlet in a real rpm transaction", "building and installing the package"],
   "logs": [logs+"core-admin-linux-253-pr-tests.log", logs+"core-admin-linux-253-kmod-udev.log", logs+"dom0-probe-getdate-gntalloc.raw.log"]
  },
  {
   "pr": "mirage/qubes-mirage-firewall#241", "title": "[low priority] my_nat: use Mirage_crypto_rng instead of unseeded Random",
   "head_sha": "143f3e056ec5f2d8cc8e4f6a0e26e2ffb3448e37", "base_sha": "1c582c82f6da3516e430b543b884df1d60598baa", "upstream_ci": "Main workflow build (ubuntu-latest): success (includes the sha256 comparison)",
   "verdict": "PASS_WITH_NITS",
   "problem_real": True, "impact_accurate": True,
   "impact_note": "No Random.self_init / full_init in the unikernel sources or in the dependencies that are linked (the only hit is the unused miou backend of mirage-crypto). Stdlib.Random without a seed gives the same sequence in every process. Hardening only, as the title says.",
   "nits": [
     "The description says 'not yet built with full Mirage opam toolchain', but the PR updates qubes-firewall.sha256 and CI built it. I rebuilt it with the project image and got the committed hash. Update the text.",
     "Conflicts with #242 in qubes-firewall.sha256 (my_nat.ml merges cleanly). Whichever lands second needs a rebase and a new hash.",
     "Not booted. Checked instead that the generated mirage/main.ml forces Mirage_crypto_rng_mirage.initialize before Unikernel.start, so My_nat.create cannot hit an unseeded generator.",
     "mod (0xffff - 1024) over 16 random bits makes the lowest 1025 ports twice as likely as the others; irrelevant here."],
   "tests_run": ["reproducible build with the project's Dockerfile image: 74e92df2...50f9, matches the committed hash", "Stdlib.Random run in two processes: identical output", "source check of RNG initialisation order in the generated main.ml"],
   "evidence_tier": "build (reproducible, hash match) + source reading",
   "not_tested": ["booting the unikernel", "observing ports on the wire"],
   "logs": [logs+"mirage-build-summary.log", logs+"mirage-build-pr-241.full.log", logs+"mirage-241-stdlib-random.log"]
  },
  {
   "pr": "mirage/qubes-mirage-firewall#242", "title": "Enforce DNS proto/port checks and OpenBSD-flip dsthost= rules",
   "head_sha": "84ea88fa25f28acea7124861f65b8c74f3d4b980", "base_sha": "1c582c82f6da3516e430b543b884df1d60598baa", "upstream_ci": "Main workflow build (ubuntu-latest): success (includes the sha256 comparison)",
   "verdict": "FAIL",
   "verdict_reason": "Not reviewable as one PR, one of its changes reverses a deliberate upstream decision without discussion, and the live test quoted in the description was run on a different binary.",
   "problem_real": True, "impact_accurate": "partly",
   "impact_note": "#238 item 1 (specialtarget=dns with proto= matches any destination) is plain from rules.ml at 1c582c8 and needs a hand-typed rule. The description's bare-metal numbers come from traces 61 and 65, which booted qubes_firewall_v2_full.xen sha256 53d154ce... = this patch plus the shared-memory-ring patch (tracker patches 07+08). The PR head builds to 78935fec.... No live trace exists for that binary.",
   "defects": [
     {"id": "242-1", "severity": "blocking",
      "what": "+558/-185 over 8 files with at least eight separable changes, most of them not named in the title or body: (a) specialtarget=dns with proto=; (b) fail-closed for unresolvable drop rules; (c) DNS through a client vif for a BSD netvm; (d) a new NAT owner table and reply-tuple checks in my_nat.ml (about 200 lines); (e) vif add/remove life-cycle changes; (f) dao.read_rules rewritten, with new support for policy=accept and deny-all on any unknown key; (g) DNS request matching by (id, port); (h) a rewrite of the Salt install script. There is no test suite in the repo, so each of these can only be checked by reading.",
      "reproducer": "git diff --stat 1c582c8..84ea88f",
      "fix": "split; the first piece is suggested/mirage-242-split-1-specialtarget-dns-proto-only.diff (+32/-27 in rules.ml plus the hash file; builds with the project image to 29154ad17f47e4b12a5dc162c429e2befa725fffd2d6790fd328e07c05d5a33f; built only, not booted)"},
     {"id": "242-2", "severity": "blocking",
      "what": "rules.ml from_client now drops every client-to-client packet. Upstream replaced exactly that hard-coded drop with rule-based classification in 2020 (commit 87df5bd, 'Read firewall rules from QubesDB'), so traffic between two clients is governed by the sender's Qubes firewall rules. The PR removes that for everyone; issue #238 has no maintainer reply on whether it is wanted.",
      "reproducer": "git show 87df5bd -- rules.ml | grep -n 'Client _'; git diff 1c582c8..84ea88f -- rules.ml (last hunk)",
      "fix": "take it out of this PR; propose it separately after a maintainer answers on #238"},
     {"id": "242-3", "severity": "fix the text",
      "what": "The description presents the OpenBSD 7.6 bare-metal result as a test of this PR. The booted binary also contained the shared-memory-ring patch.",
      "reproducer": "tracker traces/65-...-flip.txt line 11 (53d154ce...) vs logs/mirage-build-summary.log (78935fec...)",
      "fix": "say which binary was booted, or repeat the run with 78935fec..."}],
   "nits": [
     "Conflicts with #241 in qubes-firewall.sha256.",
     "The Salt script change includes whitespace-only re-indentation of unrelated states.",
     "I did not verify the NAT owner table (d) line by line; that alone needs a dedicated review."],
   "tests_run": ["reproducible build with the project's Dockerfile image: 78935fec...d45e, matches the committed hash", "PR head tree is identical to main + tracker patch 07 (apart from the hash file)", "history check of the client-to-client rule", "build of the suggested first split"],
   "evidence_tier": "build (reproducible, hash match) + source reading (partial)",
   "not_tested": ["booting the PR-head binary", "any packet-level behaviour", "the OCaml scenarios quoted in the issues (not in the PR, not re-run)", "the Salt script"],
   "logs": [logs+"mirage-build-summary.log", logs+"mirage-build-pr-242.full.log", logs+"mirage-build-split-suggestion.log"]
  },
 ],
 "suggested_diffs": ["suggested/antievilmaid-49-followup-on-top-of-pr-head.diff", "suggested/core-admin-1016-on-top-of-pr-head.diff", "suggested/core-admin-1016-minimal-alternative-against-base.diff", "suggested/mirage-242-split-1-specialtarget-dns-proto-only.diff"],
 "nothing_posted": "No comment, review, push or mail was made. GitHub was read through the API only.",
}
V["verdict_counts"] = {k: sum(1 for p in V["prs"] if p["verdict"] == k) for k in ("PASS", "PASS_WITH_NITS", "FAIL")}
missing = [l for p in V["prs"] for l in p["logs"] if not (L / l).exists()]
V["missing_logs"] = missing
(L / "verdicts.json").write_text(json.dumps(V, indent=1, ensure_ascii=False) + "\n")
print(V["verdict_counts"], "missing logs:", missing)
