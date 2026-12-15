#!/bin/bash --
check () { :; }

# called by dracut --print-cmdline: rd.qubes.lvm_device= options for the PVs of
# the volume groups the host boots from, taken from the LVM devices file
cmdline () {
    local _devices_file="$dracutsysrootdir/etc/lvm/devices/system.devices"
    local _dev _dm _vg _pvid _field _idtype _idname _part _crypt _name _out=''
    local -a _fields
    local -A _vgs=()

    [[ -r $_devices_file ]] || return 0
    for _dev in "${!host_fs_types[@]}"; do
        _dm=/sys/block/${_dev#/dev/}/dm
        [[ -e $_dm/uuid ]] || continue
        [[ $(< "$_dm/uuid") == LVM-* ]] || continue
        unset DM_VG_NAME
        eval "$(dmsetup splitname --nameprefixes --noheadings --rows "$(< "$_dm/name")" 2> /dev/null)"
        [[ $DM_VG_NAME ]] && _vgs[$DM_VG_NAME]=1
    done
    for _vg in "${!_vgs[@]}"; do
        for _pvid in $(lvm pvs --noheadings -o pv_uuid -S "vg_name=$_vg" 2> /dev/null); do
            _idtype='' _idname='' _part=''
            read -r -a _fields < <(grep -m1 -E "(^|[[:space:]])PVID=${_pvid//-/}([[:space:]]|$)" "$_devices_file")
            for _field in "${_fields[@]}"; do
                case $_field in
                    IDTYPE=*) _idtype=${_field#IDTYPE=} ;;
                    IDNAME=*) _idname=${_field#IDNAME=} ;;
                    PART=*) _part=${_field#PART=} ;;
                esac
            done
            if [[ $_idtype == crypt_uuid ]]; then
                # CRYPT-LUKS2-<hex UUID>-<mapping name>; a generic initramfs
                # opens LUKS as luks-<UUID> (rd.luks.uuid=), so another
                # mapping name would not match there
                _crypt=${_idname#CRYPT-*-}
                _name=${_crypt#*-}
                [[ ${_name//-/} == "luks${_crypt%%-*}" ]] || _idname=''
            fi
            # all PVs or none: an incomplete list would hide part of the VG
            if [[ ! $_idname ]] || [[ $_idtype == devname ]]; then
                dwarn "qubes-udev: no stable LVM device ID for PV $_pvid of VG $_vg, not printing rd.qubes.lvm_device="
                return 0
            fi
            _out+=" rd.qubes.lvm_device=$_idtype:$_part:$_idname"
        done
    done
    printf '%s' "$_out"
}

install () {
    inst /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
    inst /usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules
    inst /usr/lib/udev/rules.d/99z-qubes-mark-ready.rules
    if [[ $hostonly ]] && [[ -r "$dracutsysrootdir/etc/lvm/devices/system.devices" ]]; then
        inst_simple -H /etc/lvm/devices/system.devices
    fi
    inst_hook cmdline 30 "$moddir/qubes-lvm-devices.sh"
}
