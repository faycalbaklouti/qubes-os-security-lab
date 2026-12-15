# build deb for usage by devuan template
Upstream:devuan-qports

## Description
Describe how to build the deb package for devuan-qports.
Currently I use debian-minimal-template to build the devuan package for quick and easy retrieval of build-time dependencies or source code packages.

### How to use

**1) Download allinone tarball in browser or other ways and extract in any dir**

For the source code package *.tar.gz provided in upstream/deb-srctar/
1. You can modify /etc/apt/sources.list.d/qubes-r4.list and uncomment the #deb-src line to obtain it in debian template.
2. Or, like me, you can download it from the qubes github [repo](https://github.com/QubesOS/) repository using a browser.
3. In devuan template,cp allinone/upstream/deb-srctar/deb-src/qubes-r4.list and .gpg in respective dir.using ```apt source --download-only packagename``` to get source package quickly in devuan template
**don't install binary package from deb-src/qubes-r4.list(those package are built for debian)**

**2) Install build-time depends and some useful tools for build deb for usage by devuan template**

```
cd <you extract path>/allinone
```

```
sudo bash upstream/deb-srctar/00installdepends.sh
```

**3) extract and modify debian/**

some qubes packages build for debian template can directly be used in devuan
look `` allinone/upstream/deb-srctar/dontneedchange/ ``

for packages in  `` allinone/upstream/deb-srctar/needdevuan-qports/ ``

```
cp -r <devuan-qports path>/package-name/debian  <deb src code root path>/
```

**4) build deb**

```
cd <deb src code root path>/
debuild -uc -us
```
or use upstream/deb-srctar/01autobuild.sh upstream/deb-srctar/03manbuild.sh

### qubes os packages details

**1) core base packages**

qubes-linux-utils[v4.3.16](https://github.com/QubesOS/qubes-linux-utils/archive/refs/tags/v4.3.16.tar.gz)
[qubes-linux-utils](https://github.com/QubesOS/qubes-linux-utils)

qubes-core-qrexec[v4.3.12](https://github.com/QubesOS/qubes-core-qrexec/archive/refs/tags/v4.3.12.tar.gz)
[qubes-core-qrexec](https://github.com/QubesOS/qubes-core-qrexec)

qubes-core-qubesdb[v4.3.2](https://github.com/QubesOS/qubes-core-qubesdb/archive/refs/tags/v4.3.2.tar.gz)
[qubes-core-qubesdb](https://github.com/QubesOS/qubes-core-qubesdb)

qubes-core-agent[v4.3.40](https://github.com/QubesOS/qubes-core-agent-linux/archive/refs/tags/v4.3.40.tar.gz)
[qubes-core-agent](https://github.com/QubesOS/qubes-core-agent-linux)

vchan-xen[v4.2.8](https://github.com/QubesOS/qubes-core-vchan-xen/archive/refs/tags/v4.2.8.tar.gz)
[vchan-xen](https://github.com/QubesOS/qubes-core-vchan-xen)

xen-guest[v5.0.4-1](https://github.com/QubesOS/qubes-vmm-xen-guest/archive/refs/tags/v5.0.4-1.tar.gz)
[xen-guest](https://github.com/QubesOS/qubes-vmm-xen-guest)

**2) core gui packages**

qubes-gui-agent[v4.3.15](https://github.com/QubesOS/qubes-gui-agent-linux/archive/refs/tags/v4.3.15.tar.gz)
[qubes-gui-agent](https://github.com/QubesOS/qubes-gui-agent-linux)

**3) useful qubes os packages**

qubes-usb-proxy[v4.3.5](https://github.com/QubesOS/qubes-app-linux-usb-proxy/archive/refs/tags/v4.3.5.tar.gz)
[qubes-usb-proxy](https://github.com/QubesOS/qubes-app-linux-usb-proxy)

qubes-app-linux-input-proxy[v1.0.46](https://github.com/QubesOS/qubes-app-linux-input-proxy/archive/refs/tags/v1.0.46.tar.gz)
[qubes-app-linux-input-proxy](https://github.com/QubesOS/qubes-app-linux-input-proxy)

qubes-split-gpg[v2.0.81](https://github.com/QubesOS/qubes-app-linux-split-gpg/archive/refs/tags/v2.0.81.tar.gz)
[qubes-split-gpg](https://github.com/QubesOS/qubes-app-linux-split-gpg)

qubes-meta-packages[v4.3.7](https://github.com/QubesOS/qubes-meta-packages/archive/refs/tags/v4.3.7.tar.gz)
[qubes-meta-packages](https://github.com/QubesOS/qubes-meta-packages)

qubes-gui-common[v4.3.1](https://github.com/QubesOS/qubes-gui-common/archive/refs/tags/v4.3.1.tar.gz)
[qubes-gui-common](https://github.com/QubesOS/qubes-gui-common)

qubes-repo-templates[R4.3.0](https://github.com/QubesOS/qubes-repo-templates/archive/refs/tags/R4.3.0.tar.gz)
[qubes-repo-templates](https://github.com/QubesOS/qubes-repo-templates)

some packages details
  * qubes-libvchan-xen - libvchan library dependency
  * qubes-db-vm - qubes-db package
  * qubes-vm-utils - qubes-meminfo-writer service package
  * qubes-vm-core - Core init.d / qubes scripts
  * qubes-vm-gui - GUI agent
  * qubes-vm-qrexec - qrexec agent
  * qubes-gpg-split - The Qubes service for secure gpg separation
  * qubes-usb-proxy - passthrough USB device between qubes
  * qubes-meta-packages - Meta package that pulls everything when added to world
  * qubes-repo-templates - Repository definition for Qubes OS VM template packages
  * xen-utils-guest - Xen administrative tools - guest files

