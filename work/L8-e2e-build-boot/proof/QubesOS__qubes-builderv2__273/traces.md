<details><summary>Before: stock 12fc331 make iso-templates-cache accepts unsigned & Fedora-key template RPMs</summary>

```text
=== QubesOS/qubes-builderv2#273 End-to-End iso-templates-cache Signature Enforcement Proof ===
Date (UTC): 2026-12-12T11:36:27Z
Container OS: Fedora release 45 (Forty Five)
rpm-build-6.1.0-1.fc45.x86_64
rpm-sign-6.1.0-1.fc45.x86_64
dnf5-<public-ip>-3.fc45.x86_64
createrepo_c-1.2.6-1.fc45.x86_64
gnupg2-2.4.9-18.fc45.x86_64
make-4.4.1-13.fc45.x86_64
gawk-5.4.1-1.fc45.x86_64
Stock base SHA:   12fc331b832e7384ceeba902a2af6978464857cc
PR #273 head SHA: 988b6b6a5ebef0d3127759fd134e6ab34536e525
gpg: keybox '/tmp/qb273-gpg/pubring.kbx' created
gpg: /tmp/qb273-gpg/trustdb.gpg: trustdb created
gpg: directory '/tmp/qb273-gpg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/qb273-gpg/openpgp-revocs.d/690A513276322479802041B93C6385909D984DB5.rev'
gpg: revocation certificate stored as '/tmp/qb273-gpg/openpgp-revocs.d/4EAA5297542D26906C31449ACB50EAFD30FB3336.rev'
gpg: checking the trustdb

============================================================
TESTING VARIANT: stock (SHA 12fc331b832e7384ceeba902a2af6978464857cc)
============================================================
[stock] Case '1-unsigned-template-rpm': make iso-templates-cache rc=0 rpm_present_in_cache=yes
/tmp/run-stock-1-unsigned-template-rpm/Makefile.wrap:2: warning: overriding recipe for target 'iso-prepare'
/w/stock/qubesbuilder/plugins/installer/Makefile:71: warning: ignoring old recipe for target 'iso-prepare'
/tmp/run-stock-1-unsigned-template-rpm/Makefile.wrap:3: warning: overriding recipe for target 'iso-parse-kickstart'
/w/stock/qubesbuilder/plugins/installer/Makefile:115: warning: ignoring old recipe for target 'iso-parse-kickstart'
#mkdir -p /tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/ /tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp -r /tmp/run-stock-1-unsigned-template-rpm/builder/sources/repo-templates/repos/RPM-GPG-KEY-* /tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp /tmp/run-stock-1-unsigned-template-rpm/builder/sources/repo-templates/repos/qubes-templates.repo /tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/
# Adapt repo file for new dnfroot
#sed -i -e 's/$releasever/4.3/g' /tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
#sed -i 's|gpgkey *= *file://\(.*\)|gpgkey=file:///tmp/run-stock-1-unsigned-template-rpm/dnfroot\1|g' /tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
/usr/sbin/dnf-3 --installroot=/tmp/run-stock-1-unsigned-template-rpm/dnfroot --setopt=reposdir=/tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d clean all
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
0 files removed
rpmkeys --root=/tmp/run-stock-1-unsigned-template-rpm/dnfroot --import $(sed -n '/gpgkey *= *file:/{s,.*file://,,;p}' /tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/*.repo)
umask 022; /usr/sbin/dnf-3 --installroot=/tmp/run-stock-1-unsigned-template-rpm/dnfroot --setopt=reposdir=/tmp/run-stock-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d --repo=qubes-templates-itl --downloaddir=/tmp/run-stock-1-unsigned-template-rpm/installer/yum/installer/rpm --downloaddir=/tmp/run-stock-1-unsigned-template-rpm/builder/repository/templates download qubes-template-test
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
Qubes Templates ITL                             292 kB/s | 620  B     00:00    
[stock] Case '2-fedora-key-signed-template-rpm': make iso-templates-cache rc=0 rpm_present_in_cache=yes
/tmp/run-stock-2-fedora-key-signed-template-rpm/Makefile.wrap:2: warning: overriding recipe for target 'iso-prepare'
/w/stock/qubesbuilder/plugins/installer/Makefile:71: warning: ignoring old recipe for target 'iso-prepare'
/tmp/run-stock-2-fedora-key-signed-template-rpm/Makefile.wrap:3: warning: overriding recipe for target 'iso-parse-kickstart'
/w/stock/qubesbuilder/plugins/installer/Makefile:115: warning: ignoring old recipe for target 'iso-parse-kickstart'
#mkdir -p /tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/ /tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp -r /tmp/run-stock-2-fedora-key-signed-template-rpm/builder/sources/repo-templates/repos/RPM-GPG-KEY-* /tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp /tmp/run-stock-2-fedora-key-signed-template-rpm/builder/sources/repo-templates/repos/qubes-templates.repo /tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/
# Adapt repo file for new dnfroot
#sed -i -e 's/$releasever/4.3/g' /tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
#sed -i 's|gpgkey *= *file://\(.*\)|gpgkey=file:///tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot\1|g' /tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
/usr/sbin/dnf-3 --installroot=/tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot --setopt=reposdir=/tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d clean all
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
0 files removed
rpmkeys --root=/tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot --import $(sed -n '/gpgkey *= *file:/{s,.*file://,,;p}' /tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/*.repo)
umask 022; /usr/sbin/dnf-3 --installroot=/tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot --setopt=reposdir=/tmp/run-stock-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d --repo=qubes-templates-itl --downloaddir=/tmp/run-stock-2-fedora-key-signed-template-rpm/installer/yum/installer/rpm --downloaddir=/tmp/run-stock-2-fedora-key-signed-template-rpm/builder/repository/templates download qubes-template-test
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
Qubes Templates ITL                             604 kB/s | 619  B     00:00    
[stock] Case '3-qubes-key-signed-template-rpm-regression': make iso-templates-cache rc=0 rpm_present_in_cache=yes
/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/Makefile.wrap:2: warning: overriding recipe for target 'iso-prepare'
/w/stock/qubesbuilder/plugins/installer/Makefile:71: warning: ignoring old recipe for target 'iso-prepare'
/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/Makefile.wrap:3: warning: overriding recipe for target 'iso-parse-kickstart'
/w/stock/qubesbuilder/plugins/installer/Makefile:115: warning: ignoring old recipe for target 'iso-parse-kickstart'
#mkdir -p /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/ /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/qubes/repo-templates/keys/
#cp -r /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/builder/sources/repo-templates/repos/RPM-GPG-KEY-* /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/qubes/repo-templates/keys/
#cp /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/builder/sources/repo-templates/repos/qubes-templates.repo /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/
# Adapt repo file for new dnfroot
#sed -i -e 's/$releasever/4.3/g' /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/qubes-templates.repo
#sed -i 's|gpgkey *= *file://\(.*\)|gpgkey=file:///tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot\1|g' /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/qubes-templates.repo
/usr/sbin/dnf-3 --installroot=/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot --setopt=reposdir=/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d clean all
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
0 files removed
rpmkeys --root=/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot --import $(sed -n '/gpgkey *= *file:/{s,.*file://,,;p}' /tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/*.repo)
umask 022; /usr/sbin/dnf-3 --installroot=/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot --setopt=reposdir=/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d --repo=qubes-templates-itl --downloaddir=/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/installer/yum/installer/rpm --downloaddir=/tmp/run-stock-3-qubes-key-signed-template-rpm-regression/builder/repository/templates download qubes-template-test
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
Qubes Templates ITL                             604 kB/s | 618  B     00:00
```

