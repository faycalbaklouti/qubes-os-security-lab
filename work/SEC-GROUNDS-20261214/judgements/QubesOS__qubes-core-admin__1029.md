# QubesOS/qubes-core-admin#1029

vm/net: refuse netvm change while an HVM's emulated NIC is in use [sec:mid]

Decision: changed (security grounds added to the first lines).

Inserted text:

That matters when the change is meant to cut the qube off or to send it through another net qube, such as sys-whonix or a VPN qube. Software in the qube keeps using the old route while the user is shown the new one. In the nested 4.3.2 run below, the guest's packets kept arriving in the old net qube after both kinds of change.
