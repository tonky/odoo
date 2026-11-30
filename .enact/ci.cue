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
		dispatch: "work_stealing"
		work_stealing: {
			hosted_workers:      12
			self_hosted_workers: 8
			lease_ttl_sec:       300
			heartbeat_sec:       60
			max_worker_minutes:  60
		}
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
				  aarch64|arm64)
				    P=linux-aarch64
				    S_enact="2b736787368b917e5ac637324ad7f1aa40775c424ce3b76a876f1c20142a5d7f"
				    S_enve="7613bb238763d12cfd0e9c82c91f3c4faa549cae0394307009c08defd7277aaa"
				    S_loader="44c8ad37bbf888e130d43bc135ab731ce3f283ab13aa90f53d46a93f3fff66e3"
				    S_scope="e00b40ee7cba02e026699ae0ae912ad543fe4fc146536cc5e72f805a79585943"
				    ;;
				  *)
				    P=linux-x86_64
				    S_enact="7bb5c92714f60a8c876ff51ae6f3900bc1c2ee5f884f6f498f4df3bdef3188d9"
				    S_enve="8adb0629da75b1ff236b0e1147c52e3281577f7351f426d809f54a5546b8ae85"
				    S_loader="9da81eb221395af07af22ad2098c1c89dc3cfb1b1ee6a44884355a8410f902e4"
				    S_scope="a0c6cfcb0f44247e1e5bc164afd5cd47dc3387afffe57d7ce384fcd48241fc6f"
				    ;;
				esac
				dest="${ENACT_BINARIES_DIR:-bin}/$P"
				mkdir -p "$dest"
				tag="enact-bin-48275abc6d7fce7c"
				base="https://github.com/tonky/odoo/releases/download/$tag"
				cache_dir="/cache/shared/enact-bin/$tag/$P"
				verify_dest() {
				  printf '%s  %s\n' "$S_enact" "$dest/enact" "$S_enve" "$dest/enve" "$S_loader" "$dest/enact-ebpf-loader" "$S_scope" "$dest/odoo-scope" | sha256sum -c - >/dev/null
				}
				if [ -d /cache/shared ] && [ -w /cache/shared ] && command -v flock >/dev/null 2>&1; then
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
				  if ! verify_dest; then
				    echo "enact-bin host cache digest mismatch; re-fetching directly from release..." >&2
				    curl -fsSL "$base/enact-$P" -o "$dest/enact"
				    curl -fsSL "$base/enve-$P" -o "$dest/enve"
				    curl -fsSL "$base/enact-ebpf-loader-$P" -o "$dest/enact-ebpf-loader"
				    curl -fsSL "$base/odoo-scope-$P" -o "$dest/odoo-scope"
				    chmod +x "$dest/enact" "$dest/enve" "$dest/enact-ebpf-loader" "$dest/odoo-scope"
				    verify_dest
				  fi
				else
				  curl -fsSL "$base/enact-$P" -o "$dest/enact"
				  curl -fsSL "$base/enve-$P" -o "$dest/enve"
				  curl -fsSL "$base/enact-ebpf-loader-$P" -o "$dest/enact-ebpf-loader"
				  curl -fsSL "$base/odoo-scope-$P" -o "$dest/odoo-scope"
				  chmod +x "$dest/enact" "$dest/enve" "$dest/enact-ebpf-loader" "$dest/odoo-scope"
				  verify_dest
				fi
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
