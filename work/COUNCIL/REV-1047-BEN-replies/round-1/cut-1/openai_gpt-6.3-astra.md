DELETE "Done. " because the next sentence already answers the request.
REPLACE "so it reports \"pv\" today and will report \"pvh\" once dom0 runs as PVH" WITH "reporting \"pv\" today and \"pvh\" on a PVH dom0" because the two values already show how the property adapts.
REPLACE "I couldn't get this from libvirt, because it gives dom0 a fixed OS type, and Xen's domain info only has an HVM flag, which PVH also sets." WITH "Libvirt gives dom0 a fixed OS type. Xen's domain info has only an HVM flag, shared by HVM and PVH." because the limitations explain the choice without narrating the investigation.
REPLACE "with `dom0=pvh`, dom0 hung during boot on my test system" WITH "dom0 hung on boot with `dom0=pvh` in my lab" because this keeps the boot failure and its scope in fewer words.
