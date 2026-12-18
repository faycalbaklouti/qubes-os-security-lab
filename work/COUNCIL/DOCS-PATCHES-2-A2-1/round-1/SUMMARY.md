# Council DOCS-PATCHES-2-A2-1, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__expansion__e1-whonix-priv-browser__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 49 s |
| reader patches__verified__expansion__e1-whonix-priv-browser__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut patches__verified__expansion__e2-whonix-net-system__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 45 s |
| reader patches__verified__expansion__e2-whonix-net-system__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut patches__verified__expansion__e3-contrib-mirage__README.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 41 s |
| reader patches__verified__expansion__e3-contrib-mirage__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut patches__verified__expansion__e4-qubes-extra__README.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 39 s |
| reader patches__verified__expansion__e4-qubes-extra__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__expansion__e1-whonix-priv-browser__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-1/cut-patches__verified__expansion__e1-whonix-priv-browser__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- DELETE "These patches fix bugs that stay inside one Whonix 18 or Kicksecure qube."
- REPLACE "Three root helpers act on paths that the user account controls." WITH "Three root helpers act on paths the user controls."
- DELETE "A torrc helper writes settings that failed its own checks, and a link preview can come out empty."
- REPLACE "A status directory that root writes to is world-writable without the sticky bit" WITH "Root writes to a world-writable status directory without the sticky bit"
- REPLACE "A root mount helper follows paths the user can swap, and detects `noexec` the wrong way round" WITH "A root mount helper follows paths the user can swap and reverses the `noexec` test"
- REPLACE "Five functions build paths from arguments that were never checked, which allows `../` traversal" WITH "Five functions build paths from unchecked arguments, allowing `../` traversal"
- REPLACE "Each fix failed its regression test before the patch and passed it after." WITH "Each regression test failed before the patch and passed after."
- REPLACE "Base commit, installed version and code change of each patch" WITH "Base commit, installed version and changes by patch"
- REPLACE "The installed versions are those of the lab's Qubes 4.3.2 qubes." WITH "Installed versions come from the lab's Qubes 4.3.2 qubes."
- REPLACE "The `4/4` upstream resume tests and `6/6` of `unit_test` pass." WITH "Tests passed: `4/4` upstream resume and `6/6` `unit_test`."
- REPLACE "In `1:8.9-1`, the root `privleap` helper" WITH "The root `privleap` helper"
- REPLACE "made the `HTMLParser` of `sanitize-string` strip trailing URLs from the dialog preview." WITH "made `sanitize-string`'s `HTMLParser` strip trailing URLs from the preview."
- REPLACE "The patch checks the raw arguments for a non-empty value, trims leading whitespace, and replaces `<` and `>` with `_` in the display preview." WITH "The patch checks for a non-empty raw argument, trims leading whitespace and replaces `<` and `>` with `_` in the preview."

### Reader

1. This is a collection of seven patches for Whonix 18 and Kicksecure packages installed by default in Qubes. The bugs affect operations within a single qube. The page records what each patch fixes, where it was sent and how it was tested.

2. Users of `sys-whonix` and `anon-whonix` have privileged helpers that act on user-controlled paths or write invalid configuration. Other tools can skip link confirmation, crash or accept paths outside the intended directory. The page doesn't say which qube has each affected package or what privileges a user could gain.

3. The seven patches address unsafe file and mount operations, incorrect configuration validation and parsing, missing URL previews, memory errors in `bindp` and unchecked path arguments in `msgcollector`. The table describes the defects rather than the specific changes that fix them.

4. Not stated for the individual fixes. The page explains why these findings fall outside the Qubes security bulletin criteria and why the duplicate `tor-control-panel` submission was closed.

5. I'd check which patches are still needed upstream, whether the later `tor-control-panel` patch supersedes this one, and whether the regression tests cover normal use. I'd also want to know whether the privileged helpers behave as expected in an actual Whonix qube.

6. I would have skimmed these sentences:

   - “Two reviews from different model families passed all seven in round 3 (`7/7 PASS`).”
   - “Advisory 51 keeps the current state.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section. The visible “How they were tested” section already tells me the tests ran only in containers. I'd open “Base commit, installed version and changes by patch” to see which versions were tested and how each fix works.

