<details><summary>Before: stock 12fc331 qb package sign & publish on example-advanced (host-fc41)</summary>

```text
=== QubesOS/qubes-builderv2#272 End-to-End sign_rpm + publish_rpm Proof ===
Date (UTC): 2026-12-12T10:24:51Z
Container OS: Fedora release 45 (Forty Five)
rpm-build-6.1.0-1.fc45.x86_64
rpm-sign-6.1.0-1.fc45.x86_64
createrepo_c-1.2.6-1.fc45.x86_64
gnupg2-2.4.9-18.fc45.x86_64
python3-3.15.2-1.fc45.x86_64
Stock base SHA:   12fc331b832e7384ceeba902a2af6978464857cc
PR #272 head SHA: 5577325734ef9b618207d218a3224f7bf8f7345b
gpg: keybox '/tmp/qb-gpg/pubring.kbx' created
gpg: /tmp/qb-gpg/trustdb.gpg: trustdb created
gpg: directory '/tmp/qb-gpg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/qb-gpg/openpgp-revocs.d/460212266CB009DD931886EF7C889A2734A740C5.rev'
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
Signing GPG key fingerprint: 460212266CB009DD931886EF7C889A2734A740C5

============================================================
TESTING VARIANT: stock
============================================================
[stock] Case A (path traversal '../../../../../../../host-secret.txt' in .buildinfo): qb sign rc=0 host_file_signed=YES_HOST_FILE_HASHED_AND_SIGNED
[stock] Case B (missing file in .buildinfo): qb sign rc=0
[stock] Case C (symlink in build dir): qb sign rc=0 symlink_target_signed=YES_SYMLINK_TARGET_HASHED_AND_SIGNED
[stock] Case D (dotfile '.hidden.rpm' in .buildinfo): qb sign rc=0
10:29:05 [qb] Running stages: sign
10:29:06 [qb.fetch.example-advanced] Log file: /tmp/art-stock-ok/logs/20261212T102905-example-advanced.log
10:29:06 [qb.fetch.example-advanced] example-advanced: file 9FA64B92F95E706BF28E2CA6484010B5CDC576E2 already downloaded. Skipping.
10:29:06 [qb.chroot_rpm.host-fc41] host-fedora-41.x86_64: Re-using existing cache. Use --force to force cleanup and recreation.
10:29:06 [qb.source_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102905-example-advanced-host-fc41.log
10:29:06 [qb.source_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:06 [qb.source_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already prepared source. Skipping.
10:29:06 [qb.build_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102905-example-advanced-host-fc41.log
10:29:06 [qb.build_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:07 [qb.build_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already built source. Skipping.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102905-example-advanced-host-fc41.log
10:29:07 [qb.sign_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', 'mkdir -p /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5&&gpg --armor --export 460212266CB009DD931886EF7C889A2734A740C5 > /tmp/tmp_lkj_c6g/460212266CB009DD931886EF7C889A2734A740C5.asc&&rpmkeys --dbpath=/tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --import /tmp/tmp_lkj_c6g/460212266CB009DD931886EF7C889A2734A740C5.asc']'.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Cleaning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.noarch.rpm'.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm']'.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:07 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.src.rpm'.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm']'.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:07 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:07 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:08 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Provisioning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:08 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.noarch.rpm'.
10:29:08 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm']'.
10:29:08 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:08 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:08 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm'.
10:29:08 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm']'.
10:29:08 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:08 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:09 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.src.rpm'.
10:29:09 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm']'.
10:29:09 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:09 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:09 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:09 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/127633407315472a1e63772/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:09 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Provisioning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:10 [qb] Running stages: sign
10:29:11 [qb.fetch.example-advanced] Log file: /tmp/art-stock-ok/logs/20261212T102910-example-advanced.log
10:29:11 [qb.fetch.example-advanced] example-advanced: file 9FA64B92F95E706BF28E2CA6484010B5CDC576E2 already downloaded. Skipping.
10:29:11 [qb.chroot_rpm.host-fc41] host-fedora-41.x86_64: Re-using existing cache. Use --force to force cleanup and recreation.
10:29:11 [qb.source_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102910-example-advanced-host-fc41.log
10:29:11 [qb.source_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:11 [qb.source_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already prepared source. Skipping.
10:29:11 [qb.build_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102910-example-advanced-host-fc41.log
10:29:11 [qb.build_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:12 [qb.build_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already built source. Skipping.
10:29:12 [qb.sign_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102910-example-advanced-host-fc41.log
10:29:12 [qb.sign_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:12 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', 'mkdir -p /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5&&gpg --armor --export 460212266CB009DD931886EF7C889A2734A740C5 > /tmp/tmpcofxq7su/460212266CB009DD931886EF7C889A2734A740C5.asc&&rpmkeys --dbpath=/tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --import /tmp/tmpcofxq7su/460212266CB009DD931886EF7C889A2734A740C5.asc']'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Cleaning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.noarch.rpm'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm']'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.src.rpm'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm']'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Provisioning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.noarch.rpm'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm']'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm']'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.src.rpm'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm']'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:13 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:13 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1324941662981286eda398f/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:14 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Provisioning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:15 [qb] Running stages: publish
10:29:16 [qb.fetch.example-advanced] Log file: /tmp/art-stock-ok/logs/20261212T102914-example-advanced.log
10:29:16 [qb.fetch.example-advanced] example-advanced: file 9FA64B92F95E706BF28E2CA6484010B5CDC576E2 already downloaded. Skipping.
10:29:16 [qb.chroot_rpm.host-fc41] host-fedora-41.x86_64: Re-using existing cache. Use --force to force cleanup and recreation.
10:29:16 [qb.source_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102914-example-advanced-host-fc41.log
10:29:16 [qb.source_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:17 [qb.source_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already prepared source. Skipping.
10:29:17 [qb.build_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102914-example-advanced-host-fc41.log
10:29:17 [qb.build_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:17 [qb.build_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already built source. Skipping.
10:29:17 [qb.sign_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102914-example-advanced-host-fc41.log
10:29:17 [qb.sign_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', 'mkdir -p /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5&&gpg --armor --export 460212266CB009DD931886EF7C889A2734A740C5 > /tmp/tmpnysqxqkj/460212266CB009DD931886EF7C889A2734A740C5.asc&&rpmkeys --dbpath=/tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --import /tmp/tmpnysqxqkj/460212266CB009DD931886EF7C889A2734A740C5.asc']'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Cleaning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.noarch.rpm'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm']'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.src.rpm'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm']'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Provisioning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.noarch.rpm'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm']'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm']'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.src.rpm'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm']'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:18 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:18 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/1240142626209445bbdd5a0/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:19 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Provisioning local repository '/tmp/art-stock-ok/repository/host-fc41'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102914-example-advanced-host-fc41.log
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] Cannot find /tmp/art-stock-ok/sources/qubes-release/comps/comps-host.xml. Have you added qubes-release to components?
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/1240142626686248c7c2668/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/publish_rpm/scripts/create-skeleton r4.3 host fc41 /tmp/art-stock-ok/repository-publish/rpm /tmp/art-stock-ok/sources/qubes-release/comps/comps-host.xml']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Publishing RPMs to 'current-testing'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Verifying signatures.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262619664142336ea/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm --check-only']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262619664142336ea/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm --check-only']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Updating metadata.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262667344bb7c82c1/builder to run '['bash', '-c', 'cd /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41&&createrepo_c --update .']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk started
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk done - 2 packages
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Loaded information about 0 packages
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Temporary output repo path: ./.repodata/
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool started (with 5 workers)
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool finished
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Signing metadata.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262667344bb7c82c1/builder to run '['bash', '-c', 'gpg --batch --no-tty --yes --detach-sign --armor -u 460212266CB009DD931886EF7C889A2734A740C5 /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.asc']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] Creating metalink for /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262667344bb7c82c1/builder to run '['bash', '-c', 'python3 /w/stock/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-stock-ok/repository-publish/rpm -- /w/stock/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] python3: can't open file '/w/stock/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py': [Errno 2] No such file or directory
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Failed to create metalink for '/tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml': Failed to run '['bash', '-c', 'python3 /w/stock/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-stock-ok/repository-publish/rpm -- /w/stock/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']' (status=2).
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Publishing RPMs to 'current-testing'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Verifying signatures.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262619664142336ea/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm --check-only']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262619664142336ea/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm --check-only']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/124014262619664142336ea/builder to run '['bash', '-c', '/w/stock/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-stock-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-stock-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm --check-only']'.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Updating metadata.
10:29:19 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/1240142636837441fdaa6a8/builder to run '['bash', '-c', 'cd /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41&&createrepo_c --update .']'.
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk started
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk done - 5 packages
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Loaded information about 0 packages
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Temporary output repo path: ./.repodata/
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool started (with 5 workers)
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool finished
10:29:20 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Signing metadata.
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/1240142636837441fdaa6a8/builder to run '['bash', '-c', 'gpg --batch --no-tty --yes --detach-sign --armor -u 460212266CB009DD931886EF7C889A2734A740C5 /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.asc']'.
10:29:20 [qb.publish_rpm.example-advanced.host-fc41] Creating metalink for /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/1240142636837441fdaa6a8/builder to run '['bash', '-c', 'python3 /w/stock/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-stock-ok/repository-publish/rpm -- /w/stock/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']'.
10:29:20 [qb.publish_rpm.example-advanced.host-fc41.publish] python3: can't open file '/w/stock/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py': [Errno 2] No such file or directory
10:29:20 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Failed to create metalink for '/tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml': Failed to run '['bash', '-c', 'python3 /w/stock/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-stock-ok/repository-publish/rpm -- /w/stock/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']' (status=2).
10:29:20 [qb.publish_rpm.host-fc41] Log file: /tmp/art-stock-ok/logs/20261212T102914-host-fc41.log
gpg: Signature made Sat Dec 12 10:29:18 2026 UTC
gpg:                using RSA key 460212266CB009DD931886EF7C889A2734A740C5
gpg: Good signature from "Qubes Builder E2E <builder@qubes.local>" [ultimate]
gpg: Signature made Sat Dec 12 10:29:20 2026 UTC
gpg:                using RSA key 460212266CB009DD931886EF7C889A2734A740C5
gpg: Good signature from "Qubes Builder E2E <builder@qubes.local>" [ultimate]
/tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm: digests signatures OK
/tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-dom0-1.0.4-1.fc41.src.rpm: digests signatures OK
/tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm: digests signatures OK
/tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-1.0.4-1.fc41.src.rpm: digests signatures OK
/tmp/art-stock-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm: digests signatures OK
[stock] REGRESSION normal sign + re-sign + publish + rpmkeys --checksig: PASS
```

