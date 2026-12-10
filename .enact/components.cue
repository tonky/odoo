package replay

import (
	"list"
	"strings"

	"enact.dev/schema"
)

let _baseIncidental = [
	"**/__manifest__.py",
	"**/README.md",
	"**/README.rst",
	"**/static/description/**",
	"**/static/img/**",
	"enve/lint/**",
]

let _l10nAddons = [for k, _ in _addons if strings.HasPrefix(k, "l10n_") {k}]
let _l10nGlobs = [for k in _l10nAddons {"addons/\(k)/**"}]

let _templateBaseInputs = [
	"odoo-bin", "uv.lock", "pyproject.toml", "enve.lock",
	"setup/ci/post-start-postgres.sh",
	"helpers/odoo-runner.sh", "helpers/odoo-env.sh",
	"helpers/odoo-manifests.sh", "odoo/**",
]
let _templateExclude = ["**/tests/**", "odoo/addons/test_*/**"]

#OdooTargetScope: schema.#TargetScope & {
	fallback:         "all"
	incidental_reads: [...string] | *_baseIncidental
}

#OdooLint: schema.#Task & {
	command: "bash \"$(git rev-parse --show-toplevel)/helpers/odoo-lint.sh\" {changed_files}"
	filter: {include: ["**/*.py", "**/*.js"], on_empty: "skip"}
}

let shardFixture = {
	setup:     "bash $(git rev-parse --show-toplevel)/helpers/odoo-shard.sh acquire"
	release:   "bash $(git rev-parse --show-toplevel)/helpers/odoo-shard.sh release"
	services:  ["db"]
	allow_env: ["ODOO_SHARD_HTTP_PORT", "ODOO_SHARD_FILESTORE"]
	inputs:    ["helpers/odoo-shard.sh", "helpers/odoo-fixture.sh", "helpers/odoo-env.sh"]
	timeout:   "120s"
}

#OdooAddonBase: schema.#Component & {
	kind:       schema.#ComponentKindMode | *"addon"
	domain:     string | *"erp"
	technology: "python"
	resources: {cpus: float | *1.0, memory_mb: int | *2048}
	services: db: schema.#PostgresService & {
		name:     "db"
		user:     "odoo"
		database: "postgres"
		port:     5436
		enact: {
			template:        string
			template_init:   string
			template_inputs: {include: [...string], exclude: [...string]}
		}
	}
	jobs: lint: {
		environment_file: "enve/lint/enve.cue"
		resources: {cpus: 1.0, memory_mb: 1024}
		tasks: [#OdooLint]
	}
	workspace_scope: include_dependencies: true
	scoping: domain_roots: [...string]
}

