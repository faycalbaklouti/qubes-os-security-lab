# Council DOCS-PATCHES-2-A2-1, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patches__verified__expansion__e1-whonix-priv-browser__README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 40 s |
| reader patches__verified__expansion__e1-whonix-priv-browser__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |
| cut patches__verified__expansion__e2-whonix-net-system__README.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 43 s |
| reader patches__verified__expansion__e2-whonix-net-system__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut patches__verified__expansion__e3-contrib-mirage__README.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 42 s |
| reader patches__verified__expansion__e3-contrib-mirage__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut patches__verified__expansion__e4-qubes-extra__README.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 41 s |
| reader patches__verified__expansion__e4-qubes-extra__README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patches__verified__expansion__e1-whonix-priv-browser__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-2/cut-patches__verified__expansion__e1-whonix-priv-browser__README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every package here is installed by default in `sys-whonix`, `anon-whonix` or both." WITH "All seven packages are installed by default in `sys-whonix`, `anon-whonix` or both."
- REPLACE "None of the seven crosses a qube boundary, so they sit outside the Qubes security bulletin bar, in" WITH "None crosses a qube boundary or qualifies for a Qubes security bulletin. See"
- REPLACE "They were tested in containers and with sanitizers only, not in a live Qubes qube." WITH "Testing used only containers and sanitizers, not a live Qubes qube."
- REPLACE "The updater hands a root-created stash directory to its sandbox account and unmounts a path that can be a symlink" WITH "The updater gives its sandbox account a root-created stash directory and may unmount a symlink"
- REPLACE "The `tcp-write-torrc` helper writes a torrc that failed validation, and the torrc parser mishandles some characters" WITH "`tcp-write-torrc` writes an invalid torrc, and the parser mishandles some characters"
- REPLACE "This audit closed both on 16 December 2026, because an earlier pull request by another contributor, `org-ai-assisted/tor-control-panel#18` (opened on 28 November), fixes the same three bugs with a more general design." WITH "This audit closed both on 16 December 2026 because another contributor's `org-ai-assisted/tor-control-panel#18` (opened 28 November) fixes the same three bugs more generally."
- REPLACE "The other six items weren't filed as public issues." WITH "The other six had no public issue filings."
- REPLACE "Each file applies with `git am --whitespace=error` onto the upstream `origin/HEAD` of 9 December 2026, as recorded in the" WITH "Each patch applies with `git am --whitespace=error` to the 9 December 2026 `origin/HEAD` listed in the"
- REPLACE "Two reviews from different model families passed all seven in round 3 (`7/7 PASS`)." WITH "Two model families each reported `7/7 PASS` in round 3."
- REPLACE "Installed versions come from the lab's Qubes 4.3.2 qubes." WITH "Installed versions are from the Qubes 4.3.2 lab."
- REPLACE "The root stage runs at package install, inside the TemplateVM." WITH "The root stage runs during package installation in the TemplateVM."
- REPLACE "The minimal fix keeps the upstream formatting and `AF_INET6` `REUSE_ADDR` / `REUSE_PORT`, and builds with GCC and Clang" WITH "The fix preserves upstream formatting and `AF_INET6` `REUSE_ADDR` / `REUSE_PORT`. It builds with GCC and Clang"
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This page collects seven patches for Whonix 18 and Kicksecure packages installed by default in Qubes. The problems stay within one qube. All seven patches passed container tests, but none was tested in a live Qubes qube.

2. Users of `sys-whonix` and `anon-whonix` have privileged helpers that act on user-controlled paths, tools that mishandle arguments or crash, and a link confirmation dialog that can skip confirmation. The Tor control panel can also write an invalid configuration.

3. The patches address unsafe path handling, incorrect mount checks, invalid Tor configuration, missing link previews, memory errors in `bindp` and directory traversal in `msgcollector`. The table describes the defects more clearly than the changes themselves.

4. Not stated. The page explains why these findings fall outside the Qubes security bulletin criteria, but not why the individual fixes take their chosen approaches.

5. I'd check which Tor control panel patch is still recommended, given the overlapping fixes. I'd also want to see whether the privileged helpers and Tor Browser still work normally in a live Whonix qube after patching.

