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
		version:          "2"
		used_by: jobs: ["test", "pylint"]
	}
	toolchain: python: {
		package_manager: "uv"
		install:         "uv sync --frozen --exact --quiet"
		outputs:         [".venv/pyvenv.cfg"]
	}
	ci: {
		gate: true
		soft_placement: {fallback_seconds: 15}
		plan_artifact: true
		scheduler: {makespan_tolerance: 1.05, max_matrix_size: 96}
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
			dest:   "job_local"
			inputs: [".enact/ci.cue"]
			fetch: """
				set -euo pipefail
				case "$(uname -m)" in
				  aarch64|arm64) P=linux-aarch64 ;;
				  *) P=linux-x86_64 ;;
				esac
				dest="${ENACT_BINARIES_DIR:-bin}/$P"
				mkdir -p "$dest"
				tag="enact-bin-58bb60f22987f8af"
				base="https://github.com/tonky/odoo/releases/download/$tag"
				cache_dir="/cache/shared/enact-bin/$tag/$P"
				if [ -d /cache/shared ] && [ -w /cache/shared ]; then
				  mkdir -p "$cache_dir"
				  (
				    flock -x 9
				    for bin in enact enve enact-ebpf-loader odoo-scope; do
				      if [ ! -x "$cache_dir/$bin" ]; then
				        curl -fsSL "$base/$bin-$P" -o "$cache_dir/$bin.tmp.$$"
				        chmod +x "$cache_dir/$bin.tmp.$$"
				        mv -f "$cache_dir/$bin.tmp.$$" "$cache_dir/$bin"
				      fi
				    done
				  ) 9>"$cache_dir/.fetch.lock"
				  cp -f "$cache_dir/enact" "$cache_dir/enve" "$cache_dir/enact-ebpf-loader" "$cache_dir/odoo-scope" "$dest/"
				else
				  curl -fsSL "$base/enact-$P" -o "$dest/enact"
				  curl -fsSL "$base/enve-$P" -o "$dest/enve"
				  curl -fsSL "$base/enact-ebpf-loader-$P" -o "$dest/enact-ebpf-loader"
				  curl -fsSL "$base/odoo-scope-$P" -o "$dest/odoo-scope"
				  chmod +x "$dest/enact" "$dest/enve" "$dest/enact-ebpf-loader" "$dest/odoo-scope"
				fi
				"""
		}
		allow_broad: branch_prefixes: ["mirror-broad/"]
		budget: {enforce: false, untraced_tests: 100, wall_minutes: 30}
		diagnostic_paths: ["${{ runner.temp }}/odoo_tests/**/*.png", "${{ runner.temp }}/odoo_tests/*/chrome_logs/*"]
		workers: {
			github: {
				preset:             "github-public"
				labels:             ["ubuntu-26.04"]
				quota_group:        "github-public"
				tier:               "on_demand"
				available:          20
				cost_per_min:       0
				setup_overhead_sec: 20
				throughput:         1.05
				timeout_minutes:    90
			}
			"mac1": {
				labels:          ["self-hosted", "Linux", "ARM64", "tonky-ci"]
				host_id:         "mac1"
				tier:            "dedicated"
				available:       1
				cost_per_min:    0.010
				throughput:      1.35
				timeout_minutes: 90
				pool: {
					cpus:      16
					memory_mb: 36864
					quantization: {
						label_prefix:       "tonky-ci"
						cpu_step:           1
						memory_step_mb:     1024
						runtime_reserve_mb: 2048
						min: {cpus: 1, memory_mb: 4096}
						max: {cpus: 4, memory_mb: 8192}
						control: {cpus: 2, memory_mb: 6144}
					}
				}
			}
			"standard": {
				labels:          ["self-hosted", "Linux", "X64", "tonky-ci"]
				host_id:         "ibp8"
				tier:            "dedicated"
				available:       1
				cost_per_min:    0.010
				throughput:      1.0
				timeout_minutes: 90
				pool: {
					cpus:      14
					memory_mb: 28672
					quantization: {
						label_prefix:       "tonky-ci"
						cpu_step:           1
						memory_step_mb:     1024
						runtime_reserve_mb: 2048
						min: {cpus: 1, memory_mb: 4096}
						max: {cpus: 4, memory_mb: 8192}
						control: {cpus: 2, memory_mb: 6144}
					}
				}
			}
			l7: {
				labels: ["self-hosted", "Linux", "X64", "tonky-ci"], host_id: "l7", tier: "dedicated", available: 1, cost_per_min: 0.006, throughput: 0.95, timeout_minutes: 90
				pool: {
					cpus: 16, memory_mb: 13312
					quantization: {
						label_prefix:       "tonky-ci"
						cpu_step:           1
						memory_step_mb:     1024
						runtime_reserve_mb: 2048
						min: {cpus: 1, memory_mb: 4096}
						max: {cpus: 6, memory_mb: 8192}
						control: {cpus: 2, memory_mb: 6144}
					}
				}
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