## patches__verified__expansion__e2-whonix-net-system__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-1/cut-patches__verified__expansion__e2-whonix-net-system__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The most important patch closes an AppArmor escape inside a Whonix or Kicksecure qube: five PAM helper scripts ran unconfined." WITH "Five PAM helper scripts ran unconfined inside Whonix or Kicksecure qubes."
- REPLACE "Seven patches fix other tools, most of them optional or not used on Qubes, such as the `corridor` gateway and the host live ISO." WITH "Seven patches fix tools that are mostly optional or unused on Qubes."
- REPLACE "The evidence comes from the host and from containers. Nothing ran inside a live Qubes VM." WITH "Tests ran on the host and in containers, not in a live Qubes VM."
- DELETE "The AppArmor escape:"
- REPLACE "Other tools, most of them optional or not used on Qubes:" WITH "Other tools:"
- REPLACE "The optional manual kernel build script extracts the downloaded files before it verifies them" WITH "The optional manual kernel build script extracts downloads before verifying them"
- REPLACE "The software-rendering fallback checks its variable the wrong way round" WITH "The software-rendering fallback reverses the condition"
- REPLACE "Each test failed before the patch with `rc=1` and passed after it with `rc=0`." WITH "Each test failed before (`rc=1`) and passed after (`rc=0`) the patch."
- REPLACE "The other 23 of the 38 repositories were audited and found `CLEAN`." WITH "The audit found the other 23 of 38 repositories `CLEAN`."
- REPLACE "Base commit, scope and code change of each patch" WITH "Base commit, scope and changes per patch"
- REPLACE "Scope: a Wayland input-anonymizer daemon that isn't used on Qubes." WITH "Scope: a Wayland input anonymizer unused on Qubes."
- REPLACE "Fixes the Oracle keyring path and the `popd` of `check_hash()`, and leaves the autogenerated `dist-installer-cli-standalone` untouched." WITH "Fixes the Oracle keyring path and `popd` in `check_hash()`. The autogenerated `dist-installer-cli-standalone` is unchanged."
- REPLACE "Fixes the typo in the `do_once` marker file name in `debian/dist-vm-gui-all.postinst`." WITH "Corrects the `do_once` marker filename in `debian/dist-vm-gui-all.postinst`."

### Reader

1. This page catalogs 15 patches from an audit of 38 Whonix and Kicksecure repositories. The main finding is an AppArmor escape inside a qube. The remaining patches cover mostly optional tools and build, upgrade or packaging problems.

2. A confined process in a Whonix or Kicksecure qube can use five PAM helper scripts to run commands outside its AppArmor profile. Other problems affect users of specific tools, such as `corridor` users whose gateway can forward unfiltered IPv6 traffic, and people building or upgrading the distributions.

3. The patches address the problems listed in the tables. How they change the code, including how they restore confinement for the PAM helpers, is not stated in the visible text.

4. Not stated. The page explains why the findings fall into different categories, but not why the authors chose these particular fixes.

5. I'd check whether the PAM helpers still work during normal authentication with the new confinement rules. I'd also check whether the patches still apply upstream, whether the alternative `kloak` fix supersedes ours, and which results still need confirmation in a live Qubes VM.

6. I would have skimmed these sentences:

   - “Advisory 52 keeps the current state.”
   - “Two reviews from different model families passed all 15 in round 3 (`15/15 PASS`).”
   - “The audit found the other 23 of 38 repositories `CLEAN`.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section. I read the visible “How they were tested” section. I'd open “Base commit, scope and changes per patch” to see exactly what changed and whether the tests cover normal use as well as the reported failures.

