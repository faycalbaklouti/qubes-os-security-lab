Title: Fix handling of already assigned PCI devices

assign() raises DeviceAlreadyAssigned exception, not
DeviceAlreadyAttached. While at it, fix reporting changed devices
(report no change if nothing was changed), and also skip re-assigning if
options didn't change.
