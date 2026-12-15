# Context for the council: QubesOS/qubes-anaconda#42

Read-only copies on this host:
- qubes-anaconda at main 388f85b, with the PR heads as `pr/42` and `pr/43`: `/srv/lanes/RESUBMIT-CODE-anaconda/scratch/ref/qubes-anaconda`
- anaconda 41.35 with the 47 Qubes patches applied (one commit each): `/srv/lanes/RESUBMIT-CODE-anaconda/scratch/src/stock`
- the PR as it is today: `current-pr42.diff` and `current-pr42-commit-message.txt` next to this file

The PR has no review and no comment. Its issue, QubesOS/qubes-issues#11404, has no comment; a maintainer labelled it `C: installer`, `security`, `needs diagnosis`, `affects-4.3` on 13 Dec.

## The two places that import keys during an install

`qubesos.conf` (Source1, installed as the Qubes profile; lines 36-41):

```
[Payload]
ignored_packages = chrony
default_rpm_gpg_keys =
    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
```

`50-qubes.ks` (Source8, whole file):

```
%post

rpm --import /etc/pki/rpm-gpg/*

%end
```

`anaconda.spec.in` lines 17-26 and 433-437:

```
Source0: %{name}-%{version}.tar.bz2
Source1: qubesos.conf
Source2: anaconda-gui.json
Source3: anaconda-tui.json
Source4: QubesPlaceholder.html
Source5: QubesPlaceholderWithLinks.html
Source6: 30-qubes-templates.ks
Source7: 40-set-hostname.ks
Source8: 50-qubes.ks
Source9: 60-systemd-preset.ks
...
# Create an empty directory for post-scripts
mkdir %{buildroot}%{_datadir}/anaconda/post-scripts

# Copy Qubes OS post-install scripts
cp -r %{SOURCE6} %{SOURCE7} %{SOURCE8} %{SOURCE9} %{buildroot}%{_datadir}/anaconda/post-scripts
```

## Anaconda's own import (the patched tree)

`data/anaconda.conf` lines 129-132:

```
# GPG keys to import to RPM database by default.
# Specify paths on the installed system, each on a line.
# Substitutions for $releasever and $basearch happen automatically.
default_rpm_gpg_keys =
```

`pyanaconda/modules/payloads/payload/dnf/dnf.py` lines 458-473:

```python
    def post_install_with_tasks(self):
        """Execute post installation steps.

        :return: list of tasks
        """
        return [
            WriteRepositoriesTask(
                sysroot=conf.target.system_root,
                dnf_manager=self.dnf_manager,
                repositories=self.repositories,
                sources=self.sources,
            ),
            ImportRPMKeysTask(
                sysroot=conf.target.system_root,
                gpg_keys=conf.payload.default_rpm_gpg_keys
            ),
```

`pyanaconda/modules/payloads/payload/dnf/installation.py` lines 361-407:

```python
class ImportRPMKeysTask(Task):
    """The installation task for import of the RPM keys."""

    def __init__(self, sysroot, gpg_keys):
        """Create a new task.

        :param sysroot: a path to the system root
        :param gpg_keys: a list of gpg keys to import
        """
        super().__init__()
        self._sysroot = sysroot
        self._gpg_keys = gpg_keys

    @property
    def name(self):
        return "Import RPM keys"

    def run(self):
        """Run the task"""
        if not self._gpg_keys:
            log.debug("No GPG keys to import.")
            return

        if not os.path.exists(self._sysroot + "/usr/bin/rpm"):
            log.error(
                "Can not import GPG keys to RPM database because "
                "the 'rpm' executable is missing on the target "
                "system. The following keys were not imported:\n%s",
                "\n".join(self._gpg_keys)
            )
            return

        # Get substitutions for variables.
        # TODO: replace the interpolation with DNF once possible
        basearch = os.uname().machine
        releasever = util.get_os_release_value("VERSION_ID", sysroot=self._sysroot) or ""

        # Import GPG keys to RPM database.
        for key in self._gpg_keys:
            key = key.replace("$releasever", releasever).replace("$basearch", basearch)

            log.info("Importing GPG key to RPM database: %s", key)
            rc = util.execWithRedirect("rpm", ["--import", key], root=self._sysroot)

            if rc:
                log.error("Failed to import the GPG key.")
```

