#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "$(uname -s)" = "Linux" ] && [ -x "${root}/bin/linux-x86_64/odoo-scope" ]; then
    exec "${root}/bin/linux-x86_64/odoo-scope" "$@"
fi
exec "${root}/bin/odoo-scope" "$@"
