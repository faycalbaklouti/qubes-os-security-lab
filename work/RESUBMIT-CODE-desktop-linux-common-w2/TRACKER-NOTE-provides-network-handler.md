# qubes-desktop-linux-common: menus are not refreshed when `provides_network` changes

Tracker note only (non-security, found while reading the code for #83; not for a PR or issue under the 14 Dec stop).

What breaks: changing a qube's `provides_network` property does not trigger a menu update in its GUI qube, although
`qubesappmenusext` has a handler for it. The menu catches up at the next update for another reason (label change,
`menu-items` change, `qvm-appmenus --update`).

Cause: in `qubesappmenusext/__init__.py` on `main` `992d022c`, the `property-set:guivm` handler (line 184) reuses the
method name `provides_network_setter` of the `property-set:provides_network` handler (line 166), so the second
definition replaces the first in the class and only the `guivm` one is registered. Introduced by `4e69319`
("appmenus: update appmenus on changing GUI VM", 2023-09-18).

How to see it (no Qubes needed, test stub of `qubes.ext.handler()` that records the events):

    registered property-set handlers: {'property-set:label': 'label_setter',
      'property-set:guivm': 'provides_network_setter', 'property-set:template_for_dispvms': 'template_for_dispvms_setter'}

Fix it needs: rename the `property-set:guivm` handler (for example `guivm_setter`). Not tested on a live system;
whether the menu of a qube actually looks different after a `provides_network` change (the directory template and icon
use the `servicevm` feature) was not checked.
