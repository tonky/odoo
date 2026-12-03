package enve

import (
	"github.com/tonky/enve/schema/v1:schema"
	"github.com/tonky/enve/pkgs:pkgs"
)

// Lightweight Odoo Preflight & Python-prepare environment: excludes PlaywrightBrowsers (106 MB),
// PostgreSQL, wkhtmltopdf, rtlcss, and eslint while pinning the exact same Python 3.12 + uv
// closures as the root enve.cue for ABI-compatible .venv preparation.
profiles: dev: schema.#Profile & {
	name: "odoo-lint"
	tools: [
		pkgs.python & {version: "3.12"},
		pkgs.uv,
		{pname: "ruff"},
		{pname: "oxlint"},
		{pname: "gcc-unwrapped", attr: "gcc-unwrapped.lib"},
		{pname: "gcc", platforms: [schema.#Platform.Linux]},
		{pname: "openldap", attr: "openldap.dev"},
		{pname: "cyrus-sasl", attr: "cyrus_sasl.dev"},
		{pname: "file", libraries: true},
		{pname: "openssl"},
		{pname: "git"},
		{pname: "bash"},
		{pname: "coreutils"},
		{pname: "cue"},
	]
	environment: {
		LANG:                 "C.UTF-8"
		LC_ALL:               "C.UTF-8"
		PYTHONNOUSERSITE:     "1"
		UV_PYTHON_PREFERENCE: "only-system"
		UV_PYTHON_DOWNLOADS:  "never"
	}
}
