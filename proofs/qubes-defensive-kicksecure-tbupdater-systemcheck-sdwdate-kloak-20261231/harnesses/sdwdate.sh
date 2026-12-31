#!/bin/bash
## Usage: sdwdate.sh <checkout>
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
PYTHONDONTWRITEBYTECODE=1 SDWDATE_CHECKOUT="${repo}" exec python3 -m pytest -q -rf --tb=no -p no:cacheprovider \
   "${here}/test_sdwdate_config.py"