</details>

<details><summary>After + regression: PR #272 (5577325) qb package sign, re-sign & publish</summary>

```text
=== QubesOS/qubes-builderv2#272 End-to-End sign_rpm + publish_rpm Proof ===
Date (UTC): 2026-12-12T10:24:51Z
Container OS: Fedora release 45 (Forty Five)
rpm-build-6.1.0-1.fc45.x86_64
rpm-sign-6.1.0-1.fc45.x86_64
createrepo_c-1.2.6-1.fc45.x86_64
gnupg2-2.4.9-18.fc45.x86_64
python3-3.15.2-1.fc45.x86_64
Stock base SHA:   12fc331b832e7384ceeba902a2af6978464857cc
PR #272 head SHA: 5577325734ef9b618207d218a3224f7bf8f7345b
gpg: keybox '/tmp/qb-gpg/pubring.kbx' created
gpg: /tmp/qb-gpg/trustdb.gpg: trustdb created
gpg: directory '/tmp/qb-gpg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/qb-gpg/openpgp-revocs.d/460212266CB009DD931886EF7C889A2734A740C5.rev'
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
Signing GPG key fingerprint: 460212266CB009DD931886EF7C889A2734A740C5

============================================================
TESTING VARIANT: patched
============================================================
[patched] Case A (path traversal '../../../../../../../host-secret.txt' in .buildinfo): qb sign rc=1 host_file_signed=no
10:29:24 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: invalid file name in buildinfo: '../../../../../../../host-secret.txt'
10:29:24 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-trav/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[patched] Case B (missing file in .buildinfo): qb sign rc=1
10:29:29 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: 'missing-subpkg.rpm' is not a regular file in /tmp/art-patched-miss/components/example-advanced/1.0.4-1/host-fc41/build/rpm
10:29:29 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-miss/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[patched] Case C (symlink in build dir): qb sign rc=1 symlink_target_signed=no
10:29:32 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: 'sneaky.rpm' is not a regular file in /tmp/art-patched-sym/components/example-advanced/1.0.4-1/host-fc41/build/rpm
10:29:32 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-sym/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[patched] Case D (dotfile '.hidden.rpm' in .buildinfo): qb sign rc=1
10:29:36 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: invalid file name in buildinfo: '.hidden.rpm'
10:29:36 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-dot/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
10:29:37 [qb] Running stages: sign
10:29:38 [qb.fetch.example-advanced] Log file: /tmp/art-patched-ok/logs/20261212T102937-example-advanced.log
10:29:38 [qb.fetch.example-advanced] example-advanced: file 9FA64B92F95E706BF28E2CA6484010B5CDC576E2 already downloaded. Skipping.
10:29:38 [qb.chroot_rpm.host-fc41] host-fedora-41.x86_64: Re-using existing cache. Use --force to force cleanup and recreation.
10:29:38 [qb.source_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102937-example-advanced-host-fc41.log
10:29:38 [qb.source_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:38 [qb.source_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already prepared source. Skipping.
10:29:38 [qb.build_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102937-example-advanced-host-fc41.log
10:29:38 [qb.build_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:38 [qb.build_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already built source. Skipping.
10:29:38 [qb.sign_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102937-example-advanced-host-fc41.log
10:29:38 [qb.sign_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', 'mkdir -p /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5&&gpg --armor --export 460212266CB009DD931886EF7C889A2734A740C5 > /tmp/tmpaprv0l0c/460212266CB009DD931886EF7C889A2734A740C5.asc&&rpmkeys --dbpath=/tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --import /tmp/tmpaprv0l0c/460212266CB009DD931886EF7C889A2734A740C5.asc']'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Cleaning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.noarch.rpm'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm']'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:39 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.src.rpm'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm']'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:39 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Provisioning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.noarch.rpm'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm']'.
10:29:39 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:40 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm'.
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm']'.
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:40 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.src.rpm'.
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm']'.
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] warning: Could not set GPG_TTY to stdin: Inappropriate ioctl for device
10:29:40 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:40 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/137824790564368f9ecad82/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:40 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Provisioning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:41 [qb] Running stages: sign
10:29:41 [qb.fetch.example-advanced] Log file: /tmp/art-patched-ok/logs/20261212T102941-example-advanced.log
10:29:41 [qb.fetch.example-advanced] example-advanced: file 9FA64B92F95E706BF28E2CA6484010B5CDC576E2 already downloaded. Skipping.
10:29:42 [qb.chroot_rpm.host-fc41] host-fedora-41.x86_64: Re-using existing cache. Use --force to force cleanup and recreation.
10:29:42 [qb.source_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102941-example-advanced-host-fc41.log
10:29:42 [qb.source_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:42 [qb.source_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already prepared source. Skipping.
10:29:42 [qb.build_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102941-example-advanced-host-fc41.log
10:29:42 [qb.build_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:42 [qb.build_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already built source. Skipping.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102941-example-advanced-host-fc41.log
10:29:42 [qb.sign_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:42 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', 'mkdir -p /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5&&gpg --armor --export 460212266CB009DD931886EF7C889A2734A740C5 > /tmp/tmpw9l2bb5z/460212266CB009DD931886EF7C889A2734A740C5.asc&&rpmkeys --dbpath=/tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --import /tmp/tmpw9l2bb5z/460212266CB009DD931886EF7C889A2734A740C5.asc']'.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Cleaning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.noarch.rpm'.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm']'.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:42 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.src.rpm'.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm']'.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:42 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:42 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Provisioning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.noarch.rpm'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm']'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:43 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm']'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:43 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.src.rpm'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm']'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:43 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/13770836638465690cf365c/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:43 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Provisioning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:45 [qb] Running stages: publish
10:29:45 [qb.fetch.example-advanced] Log file: /tmp/art-patched-ok/logs/20261212T102944-example-advanced.log
10:29:45 [qb.fetch.example-advanced] example-advanced: file 9FA64B92F95E706BF28E2CA6484010B5CDC576E2 already downloaded. Skipping.
10:29:45 [qb.chroot_rpm.host-fc41] host-fedora-41.x86_64: Re-using existing cache. Use --force to force cleanup and recreation.
10:29:45 [qb.source_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102944-example-advanced-host-fc41.log
10:29:45 [qb.source_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:45 [qb.source_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already prepared source. Skipping.
10:29:45 [qb.build_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102944-example-advanced-host-fc41.log
10:29:45 [qb.build_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:45 [qb.build_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Source hash is the same than already built source. Skipping.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102944-example-advanced-host-fc41.log
10:29:45 [qb.sign_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:45 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', 'mkdir -p /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5&&gpg --armor --export 460212266CB009DD931886EF7C889A2734A740C5 > /tmp/tmpdkda6g4t/460212266CB009DD931886EF7C889A2734A740C5.asc&&rpmkeys --dbpath=/tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --import /tmp/tmpdkda6g4t/460212266CB009DD931886EF7C889A2734A740C5.asc']'.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Cleaning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.noarch.rpm'.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm']'.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:45 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.src.rpm'.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm']'.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-dom0-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:45 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Signing 'qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:45 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Provisioning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.noarch.rpm'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm']'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:46 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm']'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm has already a valid signature. Skipping...
10:29:46 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.src.rpm'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm']'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41.sign] INFO: qubes-example-data-1.0.4-1.fc41.src.rpm has already a valid signature. Skipping...
10:29:46 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Signing 'qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41.sign] Using executor local:/tmp/qb-local/12326764683752054c3fd43/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']'.
10:29:46 [qb.sign_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Provisioning local repository '/tmp/art-patched-ok/repository/host-fc41'.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102944-example-advanced-host-fc41.log
10:29:46 [qb.publish_rpm.example-advanced.host-fc41] dependency 'example-advanced' (commit hash: 1efbdd57956161de9d6a881e73f9cb197a237230)
10:29:46 [qb.publish_rpm.example-advanced.host-fc41] Cannot find /tmp/art-patched-ok/sources/qubes-release/comps/comps-host.xml. Have you added qubes-release to components?
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646885200cb23aece/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/publish_rpm/scripts/create-skeleton r4.3 host fc41 /tmp/art-patched-ok/repository-publish/rpm /tmp/art-patched-ok/sources/qubes-release/comps/comps-host.xml']'.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Publishing RPMs to 'current-testing'.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-dom0.spec: Verifying signatures.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646836240d611c4c1/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm --check-only']'.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646836240d611c4c1/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-dom0-1.0.4-1.fc41.src.rpm --check-only']'.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Updating metadata.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646883920df7c587a/builder to run '['bash', '-c', 'cd /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41&&createrepo_c --update .']'.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk started
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk done - 2 packages
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Loaded information about 0 packages
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Temporary output repo path: ./.repodata/
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool started (with 5 workers)
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool finished
10:29:46 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Signing metadata.
10:29:46 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646883920df7c587a/builder to run '['bash', '-c', 'gpg --batch --no-tty --yes --detach-sign --armor -u 460212266CB009DD931886EF7C889A2734A740C5 /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.asc']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] Creating metalink for /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646883920df7c587a/builder to run '['bash', '-c', 'python3 /w/patched/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-patched-ok/repository-publish/rpm -- /w/patched/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] python3: can't open file '/w/patched/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py': [Errno 2] No such file or directory
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Failed to create metalink for '/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml': Failed to run '['bash', '-c', 'python3 /w/patched/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-patched-ok/repository-publish/rpm -- /w/patched/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']' (status=2).
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Publishing RPMs to 'current-testing'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Verifying signatures.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646836240d611c4c1/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm --check-only']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646836240d611c4c1/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm --check-only']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267646836240d611c4c1/builder to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/sign-rpm --sign-key 460212266CB009DD931886EF7C889A2734A740C5 --db-path /tmp/art-patched-ok/rpmdb/460212266CB009DD931886EF7C889A2734A740C5 --rpm /tmp/art-patched-ok/components/example-advanced/1.0.4-1/host-fc41/prep/qubes-example-data-1.0.4-1.fc41.src.rpm --check-only']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Updating metadata.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267647900320ff9c6e19/builder to run '['bash', '-c', 'cd /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41&&createrepo_c --update .']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk started
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Directory walk done - 5 packages
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Loaded information about 0 packages
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Temporary output repo path: ./.repodata/
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool started (with 5 workers)
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Pool finished
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Signing metadata.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267647900320ff9c6e19/builder to run '['bash', '-c', 'gpg --batch --no-tty --yes --detach-sign --armor -u 460212266CB009DD931886EF7C889A2734A740C5 /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.asc']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] Creating metalink for /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] Using executor local:/tmp/qb-local/123267647900320ff9c6e19/builder to run '['bash', '-c', 'python3 /w/patched/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-patched-ok/repository-publish/rpm -- /w/patched/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']'.
10:29:47 [qb.publish_rpm.example-advanced.host-fc41.publish] python3: can't open file '/w/patched/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py': [Errno 2] No such file or directory
10:29:47 [qb.publish_rpm.example-advanced.host-fc41] example-advanced:host-fedora-41.x86_64: Failed to create metalink for '/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml': Failed to run '['bash', '-c', 'python3 /w/patched/qubesbuilder/plugins/publish/mirrors/qubesmirror/metalink.py -b /tmp/art-patched-ok/repository-publish/rpm -- /w/patched/qubesbuilder/plugins/publish_rpm/mirrors.list /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml > /tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/repodata/repomd.xml.metalink']' (status=2).
10:29:47 [qb.publish_rpm.host-fc41] Log file: /tmp/art-patched-ok/logs/20261212T102944-host-fc41.log
gpg: Signature made Sat Dec 12 10:29:46 2026 UTC
gpg:                using RSA key 460212266CB009DD931886EF7C889A2734A740C5
gpg: Good signature from "Qubes Builder E2E <builder@qubes.local>" [ultimate]
gpg: Signature made Sat Dec 12 10:29:47 2026 UTC
gpg:                using RSA key 460212266CB009DD931886EF7C889A2734A740C5
gpg: Good signature from "Qubes Builder E2E <builder@qubes.local>" [ultimate]
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-dom0-1.0.4-1.fc41.src.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-1.0.4-1.fc41.src.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm: digests signatures OK
[patched] REGRESSION normal sign + re-sign + publish + rpmkeys --checksig: PASS
```

</details>