6. I would have skimmed these sentences:

   > The other six had no public issue filings.

   > Advisory 51 keeps the current state.

   > Two model families each reported `7/7 PASS` in round 3.

   > Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.

7. There is no “Testing and verification” fold. The visible “How they were tested” section already tells me the results and their limits. I'd open “Base commit, installed version and changes by patch” to check which versions the patches cover and how each fix works.

## patches__verified__expansion__e2-whonix-net-system__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-2/cut-patches__verified__expansion__e2-whonix-net-system__README.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The main fix closes an AppArmor escape: five PAM helper scripts ran unconfined inside Whonix or Kicksecure qubes." WITH "The main fix confines five PAM helper scripts in Whonix or Kicksecure qubes."
- REPLACE "Seven patches fix tools that are mostly optional or unused on Qubes." WITH "Seven patches fix tools mostly optional or unused on Qubes."
- REPLACE "All 15 sit outside the Qubes security bulletin bar, in" WITH "None of the 15 qualifies for a Qubes security bulletin. See"
- REPLACE "The optional `corridor` gateway can forward IPv6 past its filter if forwarding is turned on later" WITH "The optional `corridor` gateway can bypass its IPv6 filter if forwarding is enabled later"
- REPLACE "The Wayland input anonymizer, which Qubes doesn't use, can hang at start and writes extra entries when a Wayland path contains a newline" WITH "The Wayland input anonymizer, unused on Qubes, can hang at startup and writes extra entries for Wayland paths containing newlines"
- REPLACE "A new swap file is readable by all users for a moment (skipped on Xen by default)" WITH "New swap files are briefly world-readable (skipped on Xen by default)"
- REPLACE "All 15 went to the Whonix and Kicksecure lead developer in an OpenPGP-encrypted mail on 10 December 2026." WITH "The Whonix and Kicksecure lead developer received all 15 by OpenPGP-encrypted mail on 10 December 2026."
- REPLACE "Another contributor confirmed the bug on current `master` on 16 December and described a different fix in the issue." WITH "On 16 December another contributor confirmed the bug on current `master` and proposed a different fix in the issue."
- REPLACE "Two reviews from different model families passed all 15 in round 3 (`15/15 PASS`)." WITH "Two model families each reported `15/15 PASS` in round 3."
- REPLACE "The audit found the other 23 of 38 repositories `CLEAN`." WITH "The other 23 of 38 repositories audited `CLEAN`."
- REPLACE "Check the files with `sha256sum -c SHA256SUMS.txt`." WITH "Run `sha256sum -c SHA256SUMS.txt`."

### Reader

1. This is an index of 15 patches from an audit of 38 Whonix and Kicksecure repositories. The main finding is an AppArmor escape through five PAM helpers. The rest concern optional tools, gateway behavior, builds, upgrades and packaging.

2. A confined process in a Whonix or Kicksecure qube can run commands outside its AppArmor profile through the five helpers. The other bugs affect users of particular tools or configurations and people building or upgrading the software. Some affected tools aren't used on Qubes.

3. The main patch confines the five PAM helpers. The other 14 patches address the individual bugs listed in the tables. Most rows describe the failure without saying how the patch fixes it.

4. Confining the helpers closes the escape because they currently run unconfined. Why the author chose a particular confinement policy, or the approaches used in the other patches, is not stated.

5. I'd check whether the new AppArmor rules still allow legitimate PAM operations and whether the tests cover all five helpers. I'd also ask which patches still apply to current upstream code, whether the alternative `kloak` fix supersedes ours, and where to find the individual before-and-after test logs.

6. I would have skimmed these sentences:

   - “See advisory 52 (`0` QSBs).”
   - “Both were open on 18 December 2026.”
   - “Advisory 52 keeps the current state.”
   - “Two model families each reported `15/15 PASS` in round 3.”
   - “The other 23 of 38 repositories audited `CLEAN`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no collapsed “Testing and verification” section. I read the visible “How they were tested” section. I'd open “Base commit, scope and changes per patch” to see what each test actually established, especially for the AppArmor fix, since none ran in a live Qubes VM.

