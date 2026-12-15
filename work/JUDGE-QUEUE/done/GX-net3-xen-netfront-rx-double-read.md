# GX-net3-xen-netfront-rx-double-read: SENT (JQ25-MAIL)
- 2026-12-12 21:12 UTC, [RFC PATCH net] xen-netfront: do not read RX responses twice
- Message-ID: <179710996930.3733725.12311529091625463099@proton.me> (found in Proton Sent folder)
- To: Juergen Gross, Stefano Stabellini, Andrew Lunn, David S. Miller, Eric Dumazet, Jakub Kicinski, Paolo Abeni
- Cc: security@xenproject.org, Oleksandr Tyshchenko, Jan Beulich, xen-devel, netdev
- security@ Cc KEPT: backend-to-frontend attacks are in Xen security scope (XSA-396 class), and the out-of-page fragment was shown live; the text says plainly that no leak or write past the page was tested.
- Changes: moved the impact paragraph above the fix description; security@ sentence now says what was shown (fragment past the granted page). Sent text: JQ25-MAIL/send-netfront.patch.