_addons: [string]: {
	not_run:       *[] | [...schema.#NotRun]
	known_not_run: *[] | [...schema.#NotRun]
	template:      *"base" | string
	test_install:  *[] | [...string]
}
_templates: [string]: addon_dirs: [...string]

pipeline: schema.#Pipeline & {
	name:        "odoo-platform"
	description: "Odoo Modular ERP: Accelerated CI/CD Pipeline (enact + enve)"
	env: {
		PYTHONDONTWRITEBYTECODE: "1"
	}
	workspace_scope: {
		include: [
			"enve.cue", "enve.lock", "enve/lint/enve.cue", "enve/lint/enve.lock", "odoo-bin", "requirements.txt", "setup.py", "setup.cfg",
			"pyproject.toml", "Justfile", "oxlint.json", "ruff.toml", "uv.lock", ".enact",
			"cue.mod", "bin", "helpers", "odoo", "setup", "addons/api_doc", "addons/auth_passkey",
			"addons/auth_totp", "addons/base_import", "addons/base_import_module", "addons/base_setup",
			"addons/bus", "addons/html_editor", "addons/http_routing", "addons/iap", "addons/rpc",
			"addons/web", "addons/web_tour", "addons/web_unsplash",
		]
		ignore: [
			"README.md", "CONTRIBUTING.md", "COPYRIGHT", "LICENSE", "SECURITY.md",
			".weblate.json", ".gitignore", ".git-blame-ignore-revs", "debian/**",
			"skills/**", "addons/mrp_subcontracting_repair/i18n/**",
			"18.0-ubl-remove-tolerance-las",
		]
		hooks: post: ["helpers/odoo-scope.sh sparse -c {component_root}"]
	}
	components: {
		for seed, tpl in _templates {
			("tpl_\(seed)"): {
				name:        "tpl_\(seed)"
				title:       "Odoo Postgres Template (\(seed))"
				description: "Derived Postgres template dump for the \(seed) addon closure"
				kind:        "service"
				domain:      "kernel"
				technology:  "python"
				root:        "."
				watch_paths: ["setup/ci/post-start-postgres.sh"]
				depends_on:  ["root"]
				resources:   {cpus: 2.0, memory_mb: 2048}
				workspace_scope: {
					include_dependencies: false
					include:              tpl.addon_dirs
				}
				services: db: schema.#PostgresService & {
					name:     "db"
					user:     "odoo"
					database: "postgres"
					port:     5436
					enact: {
						template:      "test_odoo_tpl_\(seed)"
						template_init: "bash setup/ci/post-start-postgres.sh \(seed)"
						template_inputs: {
							include: list.Concat([_templateBaseInputs, tpl.addon_dirs])
							exclude: _templateExclude
						}
					}
				}
				jobs: template: {
					name:      "Template (\(seed))"
					builds:    true
					services:  true
					resources: {cpus: 2.0, memory_mb: 2048}
					outputs: {
						arch_independent: true
						paths:            [".enact/state/templates/test_odoo_tpl_\(seed)"]
						key:              list.Concat([_templateBaseInputs, tpl.addon_dirs])
						exclude:          _templateExclude
					}
					tasks: [{
						name:    "Build \(seed) Postgres template dump"
						command: "set -- .enact/state/templates/test_odoo_tpl_\(seed)/test_odoo_tpl_\(seed)-pg*-*.dump && [ -f \"$1\" ] && [ -d \"${1%.dump}.files\" ]"
						timeout: "15m"
					}]
				}
			}
		}
		for addon, meta in _addons {
			("\(addon)"): #OdooAddonBase & {
				name:        "\(addon)"
				title:       string | *"Odoo Addon \(addon)"
				root:        meta.dir
				depends_on:  [...string] | *list.Concat([meta.depends, ["tpl_\(meta.template)"]])
				watch_paths: [...string] | *["\(meta.dir)/**"]
				workspace_scope: include: list.Concat([
					_templates[meta.template].addon_dirs,
					[for d in meta.test_install {"addons/\(d)"}],
					[if addon == "account" {"addons/account_edi_proxy_client"}],
					[if addon == "account" {"addons/sale"}],
					[if addon == "account_edi_ubl_cii" {"addons/fleet"}],
					[if addon == "calendar" {"addons/google_account"}],
					[if addon == "test_base" {"addons/populate/cli"}],
					[if addon == "test_base" {"addons/iot_drivers/cli"}],
					[if addon == "test_lint" {"addons"}],
					[if addon == "test_lint" {"odoo"}],
					[if addon == "l10n_es_edi_tbai_pos" {"addons/account_peppol"}],
					[if addon == "stock_delivery" {"addons/sale_management"}],
					[if addon == "stock_delivery" {"addons/sale_pdf_quote_builder"}],
				])
				services: db: enact: {
					template:      "test_odoo_tpl_\(meta.template)"
					template_init: "bash setup/ci/post-start-postgres.sh \(meta.template)"
					template_inputs: {
						include: list.Concat([[
							"odoo-bin", "uv.lock", "pyproject.toml", "enve.lock",
							"setup/ci/post-start-postgres.sh",
							"helpers/odoo-runner.sh", "helpers/odoo-env.sh",
							"helpers/odoo-manifests.sh", "odoo/**",
						], _templates[meta.template].addon_dirs])
						exclude: ["**/tests/**", "odoo/addons/test_*/**"]
					}
				}
				let _isHeavy = strings.HasPrefix(addon, "pos_") || list.Contains([
					"base", "web", "mail", "account", "sale", "point_of_sale", "website", "website_sale", "test_website",
					"mass_mailing", "test_sale_product_configurators",
				], addon)
				let _res = [if _isHeavy {{cpus: 2.0, memory_mb: 3072}}, {cpus: 1.0, memory_mb: 2048}][0]
				resources: _res
				if meta.has_tests && addon != "test_lint" {
					shards: "auto"
					target_scope: #OdooTargetScope & {
						default_target: "/\(addon)"
						let _iban_incidental = [
							if addon != "base_iban" && !list.Contains(meta.depends, "base_iban") {"addons/base_iban/**"},
						]
						let _l10n_deps = [for d in meta.depends if strings.HasPrefix(d, "l10n_") {d}]
						let _l10n_ti = [for d in meta.test_install if strings.HasPrefix(d, "l10n_") {d}]
						if !strings.HasPrefix(addon, "l10n_") && len(_l10n_deps) == 0 && len(_l10n_ti) == 0 {
							incidental_reads: list.Concat([
								_baseIncidental,
								_iban_incidental,
								_l10nGlobs,
							])
						}
						if !strings.HasPrefix(addon, "l10n_") && (len(_l10n_deps) > 0 || len(_l10n_ti) > 0) {
							incidental_reads: list.Concat([
								_baseIncidental,
								_iban_incidental,
								[for k in _l10nAddons if !list.Contains(_l10n_deps, k) && !list.Contains(_l10n_ti, k) {"addons/\(k)/**"}],
							])
						}
						if strings.HasPrefix(addon, "l10n_") {
							let _cc_parts = strings.Split(addon, "_")
							let _cc_prefix = "\(_cc_parts[0])_\(_cc_parts[1])"
							incidental_reads: list.Concat([
								_baseIncidental,
								_iban_incidental,
								[for k in _l10nAddons if !strings.HasPrefix(k, _cc_prefix) && !list.Contains(_l10n_deps, k) && !list.Contains(_l10n_ti, k) {"addons/\(k)/**"}],
							])
						}
						tests: [...string] | *[
							"\(meta.dir)/tests/**/test_*.py",
							"\(meta.dir)/migrations/tests/test_*.py",
							"\(meta.dir)/upgrades/tests/test_*.py",
						]
						not_run: list.Concat([meta.not_run, meta.known_not_run])
						rules: [
							{match: ["addons/**/*.py", "odoo/**/*.py"], engine: "python"},
							{match: ["\(meta.dir)/**/*.js", "\(meta.dir)/**/*.xml", "\(meta.dir)/**/*.csv"], action: "full_component"},
						]
					}
					recorder:         "own"
					recorded_by:      ["enact_footprint.py"]
					record_resources: _res
					let excluded = strings.Join([for f in meta.known_failures if f.os == "all" {[if f.cross_module {",-:\(f.test)"}, ",-/\(addon):\(f.test)"][0]}], "")
					let darwin_excluded = strings.Join([for f in meta.known_failures if f.os == "darwin" {",-/\(addon):\(f.test)"}], "")
					let max_failed = [if addon != "base" {"ODOO_TEST_MAX_FAILED_TESTS=10 "}, ""][0]
					let install_addons = strings.Join(list.Concat([[addon], meta.test_install]), ",")
					jobs: test: {
						needs:   ["tpl_\(meta.template):template"]
						fixture: shardFixture
						tasks: [{
							command: string | *"\(max_failed)bash $(git rev-parse --show-toplevel)/helpers/odoo-shard.sh -i \(install_addons) -u \(addon) --test-enable --stop-after-init --test-tags {targets_tags}\(excluded)"
							if darwin_excluded != "" {
								env: ODOO_DARWIN_EXCLUDE_TAGS: darwin_excluded
							}
							if addon == "point_of_sale" {
								timeout: "25m"
							}
							if addon == "payment_flutterwave" || addon == "payment_razorpay" || addon == "payment_nuvei" || addon == "crm_livechat" || addon == "mrp_subcontracting_dropshipping" {
								timeout: "5m"
							}
						}]
					}
				}
			}
		}

		"base": {
			description: "Odoo core kernel, ORM, data models, security, and base addon"
			title:       "Odoo Base Framework & Core Models"
			kind:        "service"
			domain:      "kernel"
			uses:        [{protocol: schema.#Protocol.Sql, target: "db", title: "ORM relational model persistence"}]
			resources:   {cpus: 2.0, memory_mb: 3072}
			root:        "odoo/addons/base"
			scoping: domain_roots: ["odoo/addons/base", "odoo"]
			tags:        ["core", "base", "backend"]
			watch_paths: ["odoo/addons/base/**", "odoo/**"]
			depends_on:  ["root", "tpl_base"]
		}
		"web": {
			description: "Odoo web client, owl components, and UI assets"
			title:       "Odoo Web Client & Owl UI Engine"
			kind:        "app"
			domain:      "web"
			uses:        [{protocol: schema.#Protocol.Http, target: "base", title: "JSON-RPC & Owl controller dispatch"}]
			resources:   {cpus: 2.0, memory_mb: 3072}
			tags:        ["web", "ui"]
		}
		"mail": {
			description: "Odoo discussions, activities, and communication gateways"
			title:       "Odoo Discussions & Activity Gateway"
			domain:      "communication"
			resources:   {cpus: 2.0, memory_mb: 3072}
			tags:        ["mail", "discuss"]
		}
		"account": {
			description: "Odoo Invoicing and Accounting core framework"
			title:       "Odoo Invoicing & Financial Accounting"
			domain:      "finance"
			resources:   {cpus: 2.0, memory_mb: 3072}
			tags:        ["account", "invoicing"]
		}
		"sale": {
			description: "Odoo Sales quotations, pricing rules, and sales orders"
			title:       "Odoo Sales & Quotation Management"
			domain:      "commerce"
			resources:   {cpus: 2.0, memory_mb: 3072}
			tags:        ["sale", "crm"]
		}
		"stock": {
			description: "Odoo Inventory, delivery orders, and warehouse management"
			title:       "Odoo Inventory & Warehouse Logistics"
			domain:      "logistics"
			tags:        ["stock", "inventory"]
		}
		"point_of_sale": {
			resources: {cpus: 2.0, memory_mb: 3072}
		}
		"pos_restaurant": {
			resources: {cpus: 2.0, memory_mb: 3072}
		}
		"website": {
			resources: {cpus: 2.0, memory_mb: 3072}
		}
		"website_sale": {
			resources: {cpus: 2.0, memory_mb: 3072}
		}
		"test_lint": {
			jobs: repo_lint: {
				target_scope: #OdooTargetScope & {
					default_target: "/test_lint"
					tests: [
						"odoo/addons/test_lint/tests/test_[!p]*.py",
						"odoo/addons/test_lint/tests/test_p[!y]*.py",
					]
					rules: [
						{match: ["addons/**/*.py", "odoo/**/*.py"], engine: "python"},
						{match: ["odoo/addons/test_lint/**/*.js", "odoo/addons/test_lint/**/*.xml", "odoo/addons/test_lint/**/*.csv"], action: "full_component"},
					]
				}
				recorder:         "own"
				recorded_by:      ["enact_footprint.py"]
				record_resources: {cpus: 1.0, memory_mb: 2048}
				fixture:          shardFixture
				tasks: [{
					name:    "Repository Lint (test_lint)"
					command: "ODOO_TEST_MAX_FAILED_TESTS=10 bash $(git rev-parse --show-toplevel)/helpers/odoo-shard.sh -i test_lint -u test_lint --test-enable --stop-after-init --test-tags {targets_tags},-/test_lint:TestPyLint"
					timeout: "15m"
				}]
			}
			jobs: pylint: {
				fixture: shardFixture
				tasks: [{
					name:    "TestPyLint"
					command: "bash $(git rev-parse --show-toplevel)/helpers/odoo-shard.sh -i test_lint -u test_lint --test-enable --stop-after-init --test-tags /test_lint:TestPyLint"
					timeout: "20m"
				}]
			}
		}
		"web_hoot": {
			description: "Dedicated budgeted desktop and mobile HOOT browser test suites (WebSuite & MobileWebSuite)"
			title:       "Odoo HOOT Browser Suites (Desktop & Mobile)"
			kind:        "app"
			domain:      "web"
			technology:  "python"
			root:        "addons/web"
			watch_paths: []
			depends_on:  ["web", "html_editor", "bus", "web_tour", "base_import", "base_import_module", "api_doc", "mysubscription", "web_unsplash", "tpl_base"]
			resources:   {cpus: 2.0, memory_mb: 4096}
			workspace_scope: {
				include_dependencies: true
				include:              _templates["base"].addon_dirs
			}
			services: db: schema.#PostgresService & {
				name:     "db"
				user:     "odoo"
				database: "postgres"
				port:     5436
				enact: {
					template:      "test_odoo_tpl_base"
					template_init: "bash setup/ci/post-start-postgres.sh base"
					template_inputs: {
						include: list.Concat([_templateBaseInputs, _templates["base"].addon_dirs])
						exclude: _templateExclude
					}
				}
			}
			jobs: {
				hoot_desktop: {
					needs:      ["tpl_base:template"]
					test_suite: true
					worker:     "mac1"
					fixture:    shardFixture
					resources:  {cpus: 2.0, memory_mb: 4096}
					tasks: [{
						name:    "WebSuite (desktop HOOT)"
						command: "if [ \"$(uname -s)\" = Linux ] && [ -n \"${FONTCONFIG_FILE:-}\" ] && [ -f \"${FONTCONFIG_FILE}\" ]; then _fc=\"${TMPDIR:-/tmp}/odoo-hoot-fonts.$$.conf\"; sed 's|</fontconfig>|  <match target=\"font\"><edit name=\"hintstyle\" mode=\"assign\"><const>hintslight</const></edit></match>\\n</fontconfig>|' \"${FONTCONFIG_FILE}\" > \"$_fc\" && export FONTCONFIG_FILE=\"$_fc\" || exit 1; fi; ODOO_TEST_MAX_FAILED_TESTS=10 bash $(git rev-parse --show-toplevel)/helpers/odoo-shard.sh -i web -u web --test-enable --stop-after-init --test-tags ':WebSuite[-@web/core/autocomplete/autocomplete in edition keep edited value before blur,-@web/core/utils/sortable/Sorting in groups with distinct per-axis scrolling]'"
						timeout: "25m"
					}]
				}
				hoot_mobile: {
					needs:      ["tpl_base:template"]
					test_suite: true
					worker:     "standard"
					fixture:    shardFixture
					resources:  {cpus: 2.0, memory_mb: 4096}
					tasks: [{
						name:    "MobileWebSuite (mobile HOOT)"
						command: "if [ \"$(uname -s)\" = Linux ] && [ -n \"${FONTCONFIG_FILE:-}\" ] && [ -f \"${FONTCONFIG_FILE}\" ]; then _fc=\"${TMPDIR:-/tmp}/odoo-hoot-fonts.$$.conf\"; sed 's|</fontconfig>|  <match target=\"font\"><edit name=\"hintstyle\" mode=\"assign\"><const>hintslight</const></edit></match>\\n</fontconfig>|' \"${FONTCONFIG_FILE}\" > \"$_fc\" && export FONTCONFIG_FILE=\"$_fc\" || exit 1; fi; ODOO_TEST_MAX_FAILED_TESTS=10 bash $(git rev-parse --show-toplevel)/helpers/odoo-shard.sh -i web -u web --test-enable --stop-after-init --test-tags :MobileWebSuite"
						timeout: "25m"
					}]
				}
			}
		}
		"root": {
			description: "Odoo platform entrypoints, runtime dependencies, packaging, and tooling"
			title:       "Odoo Platform Entrypoints & Packaging"
			root:        "."
			watch_paths: [
				"Justfile", "MANIFEST.in", "enve.cue", "enve.lock",
				"odoo-bin", "pyproject.toml", "requirements.txt",
				"setup.cfg", "setup.py", "uv.lock", "setup/**", "helpers/**",
				"bin/**", ".github/**", "cue.mod/**",
			]
			jobs: lint: {
				environment_file: "enve/lint/enve.cue"
				resources: {cpus: 1.0, memory_mb: 1024}
				tasks: [#OdooLint]
			}
		}
		"py-root": {
			description:      "Python toolchain and uv prepare authority (Playwright-free)"
			title:            "Python Prepare Authority"
			root:             "."
			depends_on:       ["root"]
			environment_file: "enve/lint/enve.cue"
			watch_paths:      ["enve/lint/enve.cue", "enve/lint/enve.lock"]
		}
		"lint_config": {
			description: "Repository-wide Python and JavaScript linter configuration"
			title:       "Linter Configuration"
			root:        "."
			watch_paths: ["oxlint.json", "ruff.toml"]
			depends_on:  ["root"]
			jobs: lint: {
				direct:           true
				services:         false
				environment_file: "enve/lint/enve.cue"
				resources: {cpus: 1.0, memory_mb: 1024}
				tasks: [{
					name:    "verify-lint-config"
					command: "ruff check --config ruff.toml --exit-zero odoo-bin && oxlint -c oxlint.json addons/web/static/src/start.js"
				}]
			}
		}
		"ci": {
			description: "CI/CD pipelines, schemas, and automation workflows"
			title:       "CI/CD & Pipeline Infrastructure"
			root:        ".github"
			watch_paths: [".enact/**", ".github/**", "cue.mod/**"]
			depends_on:  ["root"]
			jobs: lint: {
				environment_file: "enve/lint/enve.cue"
				resources: {cpus: 1.0, memory_mb: 1024}
				tasks: [{command: "cd \"$(git rev-parse --show-toplevel)\" && cue vet ./.enact/"}]
			}
		}
		"doc": {
			description: "Odoo documentation, guides, and Sphinx resources"
			title:       "Odoo Documentation"
			root:        "doc"
			watch_paths: ["doc/**"]
			depends_on:  ["root"]
		}
	}
}