## patches__verified__expansion__e3-contrib-mirage__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-2/cut-patches__verified__expansion__e3-contrib-mirage__README.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A DNS rule with `proto=` allows that protocol everywhere, and client qubes can reach each other through the firewall" WITH "A DNS rule with `proto=` allows that protocol everywhere. The firewall also forwards traffic between clients"
- REPLACE "The firewall and DNS hooks target legacy `iptables` chains, so the VPN qube fails closed on Qubes 4.3" WITH "Legacy `iptables` firewall and DNS hooks make the VPN qube fail closed on Qubes 4.3"
- REPLACE "The Fedora VNC units start the server without `-localhost`" WITH "Fedora VNC units omit `-localhost`"
- REPLACE "The last four have no security impact demonstrated." WITH "No security impact was demonstrated for the last four."
- REPLACE "Two model families passed all 10 patches in the final review (`10/10 PASS`)." WITH "Both model families reported `10/10 PASS` in the final review."
- REPLACE "Three more repositories audited `CLEAN`:" WITH "Three more repositories were `CLEAN`:"
- REPLACE "Both are recorded in the [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md)." WITH "See the [coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e3-contrib-mirage-coverage.md)."
- DELETE "Passes Fedora 41 `rpmbuild -bb` (`--fuzz=0`)."
- DELETE "No security impact demonstrated."

### Reader

1. This is an index of 10 tested patches from an audit of 14 repositories. It highlights two problems in the optional Mirage firewall, tracks the upstream fixes, and links to nine other patches that haven't been submitted upstream.

2. Users of the Mirage firewall can have a DNS-only rule that lets a client qube reach any address and port using the specified protocol. The firewall also forwards traffic between client qubes. Split Git users can see unverified tags and have revoked or expired keys accepted. Users of `qubes-tunnel` can lose VPN connectivity because its firewall hooks don't work with `nftables`.

3. The patches address those firewall, signature verification and VPN problems, along with seven smaller package bugs. The README lists the affected behavior, test coverage and upstream status. It doesn't explain how each patch implements its fix.

4. Not stated. The text says the audit closed its own Mirage PR in favour of #243 and #244, but doesn't explain why those implementations were preferred.

5. Does #244 address traffic between clients? Does the linked Mirage patch match the upstream changes that passed the live tests? I'd also check whether the tunnel failure affects both Qubes 4.2 and 4.3, since the introduction names both but the table names only 4.3.

6. I would have skimmed these sentences:

   - “The other seven are smaller contrib fixes.”
   - “Advisory 57 tracks these and related Mirage issues.”
   - “Both model families reported `10/10 PASS` in the final review.”
   - “Three more repositories were `CLEAN`: `qubes-rofi`, `qubes-polybar` and `qubes-contrib-configs`.”
   - “Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.”

7. There is no collapsed “Testing and verification” section. “How they were tested” is already visible. I'd open the linked Mirage proof to check which changes were tested on live Qubes and whether both firewall problems were covered.

## patches__verified__expansion__e4-qubes-extra__README.md