</details>

<details><summary>After + regression: PR #273 (988b6b6) rejects unsigned & Fedora-key RPMs, accepts Qubes-key RPM</summary>

```text
=== QubesOS/qubes-builderv2#273 End-to-End iso-templates-cache Signature Enforcement Proof ===
Date (UTC): 2026-12-12T11:36:27Z
Container OS: Fedora release 45 (Forty Five)
rpm-build-6.1.0-1.fc45.x86_64
rpm-sign-6.1.0-1.fc45.x86_64
dnf5-<public-ip>-3.fc45.x86_64
createrepo_c-1.2.6-1.fc45.x86_64
gnupg2-2.4.9-18.fc45.x86_64
make-4.4.1-13.fc45.x86_64
gawk-5.4.1-1.fc45.x86_64
Stock base SHA:   12fc331b832e7384ceeba902a2af6978464857cc
PR #273 head SHA: 988b6b6a5ebef0d3127759fd134e6ab34536e525
gpg: keybox '/tmp/qb273-gpg/pubring.kbx' created
gpg: /tmp/qb273-gpg/trustdb.gpg: trustdb created
gpg: directory '/tmp/qb273-gpg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/qb273-gpg/openpgp-revocs.d/690A513276322479802041B93C6385909D984DB5.rev'
gpg: revocation certificate stored as '/tmp/qb273-gpg/openpgp-revocs.d/4EAA5297542D26906C31449ACB50EAFD30FB3336.rev'
gpg: checking the trustdb

============================================================
TESTING VARIANT: patched (SHA 988b6b6a5ebef0d3127759fd134e6ab34536e525)
============================================================
[patched] Case '1-unsigned-template-rpm': make iso-templates-cache rc=2 rpm_present_in_cache=yes
/tmp/run-patched-1-unsigned-template-rpm/Makefile.wrap:2: warning: overriding recipe for target 'iso-prepare'
/w/patched/qubesbuilder/plugins/installer/Makefile:71: warning: ignoring old recipe for target 'iso-prepare'
/tmp/run-patched-1-unsigned-template-rpm/Makefile.wrap:3: warning: overriding recipe for target 'iso-parse-kickstart'
/w/patched/qubesbuilder/plugins/installer/Makefile:115: warning: ignoring old recipe for target 'iso-parse-kickstart'
#mkdir -p /tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/ /tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp -r /tmp/run-patched-1-unsigned-template-rpm/builder/sources/repo-templates/repos/RPM-GPG-KEY-* /tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp /tmp/run-patched-1-unsigned-template-rpm/builder/sources/repo-templates/repos/qubes-templates.repo /tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/
# Adapt repo file for new dnfroot
#sed -i -e 's/$releasever/4.3/g' /tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
#sed -i 's|gpgkey *= *file://\(.*\)|gpgkey=file:///tmp/run-patched-1-unsigned-template-rpm/dnfroot\1|g' /tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
/usr/sbin/dnf-3 --installroot=/tmp/run-patched-1-unsigned-template-rpm/dnfroot --setopt=reposdir=/tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d clean all
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
0 files removed
rpmkeys --root=/tmp/run-patched-1-unsigned-template-rpm/dnfroot --import $(awk '/^\[/{r=$0} r!="[fedora]" && r!="[fedora-updates]" && sub(/^[ \t]*gpgkey *= *file:\/\//,"")' /tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d/*.repo)
umask 022; /usr/sbin/dnf-3 --installroot=/tmp/run-patched-1-unsigned-template-rpm/dnfroot --setopt=reposdir=/tmp/run-patched-1-unsigned-template-rpm/dnfroot/etc/yum.repos.d --repo=qubes-templates-itl --downloaddir=/tmp/run-patched-1-unsigned-template-rpm/installer/yum/installer/rpm --downloaddir=/tmp/run-patched-1-unsigned-template-rpm/builder/repository/templates download qubes-template-test
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
Qubes Templates ITL                             605 kB/s | 620  B     00:00    
# dnf download does not check signatures, even with gpgcheck=1
rpmkeys --root=/tmp/run-patched-1-unsigned-template-rpm/dnfroot --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -- /tmp/run-patched-1-unsigned-template-rpm/builder/repository/templates/*.rpm
/tmp/run-patched-1-unsigned-template-rpm/builder/repository/templates/qubes-template-test-4.3.0-1.noarch.rpm: digests SIGNATURES NOT OK
make: *** [/w/patched/qubesbuilder/plugins/installer/Makefile:152: iso-templates-cache] Error 1
[patched] Case '2-fedora-key-signed-template-rpm': make iso-templates-cache rc=2 rpm_present_in_cache=yes
/tmp/run-patched-2-fedora-key-signed-template-rpm/Makefile.wrap:2: warning: overriding recipe for target 'iso-prepare'
/w/patched/qubesbuilder/plugins/installer/Makefile:71: warning: ignoring old recipe for target 'iso-prepare'
/tmp/run-patched-2-fedora-key-signed-template-rpm/Makefile.wrap:3: warning: overriding recipe for target 'iso-parse-kickstart'
/w/patched/qubesbuilder/plugins/installer/Makefile:115: warning: ignoring old recipe for target 'iso-parse-kickstart'
#mkdir -p /tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/ /tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp -r /tmp/run-patched-2-fedora-key-signed-template-rpm/builder/sources/repo-templates/repos/RPM-GPG-KEY-* /tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/qubes/repo-templates/keys/
#cp /tmp/run-patched-2-fedora-key-signed-template-rpm/builder/sources/repo-templates/repos/qubes-templates.repo /tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/
# Adapt repo file for new dnfroot
#sed -i -e 's/$releasever/4.3/g' /tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
#sed -i 's|gpgkey *= *file://\(.*\)|gpgkey=file:///tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot\1|g' /tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/qubes-templates.repo
/usr/sbin/dnf-3 --installroot=/tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot --setopt=reposdir=/tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d clean all
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
0 files removed
rpmkeys --root=/tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot --import $(awk '/^\[/{r=$0} r!="[fedora]" && r!="[fedora-updates]" && sub(/^[ \t]*gpgkey *= *file:\/\//,"")' /tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d/*.repo)
umask 022; /usr/sbin/dnf-3 --installroot=/tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot --setopt=reposdir=/tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot/etc/yum.repos.d --repo=qubes-templates-itl --downloaddir=/tmp/run-patched-2-fedora-key-signed-template-rpm/installer/yum/installer/rpm --downloaddir=/tmp/run-patched-2-fedora-key-signed-template-rpm/builder/repository/templates download qubes-template-test
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
Qubes Templates ITL                             604 kB/s | 619  B     00:00    
# dnf download does not check signatures, even with gpgcheck=1
rpmkeys --root=/tmp/run-patched-2-fedora-key-signed-template-rpm/dnfroot --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -- /tmp/run-patched-2-fedora-key-signed-template-rpm/builder/repository/templates/*.rpm
/tmp/run-patched-2-fedora-key-signed-template-rpm/builder/repository/templates/qubes-template-test-4.3.0-1.noarch.rpm: digests SIGNATURES NOT OK
make: *** [/w/patched/qubesbuilder/plugins/installer/Makefile:152: iso-templates-cache] Error 1
[patched] Case '3-qubes-key-signed-template-rpm-regression': make iso-templates-cache rc=0 rpm_present_in_cache=yes
/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/Makefile.wrap:2: warning: overriding recipe for target 'iso-prepare'
/w/patched/qubesbuilder/plugins/installer/Makefile:71: warning: ignoring old recipe for target 'iso-prepare'
/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/Makefile.wrap:3: warning: overriding recipe for target 'iso-parse-kickstart'
/w/patched/qubesbuilder/plugins/installer/Makefile:115: warning: ignoring old recipe for target 'iso-parse-kickstart'
#mkdir -p /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/ /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/qubes/repo-templates/keys/
#cp -r /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/builder/sources/repo-templates/repos/RPM-GPG-KEY-* /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/qubes/repo-templates/keys/
#cp /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/builder/sources/repo-templates/repos/qubes-templates.repo /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/
# Adapt repo file for new dnfroot
#sed -i -e 's/$releasever/4.3/g' /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/qubes-templates.repo
#sed -i 's|gpgkey *= *file://\(.*\)|gpgkey=file:///tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot\1|g' /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/qubes-templates.repo
/usr/sbin/dnf-3 --installroot=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot --setopt=reposdir=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d clean all
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
0 files removed
rpmkeys --root=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot --import $(awk '/^\[/{r=$0} r!="[fedora]" && r!="[fedora-updates]" && sub(/^[ \t]*gpgkey *= *file:\/\//,"")' /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d/*.repo)
umask 022; /usr/sbin/dnf-3 --installroot=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot --setopt=reposdir=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot/etc/yum.repos.d --repo=qubes-templates-itl --downloaddir=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/installer/yum/installer/rpm --downloaddir=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/builder/repository/templates download qubes-template-test
Unable to detect release version (use '--releasever' to specify release version)
Warning: Enforcing GPG signature check globally as per active RPM security policy (see 'gpgcheck' in dnf.conf(5) for how to squelch this message)
Qubes Templates ITL                             604 kB/s | 618  B     00:00    
# dnf download does not check signatures, even with gpgcheck=1
rpmkeys --root=/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/dnfroot --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -- /tmp/run-patched-3-qubes-key-signed-template-rpm-regression/builder/repository/templates/*.rpm
/tmp/run-patched-3-qubes-key-signed-template-rpm-regression/builder/repository/templates/qubes-template-test-4.3.0-1.noarch.rpm: digests signatures OK
=== BUILDERV2 #273 ISO-TEMPLATES-CACHE PROOF COMPLETE ===
```

</details>
