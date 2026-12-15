| script | build | exit | inb values in order | decisive event | stack (gdb/ASan) |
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