Cut text: `/srv/lanes/council/DOCS-PATCHES-2-A2-1/round-2/cut-patches__verified__expansion__e4-qubes-extra__README.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The opt-in Arch Linux template ships its pacman master secret key, and 11 fixes for Qubes build, signing and prototype repositories (12 patches across 15 repositories)" WITH "The opt-in Arch Linux template ships its pacman master secret key (12 patches across 15 repositories)"
- REPLACE "The official, Qubes-signed Arch Linux template packages for R4.3 and R4.2 contain the master secret key trusted by the template's `pacman` keyring." WITH "The official Qubes-signed R4.3 and R4.2 Arch Linux templates contain the master secret key their `pacman` keyring trusts."
- REPLACE "The other 11 patches fix the Qubes build and signing tools, two unreleased Rust prototypes and several small or legacy repositories." WITH "The other 11 patches cover Qubes build and signing tools, two unreleased Rust prototypes and small or legacy repositories."
- REPLACE "None of the 12 qualify for a Qubes security bulletin." WITH "None of the 12 qualify for a QSB."
- REPLACE "The template build leaves the pacman master secret key in the published image. HIGH for users of the opt-in Arch Linux template." WITH "The published image contains the pacman master secret key. HIGH for opt-in Arch Linux template users."
- DELETE "Build and signing infrastructure: "
- REPLACE "The unreleased Rust Virtio-GPU backend doesn't bound sizes that the guest controls." WITH "The unreleased Rust Virtio-GPU backend doesn't bound guest-controlled sizes."
- REPLACE "A closed device object of the legacy HID wrapper can be used after free or freed twice." WITH "The legacy HID wrapper can use a closed device after free or free it twice."
- REPLACE "The seven LOW patches have no security impact demonstrated, and `panic_report` has no DOM XSS." WITH "No security impact was demonstrated for the seven LOW patches. `panic_report` has no DOM XSS."
- REPLACE "The Arch Linux template key is filed as" WITH "The Arch Linux template key issue is"
- REPLACE "with tested re-keying commands in its first comment, and with the PGP-signed pull requests" WITH "with tested re-keying commands in the first comment and PGP-signed pull requests"
- REPLACE "On 10 December 2026 marmarek wrote on the issue:" WITH "On 10 December 2026 marmarek wrote:"
- REPLACE "The other patches weren't filed either." WITH "Neither were the other patches."
- REPLACE "A later fix of the same `install.sh` check of `qvm-create-windows-qube` is patch `02` in" WITH "A later fix for the same `qvm-create-windows-qube` `install.sh` check is patch `02` in"
- REPLACE "Each file applies with `git am --whitespace=error` onto the upstream `origin/HEAD` of 9 December 2026, as recorded in the" WITH "Each patch applies with `git am --whitespace=error` to the 9 December 2026 `origin/HEAD` in the"
- REPLACE "Each patch's base commit, tree after <code>git am</code> and changes" WITH "Base commits, trees after <code>git am</code> and changes"
- REPLACE "Unreleased Rust Virtio-GPU backend under development." WITH "Unreleased Rust Virtio-GPU backend."
- REPLACE "Unreleased Rust GUI crates under development." WITH "Unreleased Rust GUI crates."
- REPLACE "while keeping `safe.directory` and the 500-byte tag bound of upstream." WITH "keeping `safe.directory` and upstream's 500-byte tag limit."
- REPLACE "The static decoder of `qr.qubes-os.org`; no DOM XSS and no security impact demonstrated." WITH "Static decoder for `qr.qubes-os.org`; no DOM XSS or demonstrated security impact."

### Reader

1. This is an index of 12 patches from an audit of 15 Qubes repositories. The most serious finding is that the optional Arch Linux template ships the secret key its package manager trusts.

2. Users of the official R4.2 and R4.3 Arch Linux templates can no longer rely on package signatures alone to establish authenticity. The page says HTTPS to the mirrors is their remaining protection. No remote compromise was demonstrated. The other findings affect build tools, unreleased prototypes and several smaller or legacy projects.

3. The page links to patches, tested keyring reset commands and two upstream PRs for the Arch Linux issue. How those patches prevent new images from shipping the key or protect existing installations is not stated.

4. Why the Arch Linux fixes take this approach is not stated. The page explains why the builder’s host Git fix stayed local: it requires an already compromised fetch environment and has no small fix.

5. I’d check whether new installations get unique keys, whether existing installations stop trusting the published keys, and how the authors answered the revocation question. I’d also ask which patches went upstream. “Neither were the other patches” leaves that unclear. Finally, I’d want to see which regression test failed before each fix, separately from the routine CI checks.

6. I would have skimmed these sentences:
   - “See [advisory 53](../../../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md) (`0` QSBs).”
   - “All three were open on 18 December 2026.”
   - “Advisory 53 keeps the current state.”
   - “Two model families each reported `12/12 PASS`.”
   - “Three other repositories audited `CLEAN`: `qubes-gnome-software-plugin`, `qubes-release-configs` and `qubes-secpack` ([coverage ledger](../../../../verification/verified-patches/expansion/coverage-ledgers/e4-qubes-extra-coverage.md)).”

7. There’s no “Testing and verification” fold. I’d read the visible “How they were tested” section and open the review records to look for evidence that the rebuilt Arch Linux images no longer share a trusted secret key.
