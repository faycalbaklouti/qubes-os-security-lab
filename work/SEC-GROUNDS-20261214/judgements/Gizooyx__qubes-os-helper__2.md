# Gizooyx/qubes-os-helper#2

Harden tar extraction and Salt formula name validation [sec:high]

Decision: changed (security grounds added to the first lines).

Inserted text:

The qube is the untrusted side here, so this lets it put files in dom0 that the user didn't ask for. A `_grains` or `_modules` entry accepted as a formula can be copied into `/srv/salt`, where Salt runs its code as root in dom0, even with `test=True` (#1).
