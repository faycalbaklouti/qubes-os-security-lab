# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11379)

## qubes-app-linux-usb-proxy at 4591e95c053a7092b42cee2216739e1d217ac4e5: qubesusbproxy/core3ext.py lines 640,660

```
   640	        # pylint: disable=unused-argument
   641	        if not vm.is_running():
   642	            return
   643	
   644	        if vm.untrusted_qdb.list(
   645	            "/qubes-usb-devices/" + port_id.replace(".", "_")
   646	        ):
   647	            yield USBDevice(Port(vm, port_id, "usb"))
   648	
   649	    @qubes.ext.handler("device-list-attached:usb")
   650	    def on_device_list_attached(self, vm, event, **kwargs):
   651	        # pylint: disable=unused-argument
   652	        if not vm.is_running():
   653	            return
   654	
   655	        for ports in self.devices_cache.values():
   656	            for port_id, attachment in ports.items():
   657	                if attachment == vm:
   658	                    dev = USBDevice(Port(vm, port_id, "usb"))
   659	                    yield (dev, {})
   660	
```

## Where fbe494a2 is

```
fbe494a 2026-06-09 Ben Grande: Query attachments from cache
  origin/HEAD -> origin/main
  origin/main
  origin/master
tags containing it: (none listed means no release tag)
```
