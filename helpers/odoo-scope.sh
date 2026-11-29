#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "$(uname -s)" = "Linux" ]; then
    case "$(uname -m)" in
        aarch64|arm64) plat="linux-aarch64" ;;
        *) plat="linux-x86_64" ;;
    esac
    if [ -n "${ENACT_BINARIES_DIR:-}" ]; then
        if [ -x "${ENACT_BINARIES_DIR}/${plat}/odoo-scope" ]; then
            exec "${ENACT_BINARIES_DIR}/${plat}/odoo-scope" "$@"
        fi
        if [ -x "${ENACT_BINARIES_DIR}/bin/odoo-scope" ]; then
            exec "${ENACT_BINARIES_DIR}/bin/odoo-scope" "$@"
        fi
    fi
    if [ -n "${RUNNER_TEMP:-}" ] && [ -x "${RUNNER_TEMP}/enact-bin/${plat}/odoo-scope" ]; then
        exec "${RUNNER_TEMP}/enact-bin/${plat}/odoo-scope" "$@"
    fi
    if command -v odoo-scope >/dev/null 2>&1; then
        exec odoo-scope "$@"
    fi
    if [ -x "${root}/bin/${plat}/odoo-scope" ]; then
        exec "${root}/bin/${plat}/odoo-scope" "$@"
    fi
fi
exec "${root}/bin/odoo-scope" "$@"
