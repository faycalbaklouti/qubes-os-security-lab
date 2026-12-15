set -u
# safer variant: keep the input rule (DNS/DHCP for the container) and the outbound rule, drop the inbound-new rule
nft flush chain ip qubes waydroid-forward
nft add rule ip qubes waydroid-forward iifname "waydroid0" oifgroup 1 accept
nft list chain ip qubes waydroid-forward
