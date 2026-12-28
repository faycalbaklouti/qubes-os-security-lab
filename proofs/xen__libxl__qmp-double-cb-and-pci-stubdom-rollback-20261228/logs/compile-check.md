## Release flavour (-O2, tree flags incl. -Wall -Werror -Wshadow, no sanitizers)
| tree | variant | file | result | warnings/errors |
|---|---|---|---|---|
| staging | base | libxl_qmp.c | ok | 0 |
| staging | base | libxl_pci.c | ok | 0 |
| staging | fixA | libxl_qmp.c | ok | 0 |
| staging | fixA | libxl_pci.c | ok | 0 |
| staging | fixB2 | libxl_qmp.c | ok | 0 |
| staging | fixB2 | libxl_pci.c | ok | 0 |
| staging | fixAB | libxl_qmp.c | ok | 0 |
| staging | fixAB | libxl_pci.c | ok | 0 |
| qubes | base | libxl_qmp.c | ok | 0 |
| qubes | base | libxl_pci.c | ok | 0 |
| qubes | fixA | libxl_qmp.c | ok | 0 |
| qubes | fixA | libxl_pci.c | ok | 0 |
| qubes | fixB2 | libxl_qmp.c | ok | 0 |
| qubes | fixB2 | libxl_pci.c | ok | 0 |
| qubes | fixAB | libxl_qmp.c | ok | 0 |
| qubes | fixAB | libxl_pci.c | ok | 0 |

## Debug flavour (-DCONFIG_DEBUG -Og -g3, tree flags incl. -Wall -Werror -Wshadow, no sanitizers)
| tree | variant | file | result | warnings/errors |
|---|---|---|---|---|
| staging | base | libxl_qmp.c | ok | 0 |
| staging | base | libxl_pci.c | ok | 0 |
| staging | fixA | libxl_qmp.c | ok | 0 |
| staging | fixA | libxl_pci.c | ok | 0 |
| staging | fixB2 | libxl_qmp.c | ok | 0 |
| staging | fixB2 | libxl_pci.c | ok | 0 |
| staging | fixAB | libxl_qmp.c | ok | 0 |
| staging | fixAB | libxl_pci.c | ok | 0 |
| qubes | base | libxl_qmp.c | ok | 0 |
| qubes | base | libxl_pci.c | ok | 0 |
| qubes | fixA | libxl_qmp.c | ok | 0 |
| qubes | fixA | libxl_pci.c | ok | 0 |
| qubes | fixB2 | libxl_qmp.c | ok | 0 |
| qubes | fixB2 | libxl_pci.c | ok | 0 |
| qubes | fixAB | libxl_qmp.c | ok | 0 |
| qubes | fixAB | libxl_pci.c | ok | 0 |

## -Wextra delta against the unpatched base (new = warnings the patch adds)
| tree | file | patched variant | compiler | base | patched | new |
|---|---|---|---|---|---|---|
| staging | libxl_qmp.c | fixA | gcc | 11 | 11 | 0 |
| staging | libxl_pci.c | fixB2 | gcc | 21 | 21 | 0 |
| staging | libxl_qmp.c | fixAB | gcc | 11 | 11 | 0 |
| staging | libxl_pci.c | fixAB | gcc | 21 | 21 | 0 |
| qubes | libxl_qmp.c | fixA | gcc | 11 | 11 | 0 |
| qubes | libxl_pci.c | fixB2 | gcc | 23 | 23 | 0 |
| qubes | libxl_qmp.c | fixAB | gcc | 11 | 11 | 0 |
| qubes | libxl_pci.c | fixAB | gcc | 23 | 23 | 0 |
| staging | libxl_qmp.c | fixA | clang | 11 | 11 | 0 |
| staging | libxl_pci.c | fixB2 | clang | 20 | 20 | 0 |
| staging | libxl_qmp.c | fixAB | clang | 11 | 11 | 0 |
| staging | libxl_pci.c | fixAB | clang | 20 | 20 | 0 |
| qubes | libxl_qmp.c | fixA | clang | 11 | 11 | 0 |
| qubes | libxl_pci.c | fixB2 | clang | 22 | 22 | 0 |
| qubes | libxl_qmp.c | fixAB | clang | 11 | 11 | 0 |
| qubes | libxl_pci.c | fixAB | clang | 22 | 22 | 0 |
compile-exit=0