The packaged post-scripts are appended after the kickstart's own scripts, `pyanaconda/kickstart.py` lines 373-388:

```python
def appendPostScripts(ksdata):
    scripts = ""

    # Read in all the post script snippets to a single big string.
    for fn in sorted(glob.glob("/usr/share/anaconda/post-scripts/*ks")):
        f = open(fn, "r")
        scripts += f.read()
        f.close()

    # Then parse the snippets against the existing ksdata.  We can do this
    # because pykickstart allows multiple parses to save their data into a
    # single data object.  Errors parsing the scripts are a bug in anaconda,
    # so just raise an exception.
    ksparser = AnacondaKSParser(ksdata, scriptClass=AnacondaInternalScript)
    ksparser.readKickstartFromString(scripts, reset=False)
```

## Observed on a real install

Bare-metal Qubes OS 4.3.2 installed from the ISO (read-only check, 12 Dec; tracker proof `proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/baremetal-install-keys.log`):

```
$ grep "Importing GPG key" /var/log/anaconda/packaging.log
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
$ rpm -qa gpg-pubkey --qf "%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n"
e99d6ad1  Thu 10 Dec 2026 09:40:49 AM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
7f3fada4  Thu 10 Dec 2026 09:40:50 AM UTC  Qubes OS Release 4.3 Signing Key public key
b8d0b898  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Community Templates Signing Key public key
9baef944  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
1cbe626c  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Devel Host Packages Signing Key public key
$ grep VERSION_ID /etc/os-release
VERSION_ID=4.3
```

## qubes-release (the package that ships the key files)

Key files in the source tree: release4.3 has `fedora-41-primary`, `qubes-4.3-primary`, `qubes-4.3-templates-community`, `qubes-4.3-unstable`, `qubes-devel-primary`; main adds `qubes-devel-templates-community`. `%install` copies `RPM-GPG-KEY*` to `/etc/pki/rpm-gpg/`. main sets `VERSION_ID=devel`, release4.3 `VERSION_ID=4.3`.

`qubes-dom0.repo.in` (both branches): three repositories with `gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary`, and `qubes-dom0-unstable` (disabled) with `...-qubes-$releasever-unstable`. The Fedora repositories name `RPM-GPG-KEY-fedora-41-primary`.

`%posttrans` (both branches) imports `fedora-41-primary`, `qubes-4.3-primary`, `qubes-4.3-unstable` by name, five minutes after a package update, through `systemd-run`.

History: b2387d6 (marmarek, 2023-11-05) "Remove old keys. Remove them from the package, and from rpmdb on update. Then import only keys included in this package instead of all of them. Fixes QubesOS/qubes-issues#8632". 1d1a67f (2024-05-24) "Update templates-community key to R4.3 one. This one is needed here only when building installation image, qvm-template takes it later from repo-templates package." eb9fde6 (2026-07-16) "Add devel release key", QubesOS/qubes-issues#10973.

Our sibling PR QubesOS/qubes-qubes-release#38 (open, no review) removes the two keys from existing installs and stops shipping key files the release doesn't import.

## Maintainer precedents in qubes-anaconda

```
commit 7960cc5 (Marek Marczykowski-Górecki, 2024-08-12)
Update dom0 GPG key paths

QubesOS/qubes-issues#9402


diff --git a/qubesos.conf b/qubesos.conf
index d76b3c2..c391904 100644
--- a/qubesos.conf
+++ b/qubesos.conf
@@ -36,8 +36,8 @@ can_configure_network = False
 [Payload]
 ignored_packages = chrony
 default_rpm_gpg_keys =
-    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-$releasever-$basearch
-    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4-primary
+    /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
+    /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
 
 [Network]
 default_on_boot = NONE
```

