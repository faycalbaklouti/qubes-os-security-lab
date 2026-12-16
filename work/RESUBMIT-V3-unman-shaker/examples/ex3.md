From the Forum it is pointed out that sys-pihole requires configuration on install.
@aka.kuro pointed out that DNS is notr working for some clients.
It appears that disposables will not connect.
The logs show connections drop as outside "local network".
The configuration change required is:
Settings->DNS Settings->Expert->Interface Settings->Permit All origins

It would be better if this could be handled on new install without need for configuration.
