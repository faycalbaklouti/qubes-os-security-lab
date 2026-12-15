set -u
echo "## stage 4-6 output (ANSI codes stripped; dnf progress lines dropped)"
tr '\r' '\n' < /root/u25/upg2-stage456.out | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' | grep -a -E '^(-+> |start |stage|INFO|WARNING|ERROR|Error|Complete!)|Added|devices|No devices' | uniq
TAG=U2-after-stage456-before-reboot bash /root/u25/bin/B05-after-stage5.sh
echo "## same lvm without the devices file (shows what the file hides)"
pvs --nohints --devicesfile '' -o pv_name,vg_name,pv_uuid 2>&1
echo "## serial-getty@hvc1: $(systemctl is-enabled serial-getty@hvc1 2>&1)"
