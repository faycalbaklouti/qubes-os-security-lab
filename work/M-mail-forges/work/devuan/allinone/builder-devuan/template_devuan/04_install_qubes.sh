#!/bin/bash -e
# vim: set ts=4 sw=4 sts=4 et :

if [ "$DEBUG" == "1" ]; then
    set -x
fi

# Source external scripts
# shellcheck source=template_debian/vars.sh
source "${TEMPLATE_CONTENT_DIR}/vars.sh"
# shellcheck source=template_debian/distribution.sh
source "${TEMPLATE_CONTENT_DIR}/distribution.sh"

##### '-------------------------------------------------------------------------
debug ' Installing Qubes packages'
##### '-------------------------------------------------------------------------

# If .prepared_debootstrap has not been completed, don't continue
exitOnNoFile "${INSTALL_DIR}/${TMPDIR}/.prepared_groups" "prepared_groups installation has not completed!... Exiting"

# Create system mount points
prepareChroot

# ==============================================================================
# Execute any template flavor or sub flavor 'pre' scripts
# ==============================================================================
buildStep "${0}" "pre"

if ! [ -f "${INSTALL_DIR}/${TMPDIR}/.prepared_qubes" ]; then
    #### '----------------------------------------------------------------------
    info ' Trap ERR and EXIT signals and cleanup (umount)'
    #### '----------------------------------------------------------------------
    trap cleanup ERR
    trap cleanup EXIT

    #### '----------------------------------------------------------------------
    info ' Install Qubes Repo and update'
    #### '----------------------------------------------------------------------

    aptUpdate

    #### '----------------------------------------------------------------------
    info ' Execute any distribution specific flavor or sub flavor'
    #### '----------------------------------------------------------------------
    buildStep "${0}" "${DIST_CODENAME}"

    #### '----------------------------------------------------------------------
    info ' Install Qubes packages listed in packages_qubes.list file(s)'
    #### '----------------------------------------------------------------------
    LOCAL_DEB_DIR=/home/user/localdeb
	mkdir -p "${INSTALL_DIR}/var/cache/apt/archives/qubes"
	cp -v "${LOCAL_DEB_DIR}"/*.deb "${INSTALL_DIR}/var/cache/apt/archives/qubes"

chroot_cmd /bin/bash -s <<'CHROOT_EOF'
	set -euo pipefail


	echo "local debs:"
	ls -1 /var/cache/apt/archives/*.deb || true


	find /var/cache/apt/archives -name '*.deb' -print0 | xargs -0r sha256sum || true


	#dpkg -i /var/cache/apt/archives/*.deb || true


	DEBIAN_FRONTEND="noninteractive" DEBIAN_PRIORITY="critical" DEBCONF_NOWARNINGS="yes" \
	apt-get -y install --no-install-recommends /var/cache/apt/archives/qubes/*.deb
	rm -rf /var/cache/apt/archives/qubes
	#apt-get -y -f install


	apt-get clean
CHROOT_EOF

echo "  --> Updating template fstab file..."
cat	"${INSTALLDIR}/etc/fstab"
cat > "${INSTALLDIR}/etc/fstab" <<EOF
#
# /etc/fstab: static file system information
#

# Templates Directories
/dev/mapper/dmroot /                       ext4 defaults,discard,noatime        1 1
/dev/xvdb		/rw			auto	noauto,defaults,discard	1 2
/dev/xvdc1      swap                    swap    defaults        0 0

# Template Binds
/rw/home        /home       none    noauto,bind,defaults 0 0
/rw/usrlocal    /usr/local  none    noauto,bind,defaults 0 0

# Template Customizations
tmpfs                   /dev/shm                                    tmpfs   defaults,size=1G            0 0

tmpfs /tmp tmpfs defaults,size=1G,mode=1777,relatime,nosuid,nodev,nr_inodes=262144 0 0
tmpfs /var/tmp tmpfs defaults,size=512M,mode=1777,relatime,nosuid,nodev,nr_inodes=131072 0 0

EOF
cat	"${INSTALLDIR}/etc/fstab"
#fix apt update error by /tmp native debian use systemd manager /tmp /var/tmp



echo "  --> Configuring system to our preferences..."
# add hcv0 to inittab
echo "hvc0::respawn:/sbin/getty -L hvc0 115200 vt220" >> "$INSTALLDIR"/etc/inittab




# user and groups for apline linux
# addgroup qubes	|| true
# addgroup user	|| true
# adduser -D user -G user -s /bin/bash || true
# addgroup user qubes	|| true
# addgroup user audio || true

#in devuan:
groupadd -f audio || true
usermod -a -G audio user || true




#~ chroot_cmd passwd -d user

#~ echo "  --> Set template default passwd..."

echo "devuan" | chroot_cmd passwd --stdin root 2>/dev/null || \
printf 'devuan\ndevuan\n' | chroot_cmd passwd root


echo "devuan" | chroot_cmd passwd --stdin user 2>/dev/null || \
printf 'devuan\ndevuan\n' | chroot_cmd passwd user


# create /lib/modules for qubes-kernel module mount
#~ chroot_cmd mkdir /lib/modules




# lo device
cat > "${INSTALLDIR}/etc/network/interfaces" <<EOF
auto lo
iface lo inet loopback
EOF


# enable services
echo "Add openrc service to runlevel..."
for i in networking xendriverdomain qubes-qrexec-agent qubes-db qubes-meminfo-writer qubes-sysinit qubes-core-early qubes-core qubes-gui-agent qubes-updates-proxy-forwarder; do
    chroot_cmd rc-update add $i default ||  true
done

#~ for i in eudev bootmisc.sh hostname.sh keyboard-setup.sh; do
    #~ chroot_cmd rc-update add $i sysinit || true
#~ done



    #### '----------------------------------------------------------------------
    info ' Re-update locales'
    ####   (Locales get reset during package installation sometimes)
    #### '----------------------------------------------------------------------
    updateLocale

    #### '----------------------------------------------------------------------
    info ' Default applications fixup'
    #### '----------------------------------------------------------------------
    setDefaultApplications

    #### '----------------------------------------------------------------------
    info ' Cleanup'
    #### '----------------------------------------------------------------------
    umount_all "${INSTALL_DIR}/" || true
    touch "${INSTALL_DIR}/${TMPDIR}/.prepared_qubes"
    trap - ERR EXIT
    trap
fi

# ==============================================================================
# Execute any template flavor or sub flavor 'post' scripts
# ==============================================================================
buildStep "${0}" "post"

# ==============================================================================
# Kill all processes and umount all mounts within ${INSTALL_DIR}, but not
# ${INSTALL_DIR} itself (extra '/' prevents ${INSTALL_DIR} from being umounted)
# ==============================================================================
umount_all "${INSTALL_DIR}/" || true
