{#
SPDX-FileCopyrightText: 2023 Benjamin Grande M. S. <email>

SPDX-License-Identifier: AGPL-3.0-or-later
#}

{% if grains['nodename'] != 'dom0' -%}

include:
  - {{ slsdotpath }}.install-client-cryptsetup
  - {{ slsdotpath }}.install-client-fido

{% endif -%}
