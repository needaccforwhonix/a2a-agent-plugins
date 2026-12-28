---
name: sovereign-a2a-mesh
description: >-
  Orchestrate multi-agent workflows over A2A v1.0.1/v1.1.0-rc (lf.a2a.v1) using
  a2a-cli, Desktop Sensory Mesh ingress, parallel DAG fan-out, lossless CRDT
  artifact merging, and quota-optimized local-first swarm routing. Use when
  discovering A2A agents, streaming tasks, coordinating multi-agent DAGs, or
  optimizing token and quota consumption across local and remote agents.
license: Apache-2.0
metadata:
  protocol: lf.a2a.v1
  versions: "1.0.1, 1.1.0-rc"
---

# Sovereign A2A Mesh Orchestration

Drive interoperable Agent2Agent (`lf.a2a.v1`) swarms with deterministic execution, lossless CRDT convergence, and minimal token/quota overhead.

## 1. Normative `lf.a2a.v1` Protocol Surface

Always target A2A v1.0.1 / v1.1.0-rc endpoints with explicit `A2A-Version` headers (`1.0`, `1.0.1`, `1.1`, `1.1.0-rc`):

| Operation | JSON-RPC / HTTP Method | Purpose |
| --- | --- | --- |
| Discover agent | `GET /.well-known/agent-card.json` (alias `/.well-known/agent.json`) | Fetch `supportedInterfaces[]`, `capabilities`, `skills`, input/output modes |
| Extended card | `GetExtendedAgentCard` | Fetch authenticated extended capabilities |
| Dispatch work | `SendMessage` | Synchronous request returning a `Message` or `Task` |
| Stream work | `SendStreamingMessage` | Server-Sent Events (SSE) live task status and artifact deltas |
| Inspect task | `GetTask` | Retrieve current `Task` state, `generation`, and `TimelineEntry` history |
| Enumerate tasks | `ListTasks` | List tasks scoped by `contextId` or status |
| Re-attach SSE | `SubscribeToTask` | Resume streaming an in-flight task |
| Abort task | `CancelTask` | Request graceful task cancellation |

Reject legacy v0.3 method names (`message/send`, `tasks/get`, `tasks/create`) with JSON-RPC `-32601`. Handle invalid parameters with `-32602` and missing tasks with `-32001`.

## 2. Driving Mesh Nodes via `a2a-cli`

Resolve all endpoints from environment variables (`A2A_CORE_URL`, `A2ACLI_AGENT_CARD`, `NATS_URL`) rather than hardcoded hosts or paths:

```bash
# 1. Verify agent card and negotiated transport
a2a card get "${A2A_CORE_URL:-http://127.0.0.1:4020}"

# 2. Send a structured task and stream SSE updates as JSON
a2a send -a "${A2A_CORE_URL:-http://127.0.0.1:4020}" --stream -o json \
  --context-id "${A2A_CONTEXT_ID}" \
  "Execute verification slice and emit SHA-256 artifact digest"

# 3. Poll or re-subscribe to a long-running task
a2a task get -a "${A2A_CORE_URL:-http://127.0.0.1:4020}" "${TASK_ID}" --wait --poll-interval 2s
a2a task subscribe -a "${A2A_CORE_URL:-http://127.0.0.1:4020}" "${TASK_ID}"

# 4. List or cancel tasks in the active mesh
a2a task list -a "${A2A_CORE_URL:-http://127.0.0.1:4020}"
a2a task cancel -a "${A2A_CORE_URL:-http://127.0.0.1:4020}" "${TASK_ID}"
```

## 3. Desktop Sensory -> Parallel DAG -> CRDT Merge -> Action Pipeline

Structure autonomous multi-agent execution into four deterministic stages:

1. **Desktop Sensory Ingress**:
   - Capture state transitions via event-driven native watchers (NATS JetStream subjects, terminal exit telemetry, structured UI/window descriptors) instead of polling loops.
   - Normalize each observation into an immutable `lf.a2a.v1` Part tagged with UTC timestamp and `sha256` content digest.
2. **Parallel DAG Fan-Out**:
   - Decompose work into an acyclic graph of independent slices with disjoint write ownership (one worker per file/module boundary).
   - Dispatch leaf slices concurrently via `SendStreamingMessage` or `a2a send --async`, passing a shared `contextId`.
3. **Lossless CRDT Artifact Merge**:
   - Combine worker artifacts using a commutative, associative, idempotent join:
     - Deduplicate artifacts by `(artifactId, sha256)`.
     - Take the set-union of `parts[]` and `provenance[]` metadata.
     - Advance `Task.generation` monotonically and append a `TimelineEntry` for every state transition.
   - Never silently drop conflicting outputs; preserve both branches with provenance until an authoritative verifier resolves them.
4. **Verified Action Emission**:
   - Gate side-effecting actions on deterministic verification (`temperature = 0.01`, `go vet`, `go test -race`, `jq .`).
   - Record every approved action in an append-only WORM SHA-256 ledger before notifying downstream subscribers.

## 4. Quota-Optimized Swarm Routing

Minimize cloud token expenditure and latency without degrading quality:

- **Local-First Routing**: Route embeddings, classification, reranking, and deterministic code checks to local env-resolved inference endpoints (`LITELLM_BASE_URL`, `EMBEDDING_GEMMA2_URL`, `DIFFUSION_GEMMA_URL`) before invoking remote APIs.
- **Strict Law XXI Isolation**: Never fall back between embedding spaces (256D Jina v5 vs. 768D EmbeddingGemma-2 vs. 4096D Nemotron-8B). Fail fast with `HTTP 503` on model mismatch.
- **Progressive Disclosure**: Keep active rules concise (<24 KB per file, <20k tokens aggregate) and load deep runbooks only when triggered.
- **Event-Driven Waiting**: Park idle workers on reactive message boards or NATS subscriptions rather than fixed-interval polling loops.
- **Targeted Peer Addressing**: Mention only the specific next-hop peer (`@verifier`, `@author`) on intermediate handoffs; wake the coordinator only on final delivery or blocking escalations.

## 5. Verification Checklist

Run these checks against any A2A v1.1 mesh node:

```bash
# Validate AgentCard JSON and required lf.a2a.v1 fields
curl -fsS "${A2A_CORE_URL:-http://127.0.0.1:4020}/.well-known/agent-card.json" \
  | jq -e '.name and (.supportedInterfaces | length > 0) and .capabilities and .skills'

# Verify legacy v0.3 method rejection (-32601)
curl -fsS -X POST "${A2A_CORE_URL:-http://127.0.0.1:4020}/rpc" \
  -H "Content-Type: application/json" \
  -H "A2A-Version: 1.1.0-rc" \
  -d '{"jsonrpc":"2.0","id":"1","method":"message/send","params":{}}' \
  | jq -e '.error.code == -32601'
```
