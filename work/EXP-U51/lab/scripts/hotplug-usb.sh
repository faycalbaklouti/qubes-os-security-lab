set -e
cd /srv/e2e/u51/vm
[ -f usbstick.img ] || truncate -s 64M usbstick.img
Q="python3 /srv/e2e/scripts/qmp.py u51 cmd"
$Q '{"execute":"chardev-add","arguments":{"id":"u51ser","backend":{"type":"null","data":{}}}}'
$Q '{"execute":"device_add","arguments":{"driver":"usb-serial","id":"u51serial","bus":"xhci51.0","chardev":"u51ser"}}'
$Q '{"execute":"blockdev-add","arguments":{"node-name":"u51stick","driver":"raw","file":{"driver":"file","filename":"/srv/e2e/u51/vm/usbstick.img"}}}'
$Q '{"execute":"device_add","arguments":{"driver":"usb-storage","id":"u51usbstick","bus":"xhci51.0","drive":"u51stick","serial":"U51STICK"}}'
$Q '{"execute":"query-pci"}' | python3 -c "import json,sys; d=json.load(sys.stdin)['return'][0]['devices']; [print(hex(x['slot']), x['function'], x.get('qdev_id'), x['class_info'].get('desc')) for x in d]"
