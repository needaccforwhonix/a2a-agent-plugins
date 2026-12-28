# Sovereign A2A Mesh (`sovereign-a2a-mesh`)

A Zero-Python, production-grade Antigravity plugin unifying **A2A v1.0.1 / v1.1.0-rc (`lf.a2a.v1`)** multi-agent orchestration, **Desktop Sensory Mesh** parallel DAG pipelines, **Global Task SSoT CRDT** convergence with **WORM SHA-256** verification, and **quota-optimized swarm routing**.

## Architecture

```text
Desktop Sensory Ingress (NATS / Telemetry / UI Events)
          │
          ▼
Parallel DAG Fan-Out (lf.a2a.v1 SendStreamingMessage / a2a-cli)
          │
          ▼
Lossless CRDT Artifact & Task Merge (Task.generation + SHA-256 dedup)
          │
          ▼
Verified Action + Append-Only WORM SHA-256 Ledger (Zero-Deletion)
```

## Bundle Manifest

| Path | Type | Purpose |
| --- | --- | --- |
| [`plugin.json`](./plugin.json) | Manifest | Native Antigravity & Agent Plugins v1.0.0 metadata |
| [`hooks.json`](./hooks.json) | Lifecycle Hooks | Root-level camelCase protojson guards (`SessionStart`, `PreToolUse`, `PostToolUse`, `Stop`) |
| [`mcp_config.json`](./mcp_config.json) | MCP Config | Env-resolved Streamable HTTP (`/mcp`) endpoints for A2A gateway, Global Task SSoT, and OACE router |
| [`scripts/sovereign-hook.sh`](./scripts/sovereign-hook.sh) | Hook Runtime | Pure POSIX sh + `jq` lifecycle guard enforcing Zero-Deletion and native-stack invariants |
| [`rules/sovereign-a2a-invariants.md`](./rules/sovereign-a2a-invariants.md) | Governance Rule | Normative `lf.a2a.v1` methods, Law XXI Fail-Fast embedding isolation, No-Python, Zero-Deletion |
| [`skills/sovereign-a2a-mesh/SKILL.md`](./skills/sovereign-a2a-mesh/SKILL.md) | Skill | A2A v1.0.1/v1.1.0-rc, `a2a-cli`, Desktop Sensory -> Parallel DAG -> CRDT Merge -> Action, quota routing |
| [`skills/global-task-ssot/SKILL.md`](./skills/global-task-ssot/SKILL.md) | Skill | Global Task SSoT CRDT workflow, WORM SHA-256 chain verification, SSoF elimination |

## Environment Variables

All endpoints and data directories are resolved dynamically at runtime with safe localhost defaults:

| Variable | Default | Description |
| --- | --- | --- |
| `SOVEREIGN_A2A_MCP_URL` | `http://127.0.0.1:8087/mcp` | Streamable HTTP MCP endpoint for the A2A gateway |
| `GLOBAL_TASK_SSOT_MCP_URL` | `http://127.0.0.1:28099/mcp` | Streamable HTTP MCP endpoint for Global Task SSoT |
| `OACE_MCP_URL` | `http://127.0.0.1:9989/mcp` | Streamable HTTP MCP endpoint for OACE capability routing |
| `A2A_CORE_URL` | `http://127.0.0.1:4020` | Base URL for `a2a-core-engine` (`/.well-known/agent-card.json`) |
| `NATS_URL` | `nats://127.0.0.1:4222` | NATS JetStream bus for event-driven sensory and CRDT replication |
| `GLOBAL_TASK_SSOT_DATA_DIR` | `./state/global_task_ssot` | Local replica directory for CRDT snapshots and WORM ledger |
| `SOVEREIGN_ENFORCE_NO_PY` | `1` | Set to `0` only if an external legacy workspace requires read/write compatibility |

## Validation & Audit

Validate JSON manifests, test the lifecycle hook script, and run the 6-dimension `agy-loom` plugin auditor:

```bash
# 1. Validate all JSON files
jq . plugin.json hooks.json mcp_config.json > /dev/null

# 2. Smoke-test lifecycle hook protojson outputs
printf '{"hookEventName":"SessionStart"}\n' | ./scripts/sovereign-hook.sh | jq .
printf '{"hookEventName":"PreToolUse","toolCall":{"name":"run_command","args":{"CommandLine":"rm -rf /tmp/x"}}}\n' | ./scripts/sovereign-hook.sh | jq -e '.decision == "deny"'

# 3. Run agy-loom 6-dimension audit
go run ./cmd/agy-loom audit /path/to/plugins/sovereign-a2a-mesh
```

## License

Licensed under the [Apache License 2.0](../../LICENSE).
