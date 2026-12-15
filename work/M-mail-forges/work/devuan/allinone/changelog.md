/****************************************************************************************************/
2026.06.23

1.update package in upstream/deb-srctar/needdevuan-qports/ :

["qubes-core-agent-linux"]="v4.3.45"->"v4.3.46"

["qubes-gui-agent"]="v4.3.17"->"v4.3.18"



/****************************************************************************************************/
2026.06.23

1.update package in upstream/deb-srctar/needdevuan-qports/ :

["qubes-core-qubesdb"]="v4.3.2"->"v4.3.3"

2.update in upstream/deb-srctar/:

update builddeb.md

add deb-src(.gpg and sourcelist copy from debian template) in upstream/deb-srctar/deb-src

using ```apt source --download-only packagename``` to download source package quickly in devuan template
**don't install binary package from deb-src/qubes-r4.list(those package are built for debian)**



/****************************************************************************************************/
2026.06.09

1.update package in upstream/deb-srctar/needdevuan-qports/ :

["qubes-core-agent-linux"]="v4.3.42"->"v4.3.45"

["qubes-usb-proxy"]="v4.3.5"->"v4.3.6"

["qubes-gui-agent"]="v4.3.16"->"v4.3.17"


2.change build Depends for devuan such as libsystemd-dev->libelogind-dev
make deb can be build in devuan now!

3.add pam files when build in devuan

4.add some .sh make build easier


/****************************************************************************************************/

2026.05.22

1.update package in upstream/deb-srctar/needdevuan-qports/ :

["qubes-core-agent-linux"]="v4.3.41"->"v4.3.42"

2.modify file in builder-devuan/ :

builder-devuan/builder.conf : rename template -> devuan6-minimal

builder-devuan/template_devuan/packages.list : remove **xterm** in built template

3.modify pipewire-qubes in devuan-qports/qubes-vm-gui/

4.add some files in post-install-sh/ for custom minimal template after install (please use cloned template)

/****************************************************************************************************/

2026.05.11

1.update package in upstream/deb-srctar/needdevuan-qports/ :

["qubes-core-agent-linux"]="v4.3.40"->"v4.3.41"

2.changes in devuan-qports/qubes-vm-core/debian/ :

add: .openrc
{
	qubes-setup-minimal-vm
}

remove: .openrc
{
	qubes-core-netvm
}


/****************************************************************************************************/

2026.05.10

1.update package in upstream/deb-srctar/needdevuan-qports/ :

["qubes-app-linux-split-gpg"]="v2.0.81"->"v2.0.84"

["qubes-gui-agent-linux"]="v4.3.15"->"v4.3.16"

["qubes-linux-utils"]="v4.3.16"->"v4.3.17"

2.add new package in upstream/deb-srctar/dontneedchange/ :

["qubes-app-linux-pdf-converter"]="v2.1.26"

["qubes-app-linux-img-converter"]="v1.2.19"

["qubes-app-shutdown-idle"]="v1.0.13"

**qubes-app-shutdown-idle:**

change timeout : /lib/python3/dist-packages/qubesidle/idleness_monitor.py

start service : qvm-features <qube> service.shutdown-idle 1

3.add postinst:
enable openrc service aftere install:

qubes-input-sender

qubes-core-agent-networking


/****************************************************************************************************/

2026.05.04

1.make sys-firewall work :

changes in devuan-qports/qubes-vm-core/debian/ :

add: .openrc
{
	qubes-updates-proxy
	qubes-core-netvm
	qubes-antispoof
	qubes-firewall
	qubes-network-uplink
	qubes-network
	qubes-iptables
}

add udev-qubes-network.rules

appvm like sys-firewall based on devuan template work

2.rebuilt upstream/deb-srctarneeddevuan-qports/* source and packaged it as .deb in allinone/qubes-builderpack/alldeb/

3.add some .sh for build in upstream/deb-srctar/

4.update 00README.MD 02README.MD

/****************************************************************************************************/

2026.05.01

1.make sys-usb work :

change devuan-qports/qubes-input-proxy/debian/qubes-input-sender.openrc,appvm like sys-usb based on devuan template
can use usb mouse and keyboard.

2.rebuilt upstream/deb-srctarneeddevuan-qports/* source and packaged it as .deb in allinone/qubes-builderpack/alldeb/

3.add some .sh for build in upstream/deb-srctar/

4.update 00README.MD 02README.MD

/****************************************************************************************************/

2026.04.29

1.changes in devuan-qports/qubes-vm-gui/debian/ ：

  add pipewire.desktop pipewire-launcher.sh pipewireset.sh

  have a try to fix appvm no sound with pipewire-qubes pipewire pipewire-pulse wireplumber

2.rebuilt upstream/deb-srctarneeddevuan-qports/* source and packaged it as .deb in allinone/qubes-builderpack/alldeb/

3.update 00README.MD 02README.MD
