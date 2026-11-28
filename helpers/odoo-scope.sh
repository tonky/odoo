#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "$(uname -s)" = "Linux" ]; then
    case "$(uname -m)" in
        aarch64|arm64) plat="linux-aarch64" ;;
        *) plat="linux-x86_64" ;;
    esac
    if [ -x "${root}/bin/${plat}/odoo-scope" ]; then
        exec "${root}/bin/${plat}/odoo-scope" "$@"
    fi
fi
exec "${root}/bin/odoo-scope" "$@"
