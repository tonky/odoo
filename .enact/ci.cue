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
		used_by: jobs: ["test", "pylint", "repo_lint", "hoot_desktop", "hoot_mobile"]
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
				  aarch64|arm64) P=linux-aarch64; S_enact="c88fe965bf9b782e45c3c6f20a9e0cd9e720628384256ed02468c1405fc4a0bd"; S_enve="d78635dbc6e4b4b53a1513803adc8820bd35a6502cc2b338b48619423d6b155c"; S_loader="6ab495758038232a297acf4189f9a304e8b1221c3a2312363c14cf146ffdeb50"; S_scope="32a58d019352a44cf540a821b0927f8a000b842efe8e29a2e1b241773bb68b95" ;;
				  *) P=linux-x86_64; S_enact="dfdf28f7f4b84762400169860a239b73cdc46300d1592d7be5c83125afabfd35"; S_enve="7180ed5031992354190f1378012af6817391dbe3a61892c9d102c84dbfa05f5a"; S_loader="6395cdfda9a043813803894cde8c6d2a3e0d8e38b894b231e4ac4ed35a6efd44"; S_scope="c908665aa0b6fb5f125afcd9454011601a2e74128d6f580e7c7897a51efdd9c7" ;;
				esac
				tag="enact-bin-1e7530cc60ce3262-cb-9c566929b171"
				base="https://github.com/tonky/odoo/releases/download/$tag"
				dest="${ENACT_BINARIES_DIR:-bin}/$P"
				mkdir -p "$dest"
				bins=(enact enve enact-ebpf-loader odoo-scope)
				verify_bins() { printf '%s  %s\\n' "$S_enact" "$1/enact" "$S_enve" "$1/enve" "$S_loader" "$1/enact-ebpf-loader" "$S_scope" "$1/odoo-scope" | sha256sum -c --quiet -; }
				dl() { for b in "${bins[@]}"; do curl -fsSL --retry 4 --retry-all-errors --retry-delay 2 --connect-timeout 20 --max-time 120 "$base/$b-$P" -o "$1/$b$2"; done; }
				if [ -d /cache/shared ] && [ -w /cache/shared ] && command -v flock >/dev/null 2>&1; then
				  cdir="/cache/shared/enact-bin/$tag/$P"
				  mkdir -p "$cdir"
				  ( flock -x 9
				    if [ ! -f "$cdir/.complete" ] || ! verify_bins "$cdir"; then
				      rm -f "$cdir/.complete"
				      dl "$cdir" ".tmp.$$"
				      for b in "${bins[@]}"; do chmod +x "$cdir/$b.tmp.$$" && mv -f "$cdir/$b.tmp.$$" "$cdir/$b"; done
				      verify_bins "$cdir" && touch "$cdir/.complete"
				    fi
				  ) 9>"$cdir/.fetch.lock"
				  cp -f "$cdir/enact" "$cdir/enve" "$cdir/enact-ebpf-loader" "$cdir/odoo-scope" "$dest/"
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
