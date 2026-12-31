#!/bin/bash
## Usage: sdwdate-gui.sh <checkout>
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
PYTHONDONTWRITEBYTECODE=1 SDWDATE_GUI_CHECKOUT="${repo}" exec python3 -m pytest -q -rf --tb=short \
   -p no:cacheprovider "${here}/test_sdwdate_gui_client.py"
