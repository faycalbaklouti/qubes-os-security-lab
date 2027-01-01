#!/bin/bash
## Usage: qubes-app-linux-img-converter.sh <checkout>
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/common.sh"
checkout="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"

run_script "${PYTHON}" "${here}/set_wallpaper_cleanup.py" "${checkout}"