## patches__verified__expansion__e3-contrib-mirage__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-1/cut-patches__verified__expansion__e3-contrib-mirage__README.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The most important patch is for the opt-in Mirage firewall." WITH "The opt-in Mirage firewall fix matters most."
- REPLACE "A DNS-only rule combined with `proto=` lets a client qube send that protocol to any address and port, and the firewall forwards traffic between its client qubes." WITH "A DNS-only rule with `proto=` lets a client qube use that protocol on any address and port. The firewall also forwards traffic between clients."
- REPLACE "Two more patches fix `qubes-app-split-git`, which trusted tags it never checked, and `qubes-tunnel`, whose firewall hooks don't work on the `nftables` of Qubes 4.2 and 4.3." WITH "Two more patches fix unverified tag trust in `qubes-app-split-git` and broken `qubes-tunnel` firewall hooks on Qubes 4.2 and 4.3 with `nftables`."
- REPLACE "The other seven are smaller fixes in contrib packages." WITH "The other seven are smaller contrib fixes."
- REPLACE "Tags advertised by the remote are listed without verification, and revoked or expired keys are accepted" WITH "Lists unverified remote tags and accepts revoked or expired keys"
- REPLACE "i3 draws windows of qubes with a custom label in dom0's border colour" WITH "i3 uses dom0's border colour for qubes with custom labels"
- REPLACE "The last four have no security impact demonstrated." WITH "No security impact was demonstrated for the last four."
- DELETE "Only the Mirage firewall fix went upstream."
- REPLACE "Advisory 57 keeps the current state, including the related Mirage issues." WITH "Advisory 57 tracks these and related Mirage issues."
- REPLACE "Each file applies with `git am --whitespace=error` onto the upstream `HEAD` of 9 December 2026, as recorded in the [manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)." WITH "Each patch applies with `git am --whitespace=error` to the upstream `HEAD` of 9 December 2026 ([manifest of upstream heads](../../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json))."
- REPLACE "Each test failed before the patch with `exit=1` and passed after it with `exit=0`." WITH "Each test failed before (`exit=1`) and passed after patching (`exit=0`)."
- REPLACE "Two reviews from different model families passed all 10 in their final round (`10/10 PASS`)." WITH "Two model families passed all 10 patches in the final review (`10/10 PASS`)."
- REPLACE "Three more repositories, `qubes-rofi`, `qubes-polybar` and `qubes-contrib-configs`, were audited and found `CLEAN`." WITH "Three more repositories audited `CLEAN`: `qubes-rofi`, `qubes-polybar` and `qubes-contrib-configs`."
- REPLACE "Base commit and code change of each patch" WITH "Base commits and changes"
- REPLACE "Fixes a 6 s spin of `qubesd` at 100% CPU in `on_domain_pre_start` that freezes it, moves to `async` / `await`, and adds compatibility with `qubes.device_protocol` of Qubes 4.3." WITH "Fixes a 6 s `qubesd` freeze at 100% CPU in `on_domain_pre_start`, switches to `async` / `await` and supports Qubes 4.3's `qubes.device_protocol`."
- REPLACE "Reads `_QUBES_LABEL` in its actual X11 format (`8`, `16` or `32`), and draws windows that aren't dom0's and have a custom or unknown label (`>8`) in red (`#BD2727`) instead of the dom0 border colours (`#F5F5F5`)." WITH "Reads `_QUBES_LABEL` in X11 format (`8`, `16` or `32`). Non-dom0 windows with custom or unknown labels (`>8`) get red borders (`#BD2727`) instead of dom0's (`#F5F5F5`)."
- REPLACE "and the validation of `setxkbmap` layouts." WITH "and `setxkbmap` layout checks."
- REPLACE "supports the dotted VM names of Qubes 4.3 (`debian-12.1`), blocks `--vm --all`, and fixes the exit status of the upload." WITH "supports dotted Qubes 4.3 VM names (`debian-12.1`), blocks `--vm --all` and fixes the upload exit status."
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This is an index of ten patches from an audit of the Mirage firewall and Qubes community packages. It describes the bugs, how the patches were tested and which fixes went upstream. None met the Qubes security bulletin criteria.

2. Users of the optional Mirage firewall can have DNS-only rules that allow traffic to any address and port, and client qubes can reach each other. Split-git trusts unverified tags and accepts revoked or expired keys. Tunnel users can lose VPN connectivity because the firewall hooks target obsolete chains. The remaining packages have startup, display, configuration, scripting and build problems.

3. The patches address the ten groups of bugs listed in the table. The actual implementation is mostly not stated. The audit withdrew its own Mirage PR in favour of two upstream PRs.

4. Not stated, beyond identifying some underlying causes and preferring the upstream Mirage fixes.

5. Does #244 address traffic between clients? Which fixes does the downloadable Mirage patch contain relative to #243 and #244? I'd also check whether the patches still apply to current upstream versions, whether the tunnel failure affects both 4.2 and 4.3, and where to find the individual before-and-after test logs.

