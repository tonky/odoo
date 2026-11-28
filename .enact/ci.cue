package replay

let J = pipeline.#jobs

_stages: [
	{name: "preflight", select: [J.lint], fail_fast: true, services: "disabled"},
	{name: "tests", matrix: true, select: [J.test], fail_fast: false, services: "on_demand"},
]

pipeline: {
	caches: "templates": {
		name:             "Postgres template dumps"
		arch_independent: true
		paths:            [".enact/state/templates"]
		version:          "1"
		used_by: jobs: ["test", "pylint"]
	}
	toolchain: python: {
		package_manager: "uv"
		install:         "uv sync --frozen --exact --quiet"
		outputs:         [".venv/pyvenv.cfg"]
	}
	ci: {
		gate: true
		concurrency: {
			max_parallel_jobs: 8
		}
		soft_placement: {fallback_seconds: 15}
		scheduler: {makespan_tolerance: 1.05}
		history: {workflow: ".github/workflows/ci.yml"}
		rerun: {labels: ["rerun", "showcase"], branch_prefixes: ["showcase/"]}
		remote_cache: {
			secrets: {
				bucket:                 "R2_BUCKET"
				access_key_id:          "R2_ACCESS_KEY_ID"
				secret_access_key:      "R2_SECRET_ACCESS_KEY"
				read_access_key_id:     "R2_READ_ACCESS_KEY_ID"
				read_secret_access_key: "R2_READ_SECRET_ACCESS_KEY"
			}
			public_url: "https://odoo-cache.tonky.dev"
			public_key: "enve-r2-1:ckHPTeWVef6mba+1AwWHjKYCsUWKPfP9IXPm5YXNoHg="
			repo:       "tonky/odoo"
			branch:     "enact"
		}
		binaries: {
			inputs: [".enact/ci.cue"]
			fetch: """
				set -euo pipefail
				mkdir -p bin/linux-x86_64
				base="https://github.com/tonky/odoo/releases/download/enact-bin-62820c4e7448f4a1"
				curl -fsSL "$base/enact-linux-x86_64" -o bin/linux-x86_64/enact
				curl -fsSL "$base/enve-linux-x86_64" -o bin/linux-x86_64/enve
				curl -fsSL "$base/enact-ebpf-loader-linux-x86_64" -o bin/linux-x86_64/enact-ebpf-loader
				curl -fsSL "$base/odoo-scope-linux-x86_64" -o bin/linux-x86_64/odoo-scope
				chmod +x bin/linux-x86_64/enact bin/linux-x86_64/enve bin/linux-x86_64/enact-ebpf-loader bin/linux-x86_64/odoo-scope
				"""
		}
		allow_broad: branch_prefixes: ["mirror-broad/"]
		budget: {enforce: false, untraced_tests: 100, wall_minutes: 30}
		diagnostic_paths: ["${{ runner.temp }}/odoo_tests/**/*.png", "${{ runner.temp }}/odoo_tests/*/chrome_logs/*"]
		workers: {
			standard: {
				preset:             "github-public"
				labels:             ["ubuntu-26.04"]
				quota_group:        "github-public"
				tier:               "on_demand"
				available:          8
				cost_per_min:       0
				setup_overhead_sec: 80
				throughput:         0.75
				timeout_minutes:    90
			}
		}
	}
	workflows: {
		ci: {
			layout:      "staged"
			services:    "on_demand"
			concurrency: {scope: "branch", cancel_in_progress: true}
			triggers: {
				pull_request: {branches: ["enact"], paths: []}
				schedule: []
			}
			stages: _stages
		}
		local: {layout: "staged", services: "on_demand", stages: _stages}
	}
}
