| script | build | exit | inb values in order | decisive event | stack (gdb/ASan) |
|---|---|---|---|---|---|
| ehci-control-in-ep1 | master-ehcifix | 0 | - | - | - |
| ehci-control-in-ep1 | master-stock | 0 | - | - | - |
| ehci-control-in-ep1 | release4.3-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-control-in-ep1 | release4.3-stock | 0 | - | guest error -> EHCI controller reset | - |
| ehci-reserved-pid-ep1 | master-ehcifix | 0 | - | - | - |
| ehci-reserved-pid-ep1 | master-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-reserved-pid-ep1 | release4.3-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-reserved-pid-ep1 | release4.3-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-setup-ep1 | master-ehcifix | 0 | - | - | - |
| ehci-setup-ep1 | master-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-setup-ep1 | release4.3-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-setup-ep1 | release4.3-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-control-in-ep1 | main-ehcifix | 0 | - | - | - |
| ehci-control-in-ep1 | main-stock | 0 | - | - | - |
| ehci-control-in-ep1 | master-ehcifix | 0 | - | - | - |
| ehci-control-in-ep1 | master-stock | 0 | - | - | - |
| ehci-control-in-ep1 | r43fix-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-control-in-ep1 | r43fix-stock | 0 | - | guest error -> EHCI controller reset | - |
| ehci-control-in-ep1 | release4.3-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-control-in-ep1 | release4.3-stock | 0 | - | guest error -> EHCI controller reset | - |
| ehci-reserved-pid-ep1 | main-ehcifix | 0 | - | - | - |
| ehci-reserved-pid-ep1 | main-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-reserved-pid-ep1 | master-ehcifix | 0 | - | - | - |
| ehci-reserved-pid-ep1 | master-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-reserved-pid-ep1 | r43fix-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-reserved-pid-ep1 | r43fix-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-reserved-pid-ep1 | release4.3-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-reserved-pid-ep1 | release4.3-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-setup-ep1 | main-ehcifix | 0 | - | - | - |
| ehci-setup-ep1 | main-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-setup-ep1 | master-ehcifix | 0 | - | - | - |
| ehci-setup-ep1 | master-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-setup-ep1 | r43fix-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-setup-ep1 | r43fix-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| ehci-setup-ep1 | release4.3-ehcifix | 0 | - | guest error -> EHCI controller reset | - |
| ehci-setup-ep1 | release4.3-stock | 1 | - | Assertion `pid == USB_TOKEN_IN || pid == USB_TOKEN_OUT' failed | usb_ep_get <- ehci_execute |
| dma-bmstop-assert | main-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-bmstop-assert | main-stock | 1 | 0x0001 0x0001 0x0058 0x0001 0x0058 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-bmstop-assert | master-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-bmstop-assert | master-dmafix1 | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-bmstop-assert | master-dmafix2 | 1 | 0x0001 0x0001 0x0058 0x0001 0x0058 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-bmstop-assert | master-stock | 1 | 0x0001 0x0001 0x0058 0x0001 0x0058 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-bmstop-assert | r43fix-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-bmstop-assert | r43fix-stock | 1 | 0x0001 0x0001 0x0058 0x0001 0x0058 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-bmstop-assert | release4.3-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-bmstop-assert | release4.3-stock | 1 | 0x0001 0x0001 0x0058 0x0001 0x0058 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-control-ram | main-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | main-stock | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | master-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | master-dmafix1 | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | master-dmafix2 | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | master-stock | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | r43fix-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | r43fix-stock | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | release4.3-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-control-ram | release4.3-stock | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-race-bmstop | main-dmafix | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | main-stock | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | master-dmafix | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | master-dmafix1 | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | master-dmafix2 | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | master-stock | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | r43fix-dmafix | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | r43fix-stock | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | release4.3-dmafix | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-bmstop | release4.3-stock | 1 | 0x0001 0x0001 | Assertion `s->bus->dma->aiocb == NULL' failed | ide_cancel_dma_sync |
| dma-race-reset | main-dmafix | 0 | 0x0001 0x0001 0x00ff 0x00ff | - | - |
| dma-race-reset | main-stock | 124 | 0x0001 0x0001 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-race-reset | master-dmafix | 0 | 0x0001 0x0001 0x00ff 0x00ff | - | - |
| dma-race-reset | master-dmafix1 | 124 | 0x0001 0x0001 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-race-reset | master-dmafix2 | 0 | 0x0001 0x0001 0x00ff 0x00ff | - | - |
| dma-race-reset | master-stock | 124 | 0x0001 0x0001 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-race-reset | r43fix-dmafix | 0 | 0x0001 0x0001 0x00ff 0x00ff | - | - |
| dma-race-reset | r43fix-stock | 124 | 0x0001 0x0001 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-race-reset | release4.3-dmafix | 0 | 0x0001 0x0001 0x00ff 0x00ff | - | - |
| dma-race-reset | release4.3-stock | 124 | 0x0001 0x0001 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-reset-hang | main-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x00ff 0x0050 | - | - |
| dma-reset-hang | main-stock | 124 | 0x0001 0x0001 0x0058 0x0001 0x0058 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-reset-hang | master-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x00ff 0x0050 | - | - |
| dma-reset-hang | master-dmafix1 | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x00ff 0x0050 | - | - |
| dma-reset-hang | master-dmafix2 | 0 | 0x0001 0x0001 0x0058 0x0001 0x0058 0x00ff 0x0050 | - | - |
| dma-reset-hang | master-stock | 124 | 0x0001 0x0001 0x0058 0x0001 0x0058 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-reset-hang | r43fix-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x00ff 0x0050 | - | - |
| dma-reset-hang | r43fix-stock | 124 | 0x0001 0x0001 0x0058 0x0001 0x0058 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-reset-hang | release4.3-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 0x00ff 0x0050 | - | - |
| dma-reset-hang | release4.3-stock | 124 | 0x0001 0x0001 0x0058 0x0001 0x0058 | HANG: no reply to 'clock_step 1000000' | bdrv_aio_cancel <- ide_bus_reset <- qemu_system_reset |
| dma-stall | main-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-stall | main-stock | 0 | 0x0001 0x0001 0x0058 0x0001 0x0058 | - | - |
| dma-stall | master-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-stall | master-dmafix1 | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-stall | master-dmafix2 | 0 | 0x0001 0x0001 0x0058 0x0001 0x0058 | - | - |
| dma-stall | master-stock | 0 | 0x0001 0x0001 0x0058 0x0001 0x0058 | - | - |
| dma-stall | r43fix-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-stall | r43fix-stock | 0 | 0x0001 0x0001 0x0058 0x0001 0x0058 | - | - |
| dma-stall | release4.3-dmafix | 0 | 0x0004 0x0004 0x0050 0x0004 0x0050 | - | - |
| dma-stall | release4.3-stock | 0 | 0x0001 0x0001 0x0058 0x0001 0x0058 | - | - |