```
commit 9dc9cf4 (Marek Marczykowski-Górecki, 2024-08-13)
Install kernel-latest package via "requirements" instead of post-script

The update script needed an update for DNF5 anyway, so use this occasion
to rework it.
This way it's properly included in the installation progress.

Update template copy script for DNF5 while at it.

QubesOS/qubes-issues#9402


diff --git a/40-qubes-alt-kernels.ks b/40-qubes-alt-kernels.ks
deleted file mode 100644
index 6c70ca5..0000000
--- a/40-qubes-alt-kernels.ks
+++ /dev/null
@@ -1,11 +0,0 @@
-%post --nochroot
-
-# Install kernel-latest if running not the one that is installed already
-latest=$(rpm --root=$ANA_INSTALL_PATH --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' -q kernel | sort -V | tail -1)
-running=$(uname -r)
-if [ "$latest" != "$running" ]; then
-    dnf --installroot=$ANA_INSTALL_PATH --setopt=reposdir=/etc/yum.repos.d -y install kernel-latest
-    dnf --installroot=$ANA_INSTALL_PATH --setopt=reposdir=/etc/yum.repos.d -y install kernel-latest-qubes-vm
-fi
-
-%end
diff --git a/anaconda.spec.in b/anaconda.spec.in
index 625f483..06ff40e 100644
--- a/anaconda.spec.in
+++ b/anaconda.spec.in
@@ -21,7 +21,6 @@ Source3: anaconda-tui.json
 Source4: QubesPlaceholder.html
 Source5: QubesPlaceholderWithLinks.html
 Source6: 30-qubes-templates.ks
-Source7: 40-qubes-alt-kernels.ks
 Source8: 50-qubes.ks
 Source9: 60-systemd-preset.ks
 
@@ -63,6 +62,7 @@ Patch0035: 0035-Add-support-for-fstype-in-default-partitioning-confi.patch
 Patch0036: 0036-Set-512-LUKS-sector-size-under-LVM.patch
 Patch0037: 0037-Restore-support-for-detection-of-unsupported-hardwar.patch
 Patch0038: 0038-check-for-Qubes-OS-hardware-required-features.patch
+Patch0039: 0039-Install-kernel-latest-package-via-requirements-inste.patch
 
 # Versions of required components (done so we make sure the buildrequires
 # match the requires versions of things).
@@ -422,7 +422,7 @@ mkdir %{buildroot}%{_datadir}/anaconda/addons
 mkdir %{buildroot}%{_datadir}/anaconda/post-scripts
 
 # Copy Qubes OS post-install scripts
-cp -r %{SOURCE6} %{SOURCE7} %{SOURCE8} %{SOURCE9} %{buildroot}%{_datadir}/anaconda/post-scripts
+cp -r %{SOURCE6} %{SOURCE8} %{SOURCE9} %{buildroot}%{_datadir}/anaconda/post-scripts
 
 # Inject Qubes OS documentation directly
 mkdir -p %{buildroot}%{_datadir}/anaconda/help/qubesos/en-US
```

## Other facts used in the plan

- First boot installs templates with `qvm-template install --nogpgcheck` (qubes-anaconda-addon `org_qubes_os_initial_setup/service/tasks.py:158`); `qvm-template` verifies downloads with `/etc/qubes/repo-templates/keys` in a temporary RPM database, not dom0's.
- The ISO build reads keys from the qubes-release source tree (`conf/iso-online.ks`: `--gpgkey=file:///tmp/qubes-installer/qubes-release/...`).
- Devel repository `https://yum.qubes-os.org/rdevel/current-testing/host/fc41`: 4283 packages; 18 sampled, all signed with key ID `c7abbe591cbe626c` (the devel host key).
- release4.3 of qubes-anaconda is main minus five commits (patches 0046, 0047, version bump); `qubesos.conf`, `50-qubes.ks` and the `Source` lines are identical on both.
- marmarek on QubesOS/qubes-core-admin-linux#254 (12 Dec): "For this and other qubes-dom0-update issues I would prefer another solution: 1. Make qubes-dom0-update export keys from all _enabled_ repositories ... 2. Make qubes-receive-updates use this keyring to verify package signatures." That PR was reworked that way and is open.
