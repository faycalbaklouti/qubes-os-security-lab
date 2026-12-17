# EXP-U72: what held up, with the line or check that holds it

Scope: the parts of the dom0 update chain that EXP-U1 and EXP-U1b left open. The attacker throughout is a compromised
UpdateVM, or a hostile mirror answering it, that chooses which signed packages and which bytes reach dom0.

Versions read: qubes-core-agent-linux `main` 573c5c05 and `release4.3` e1cf5585 (v4.3.48); qubes-core-admin-linux
`main` 3cddca7d (with #254, merged 15 Dec) and `release4.3` 261db2ec (v4.3.26); qubes-core-admin-client `main`
e0746d6f and `release4.3` 57a4b6c6 (v4.3.36); qubes-core-admin `main` fb2b66d8; qubes-rpm-oxide 0.2.9 (7d453a28, the
same commit on `main` and `release4.3`); qubes-linux-utils `main` 3272160c. Installed versions on a stock R4.3.2
dom0 (perf2bm, read-only queries, boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`): qubes-core-dom0-linux 4.3.26,
qubes-core-admin-client 4.3.36, qubes-rpm-oxide 0.2.9, rpm 4.20.1, rpm-sequoia 1.7.0-5, dnf5/libdnf5 <public-ip>,
createrepo_c 1.2.0, drpm 0.5.2, qubes-release 4.3-6.

Each entry says how it was checked: "read" is source reading, "metadata" is a query of the real repository metadata,
"harness" is the real code or binary run in a Fedora 41 container with dom0's rpm and rpm-sequoia, "live" is the
private nested lab (see SUMMARY.md for its record).

## 1. UpdateVM side (read)

What the UpdateVM sends to dom0 for a dom0 update is a set of files over `qubes.ReceiveUpdates`, written by
`qfile-agent` in `qubes-download-dom0-updates-finish.sh:14-24` (`main`; inline in `qubes-download-dom0-updates.sh` on
`release4.3`). Everything else it produces is its exit code and filtered terminal output. Its own `dnf` runs with
`--setopt=protected_packages=` and `--allowerasing` ("let dom0 evaluate it instead", `qubes-download-dom0-updates.sh:17-18,
78-81`), so nothing the UpdateVM resolves is trusted by dom0: dom0 builds its own repository metadata and runs its own
`dnf` (section 2). For templates the UpdateVM returns the `qubes.TemplateSearch` lines and the `qubes.TemplateDownload`
byte stream (`qvm-template-repo-query`, section 4). Inputs the UpdateVM gets from dom0 (the repository files, the keys,
the tar of dom0's RPM database, the option list) are dom0's own data; `qvm-template-repo-query:11-23` accepts only
`--enablerepo/--disablerepo/--repoid/--releasever/--refresh` and treats the rest as the package spec.

This side runs inside the attacker's domain, so a bug there is not a dom0 bug unless it changes what dom0 accepts. None
of the scripts is in the path of a dom0 check.

Proxy: none of these scripts sets or reads a proxy on either branch (no `proxy` in the three
`qubes-download-dom0-updates*.sh` files, `qvm-template-repo-query`, `qubes.TemplateSearch`, `qubes.TemplateDownload`,
nor in dom0's `dom0-updates/`). The UpdateVM downloads through its own network and dnf configuration, and nothing about
a proxy crosses to dom0. The updates proxy that templates use is covered by EXP-U6.

`qubes.repos.List`, `qubes.repos.Enable` and `qubes.repos.Disable` are dom0 services (qubes-core-admin-linux
`qubes-rpc/`, identical on `main` 3cddca7d and `release4.3` 261db2ec), not UpdateVM ones. They list and toggle dom0's
own repository files, the template repository definitions in `/etc/qubes/repo-templates` included, and Global Config
(`qubes_config/global_config/updates_handler.py`) calls them. No package in the audited repositories ships an allow
rule for them (`90-default-linux.policy`: "since those are 'deny' by default anyway, skip them"), so an UpdateVM
can't call them, and a GUI domain allowed to is trusted by design. Enable and Disable look the argument up with
`base.repos[reponame]`, so they only toggle an existing repository ID. Nothing in them reads data from the UpdateVM.

## 2. dom0 side: what a chosen package set can do

`qubes-dom0-update` (`release4.3` 4.3.26) runs, after `qubes-receive-updates` succeeded, plain
`dnf $YUM_ACTION --exclude=qubes-template-* ...` (lines 188-191, 397, 411) against
`/etc/yum.real.repos.d/qubes-cached.repo` only (`20-qubes-dom0.conf`: `reposdir=/etc/yum.real.repos.d`). The
repository metadata is made in dom0 by `createrepo_c -g /usr/share/qubes/Qubes-comps.xml` over the packages that
passed `rpmcanon` and `rpmkeys` (`qubes-receive-updates:131-135`); no metadata from the UpdateVM is ever read.
dom0's dnf5 configuration (perf2bm): `obsoletes = 1`, `best = 1`, `allow_vendor_change = 1`, global
`pkg_gpgcheck = 0` overridden by `gpgcheck = 1` in `qubes-cached.repo`, protected packages `dnf5, setup, systemd, systemd-udev,
grub2-efi-x64, grub2-tools-minimal, qubes-core-dom0, selinux-policy-targeted, sudo, grub2-pc`.

- **Signed but older packages (read, live H1, H1b).** `dnf upgrade` never picks a lower EVR and `dnf install` of an
  installed name reports it installed; downgrades happen only with the user's own `--action=downgrade`. Live: the
  stand-in served qubes-core-dom0-linux 4.3.22 and 4.3.23 to a dom0 with 4.3.26; both passed the signature checks
  and nothing was installed (`already installed`, `Nothing to do`).
- **Obsoletes (metadata, positive control).** Every `Obsoletes:` in Fedora 41 `fedora`, `updates`, `updates-testing`
  and the full `updates-archive` (83,230 builds), and in the Qubes R4.3 host repositories `current`,
  `current-testing`, `security-testing` and `unstable`, was matched with rpm's own range comparison (`rpm.ds`) against
  the 1,367 packages (1,363 names) of a stock R4.3.2 dom0: 0 matches (self-obsoletes excluded). The R4.3 template repositories
  (`templates-itl` 22 packages, `templates-community` 14, one `Obsoletes:` line each) add 0 matches too. A synthetic installed
  `apostrophe-1:2.6.3-1` is matched by `fedora-obsolete-packages` (`apostrophe < 1:2.6.3-17`) 5 times, once for each
  build that carries the entry in `fedora`, `updates`, `updates-testing` and `updates-archive`, and `R-rgdal-0:1.6.7-3` is correctly not matched by `R-rgdal < 1.6.7-3`. So no signed package that
  dom0 trusts can replace an installed package through `Obsoletes:` today. Mechanism, for the record: with
  `obsoletes = 1` and vendor change allowed (libsolv solver flags in dom0: `allowdowngrade allowvendorchange
  keepexplicitobsoletes yumobsoletes`), such a package would be installed by a routine `dnf upgrade`, so dom0 relies
  on no trusted signer shipping one. Fedora's `fedora-obsolete-packages` is the package built for exactly this
  (316 `Obsoletes:` entries in 41-15); it provides `libsolv-self-destruct-pkg()`, so libsolv lets it obsolete packages
  and never keeps it installed. Live H2 and H0a: served by the stand-in and taken into dom0's repository; the
  routine update in H2 ends with exit 0 and installs nothing, and in H0a, where the user asks for the package by
  name, dnf5 says `Nothing to do.`, because it obsoletes nothing installed. Not checked: Koji-signed builds that never reached a repository, and
  packages a user installed beyond the stock set.
- **Same-name packages from the other key (metadata).** No Fedora 41 build in `fedora`, `updates`, `updates-testing`
  or `updates-archive` has a higher EVR than a Qubes-signed package installed in dom0 (re-check of EXP-U1 E3 with
  updates-testing and the archive added). The reverse holds too: of the 1,239 Fedora-signed packages installed in
  dom0, only `libwnck3` has a namesake in any Qubes R4.3 host repository (`current-testing`), and that build does not
  outrank it (`obs/reverse.py`).
- **Provides.** `dnf upgrade` does not replace by `Provides:`; for `dnf install <name>` of a name with no package the
  UpdateVM could send another signed package providing it, and dom0's dnf shows the transaction before it runs. Design
  property, not a finding.
- **Keys.** dom0's RPM database on a fresh R4.3.2 install holds five keys (Fedora 41, Qubes 4.3 release, 4.3
  unstable, 4.3 community templates, devel host packages). That on 4.3.26 any of them is accepted for dom0 packages is
  already reported (EXP-U1-01; R1-254 and qubes-core-admin-linux#254, merged on `main` only).
- **`main`'s progress-reporting path** (`qubes-dom0-update --just-print-progress`, used by the R4.4 updater) installs
  through the update agent's libdnf5 code in dom0 (`vmupdate/agent/source/dnf/dnf5_api.py:101-165`): `add_upgrade("*")`,
  `obsoletes` on unless `--leave-obsolete`, `allow_erasing` only for the UpdateVM agent type (line 115), and
  `check_gpg_signatures()` (line 138) before `run()` (line 151). It does not set `excludepkgs = qubes-template-*`
  for dom0 (only for the UpdateVM type, line 68), unlike the script path. Template packages are not in dom0's RPM database on R4.1 and later
  and none of the R4.3 template packages obsoletes an installed dom0 package (metadata check above), so
  `upgrade "*"` does not reach one. Hardening note only.

## 3. Delta RPMs (read, harness): dom0 never applies one

- `qubes-receive-updates` accepts only `*.rpm` names (line 41) and passes every file through `rpmcanon` first.
- A real delta RPM made with `makedeltarpm` from qubes-core-dom0-linux 4.3.23 and 4.3.26 starts with the RPM lead
  magic `ED AB EE DB`. `rpmcanon --allow-old-pkgs` rejects it with `header not signed`, and `rpmkeys -K` with
  `_pkgverify_level all` says `DIGESTS SIGNATURES NOT OK` (harness log `prep-serve.log`). EXP-U1b's covered-clean says
  the rejection happens in `read_lead()`/`load_immutable()`; it actually happens at the missing header signature.
- `createrepo_c` runs without `--deltas` (line 131-135), so dom0's repository has no delta metadata.
- dnf5 and libdnf5 don't link `libdrpm` (only `createrepo_c-libs` does), their `deltarpm` option is inert, and
  `applydeltarpm` is not installed in dom0. The dnf4 Python library (`python3-dnf` 4.24) is installed in dom0 but would
  need `applydeltarpm` too.

## 4. Templates: what a template package can set in dom0 (read)

- `qvm-template` verifies the package (`rpmcanon` with only the repository's key, then `verify_rpm` with
  `_pkgverify_level all` and `RPMTAG_NAME == qubes-template-<requested>`, `qvm_template.py` `main` 781-828, 692-757)
  before `rpm2archive | tar` extracts only `./var/lib/qubes/vm-templates/<name>/` (831-878). Template RPM scriptlets
  never run.
- Every `template-*` feature comes from the verified header (`main` 1314-1337), except `template-reponame`, which is
  the repository name the UpdateVM reported. That name also picks the verification key; this is H08-01 in tracker
  advisory 25 and was not re-reported.
- `template.conf` (`qvm_template_postprocess.py` `main` 334-386, identical on `release4.3`) can set only the
  template's own features `no-monitor-layout`, `pci-e820-host`, `linux-stubdom`, `gui`, `selinux`, `gui-emulated`,
  `qrexec` (value `1` only), `net.fake-ip`, `net.fake-gateway`, `net.fake-netmask` (qubesd validates them again,
  `qubes/vm/mix/net.py:686-713`), `virt_mode` `pvh`/`hvm` (`pv` only with `--allow-pv`) and `kernel` set to none. The
  `net.fake-*` features reach the qubes based on that template through `check_with_template` (`net.py:178-202`), which
  is their purpose. The three appmenu lists become the template's own `default-menu-items`, `menu-items` and
  `netvm-menu-items`. No other qube and no global setting can be changed from the package. After that the template
  boots once for `qubes.PostInstall`, which is the normal template-to-dom0 interface.
- Robustness only, not reported: a `template.conf` line without `=` or with non-ASCII bytes makes
  `parse_template_config` raise after the qube was created (`postprocess.py:218-221`); this needs a signed package or
  `--nogpgcheck`.
- `qrexec_repoquery` (`main` 598-689) validates names, EVR, repository name, license and build time from the
  UpdateVM's search output and fails the whole query on a bad line. The downloaded size must equal the reported one,
  checked when the stream ends (`main` 744-747); that the stream is not cut off earlier is EXP-U1b-03.

## 5. rpmcanon (harness; fuzzing numbers in SUMMARY.md)

- `RawSignature::parse` (`rpm-crypto/src/signatures.rs:12-37`) asserts that librpm's `pgpPrtParams` accepts every
  signature packet rpmcanon's own OpenPGP parser accepts, with the same hash and public-key algorithm, so any parser
  disagreement there aborts rpmcanon (fail closed) and shows as a crash in the fuzzer.
- The signature header is parsed for its signatures and digests only; unknown tags are ignored
  (`rpm-parser/src/header/signature.rs:108-110`) and the output's lead and signature header are written from scratch
  (`rpm-writer/src/lib.rs:218-267`).
- Harmless, not reported: each verified package leaks about 2.6 KB of rpm-sequoia allocations (LeakSanitizer, 9
  allocations per package). rpmcanon verifies one package per process and exits.
- Harmless, not reported: neither rpmcanon nor rpm-sequoia checks the 2-byte hash prefix of the OpenPGP signature
  packet, so an UpdateVM can send byte-different copies of a signed package with the same signed content (899 of the
  907 accepted outputs differ from their seed only there). What dom0 installs is the same.
- Harmless, not reported: `rpm -qp` refuses a signature header with a bad tag 5091 value that `rpmkeys -K` accepts.
  rpmcanon writes a new signature header, so dom0 never reads that one.
