package replay

let J = pipeline.#jobs

_stages: [
	{name: "preflight", select: [J.lint], fail_fast: true, services: "disabled"},
	{name: "repo_lint", select: [J.repo_lint], fail_fast: false, services: "on_demand"},
	{name: "tests", matrix: true, select: [J.test, J.hoot_desktop, J.hoot_mobile], fail_fast: false, services: "on_demand"},
]

pipeline: {
	caches: "templates": {
		name:             "Postgres template dumps"
		arch_independent: true
		paths:            [".enact/state/templates"]
		version:          "2"
		used_by: jobs: ["pylint", "repo_lint"]
	}
	toolchain: python: {
		package_manager: "uv"
		install:         "uv sync --frozen --exact --quiet && bash helpers/odoo-manifests.sh"
		outputs:         [".venv/pyvenv.cfg"]
	}
	ci: {
		gate: true
		soft_placement: {fallback_seconds: 15, ranked_fallback: true, weight_by_planned_host: true}
		plan_artifact: true
		scheduler: {makespan_tolerance: 1.05, max_matrix_size: 200, default_startup_sec: 45}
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
				  aarch64|arm64) P=linux-aarch64; S_enact="62b8cdcab241e8297f8f8de9e69d6587e35df87f1cf54602286965b7c98b7839"; S_enve="9dbb6bac081c80b786738bc586142969dfbca34e7d073487386f75ff862dcf1e"; S_loader="427e6d20b9e9a4de365ff8f391d02827140f15fafa56ca817b893829a34c753d"; S_scope="32a58d019352a44cf540a821b0927f8a000b842efe8e29a2e1b241773bb68b95" ;;
				  *) P=linux-x86_64; S_enact="c83232c35f18b4d03b0722df75432db90190f62ec3af0b4fd6840d83569f9887"; S_enve="485f6451b6ebdeed4fc5fb977aba43df036553cb8581bdac00072f9493a2bfb4"; S_loader="8b01d4049c8955e1a83c954291c8b696aaa8246cf43af745013ddde519ce3e14"; S_scope="c908665aa0b6fb5f125afcd9454011601a2e74128d6f580e7c7897a51efdd9c7" ;;
				esac
				tag="enact-bin-f071aeba26687c75-cb-9c566929b171"
				base="https://github.com/tonky/odoo/releases/download/$tag"
				dest="${ENACT_BINARIES_DIR:-bin}/$P"
				mkdir -p "$dest"
				bins=(enact enve enact-ebpf-loader odoo-scope)
				verify_bins() { local s="${2:-}"; printf '%s  %s\\n' "$S_enact" "$1/enact$s" "$S_enve" "$1/enve$s" "$S_loader" "$1/enact-ebpf-loader$s" "$S_scope" "$1/odoo-scope$s" | sha256sum -c --quiet -; }
				dl() { for b in "${bins[@]}"; do curl -fsSL --retry 4 --retry-all-errors --retry-delay 2 --connect-timeout 20 --max-time 120 "$base/$b-$P" -o "$1/$b$2"; done; }
				if [ -d /cache/shared ] && [ -w /cache/shared ] && command -v flock >/dev/null 2>&1; then
				  cdir="/cache/shared/enact-bin/$tag/$P"
				  mkdir -p "$cdir"
				  ( flock -x 9
				    trap 'rm -f "$cdir"/*.tmp.$$' EXIT
				    if [ ! -f "$cdir/.complete" ] || ! verify_bins "$cdir"; then
				      rm -f "$cdir/.complete"
				      dl "$cdir" ".tmp.$$"
				      verify_bins "$cdir" ".tmp.$$"
				      for b in "${bins[@]}"; do chmod +x "$cdir/$b.tmp.$$" && mv -f "$cdir/$b.tmp.$$" "$cdir/$b"; done
				      touch "$cdir/.complete"
				    fi
				    cp -f "$cdir/enact" "$cdir/enve" "$cdir/enact-ebpf-loader" "$cdir/odoo-scope" "$dest/"
				  ) 9>"$cdir/.fetch.lock"
				else
				  dl "$dest" "" && chmod +x "$dest/enact" "$dest/enve" "$dest/enact-ebpf-loader" "$dest/odoo-scope"
				fi
				verify_bins "$dest"
				"""
		}
		allow_broad: branch_prefixes: ["mirror-broad/"]
		budget: {enforce: false, untraced_tests: 100, wall_minutes: 30}
		diagnostic_paths: [
			"${{ runner.temp }}/odoo_tests/**/*.png",
			"${{ runner.temp }}/odoo_tests/*/chrome_logs/*",
			"${{ runner.temp }}/odoo_durations/**/*.json",
		]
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
				throughput:      1.6
				timeout_minutes: 90
				pool: {
					cpus:      16
					memory_mb: 36864
					quantization: {
						label_prefix:       "tonky-ci"
						cpu_step:           1
						memory_step_mb:     1024
						runtime_reserve_mb: 2048
						min: {cpus: 1, memory_mb: 3072}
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
						min: {cpus: 1, memory_mb: 3072}
						max: {cpus: 4, memory_mb: 8192}
						control: {cpus: 2, memory_mb: 6144}
					}
				}
			}
			l7: {
				labels: ["self-hosted", "Linux", "X64", "tonky-ci"], host_id: "l7", tier: "dedicated", available: 1, cost_per_min: 0.006, throughput: 1.35, timeout_minutes: 90
				pool: {
					cpus: 16, memory_mb: 13312
					quantization: {
						label_prefix:       "tonky-ci"
						cpu_step:           1
						memory_step_mb:     1024
						runtime_reserve_mb: 2048
						min: {cpus: 1, memory_mb: 3072}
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
