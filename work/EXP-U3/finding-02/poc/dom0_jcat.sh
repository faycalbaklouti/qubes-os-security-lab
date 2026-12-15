set -u
d=$(mktemp -d /tmp/expu3-jcat.XXXXXX); cd "$d"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q libjcat)"
printf 'forged metadata bytes\n' > firmware.xml.xz
sha256sum firmware.xml.xz | cut -d' ' -f1 | tr -d '\n' > firmware.xml.xz.sha256
jcat-tool import firmware.xml.xz.jcat firmware.xml.xz firmware.xml.xz.sha256 >/dev/null
echo "+ jcat-tool verify $d/firmware.xml.xz.jcat --public-keys /etc/pki/fwupd"
jcat-tool verify "$d/firmware.xml.xz.jcat" --public-keys /etc/pki/fwupd; echo "exit=$?"
echo "+ same, --kind pkcs7"
jcat-tool verify "$d/firmware.xml.xz.jcat" --public-keys /etc/pki/fwupd --kind pkcs7; echo "exit=$?"
cd /; rm -rf "$d"