6. I would have skimmed or skipped:

   - “The other seven are smaller contrib fixes.”
   - “Advisory 57 tracks these and related Mirage issues.”
   - “Two model families passed all 10 patches in the final review (`10/10 PASS`).”
   - “Both are recorded in the [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md).”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section. “How they were tested” is already visible. I'd follow the Mirage proof link to check which firewall behaviours the live tests covered, especially whether they verified isolation between clients.

## patches__verified__expansion__e4-qubes-extra__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-1/cut-patches__verified__expansion__e4-qubes-extra__README.md` (17 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The most important patch is for users of the opt-in Arch Linux template."
- REPLACE "contain the secret key of the template's pacman keyring master key, which `pacman` inside the template trusts." WITH "contain the master secret key trusted by the template's `pacman` keyring."
- REPLACE "With that key public, only the HTTPS transport of the mirrors still protects package installs." WITH "With that key public, only HTTPS to the mirrors protects package installs."
- REPLACE "has the self-check and the commands to re-create the keyring." WITH "has the self-check and keyring reset commands."
- REPLACE "All 12 sit outside the Qubes security bulletin bar, in" WITH "None of the 12 qualify for a Qubes security bulletin. See"
- REPLACE "What it fixes, with its rating" WITH "Fix and rating"
- REPLACE "The seven LOW patches have no security impact demonstrated, and the `panic_report` one has no DOM XSS." WITH "No security impact was demonstrated for the seven LOW patches. `panic_report` has no DOM XSS."
- REPLACE "The host `git` part of the `qubes-builderv2` patch isn't sent upstream and stays in this repository only: it needs an already compromised fetch cage, and there is no small fix." WITH "The `qubes-builderv2` host `git` fix stays in this repository: it requires an already compromised fetch cage and has no small fix."
- REPLACE "Each test failed before the patch and passed after it, in:" WITH "Each test failed before its patch and passed afterward:"
- REPLACE "Two reviews from different model families passed all 12 (`12/12 PASS`)." WITH "Two model families each reported `12/12 PASS`."
- REPLACE "Three more repositories were audited and found `CLEAN`:" WITH "Three other repositories audited `CLEAN`:"
- REPLACE "Base commit, tree after <code>git am</code> and code change of each patch" WITH "Each patch's base commit, tree after <code>git am</code> and changes"
- REPLACE "A Rust Virtio-GPU backend that is work in progress and unreleased." WITH "Unreleased Rust Virtio-GPU backend under development."
- REPLACE "Rust GUI crates that are work in progress and unreleased." WITH "Unreleased Rust GUI crates under development."
- DELETE "Build automation and webhooks."
- REPLACE "A PE validator that is work in progress (`for-review`); no security impact demonstrated." WITH "PE validator under development (`for-review`); no security impact demonstrated."
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This page catalogs 12 patches from an audit of 15 Qubes repositories. The most serious finding is that the optional Arch Linux template ships a private key that its package manager trusts. The page also records which fixes went upstream and how they were tested.

2. Users of the official R4.2 and R4.3 Arch Linux templates can't rely on package signatures alone to establish authenticity. The signing key is public, leaving HTTPS to the mirrors as their protection. No remote compromise was demonstrated. The other findings affect build infrastructure, unreleased prototypes and several optional or legacy tools.

3. The page links patches for all 12 findings and directs existing Arch Linux template users to instructions for resetting their keyrings. How the Arch patches prevent the key from being distributed again is not stated.

4. The reason for the Arch fix's design is not stated. The page does explain why the builder's host `git` fix stayed local: it assumes an already compromised fetch environment and has no small fix.

5. I'd check whether newly installed templates generate independent keys, whether existing installations still trust the published keys after the reset, and how the revocation question was resolved. I'd also want to distinguish the regression tests that failed before each fix from the general CI and lint checks.

6. I would have skimmed these sentences:

   - “None of the 12 qualify for a Qubes security bulletin.”
   - “See [advisory 53](../../../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) (`0` QSBs).”
   - “On 16 December DemiMarie asked on #712 whether it should also import a revocation for the published keys, and the audit answered the same day.”
   - “All three were open on 18 December 2026.”
   - “Advisory 53 keeps the current state.”
   - “Two model families each reported `12/12 PASS`.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section. The testing summary is already visible. I'd open “Each patch's base commit, tree after git am and changes” to check the Arch fix, then look for the actual before-and-after keyring results.
