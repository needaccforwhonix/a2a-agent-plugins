---
name: global-task-ssot
description: >-
  Manage distributed multi-agent task state using the Global Task SSoT CRDT
  engine, verify tamper-evident WORM SHA-256 hash chains, and eliminate Single
  Sources of Failure (SSoF). Use when creating, claiming, merging, or auditing
  tasks across concurrent agents, recovering from split-brain state, or
  verifying immutable audit trails.
license: Apache-2.0
metadata:
  architecture: crdt-worm-ssot
  hash_algorithm: sha256
---

# Global Task SSoT CRDT & WORM Verification

Maintain a conflict-free, tamper-evident Single Source of Truth (SSoT) for tasks across distributed swarms while eliminating Single Sources of Failure (SSoF).

## 1. CRDT State Model

Every task record is a convergent state-based CRDT (`join-semilattice`):

- **Identity**: Globally unique `taskId` paired with `contextId` and monotonically increasing `generation` (Lamport / vector clock).
- **LWW-Register Fields**: Mutable scalar metadata (`status`, `owner`, `priority`, `updatedAt`) resolves deterministically by highest `(generation, timestamp, nodeId)` tuple.
- **OR-Set Collections**: Tags, `dependencies[]`, `artifacts[]`, and `provenance[]` merge via set-union with tombstone-aware causal contexts so concurrent additions never overwrite each other.
- **Semilattice Laws**: Every merge operation satisfies:
  - Commutativity: `merge(A, B) == merge(B, A)`
  - Associativity: `merge(merge(A, B), C) == merge(A, merge(B, C))`
  - Idempotence: `merge(A, A) == A`

## 2. WORM SHA-256 Hash-Chain Invariant

All state mutations append an immutable event record to the WORM ledger (`GLOBAL_TASK_SSOT_LEDGER`, default resolved from environment):

```json
{
  "seq": 42,
  "timestamp": "2026-12-28T05:30:00Z",
  "event": "TASK_MERGED",
  "taskId": "task-a2a-v11-migration",
  "generation": 7,
  "prevHash": "<64-hex-sha256-of-seq-41>",
  "payloadHash": "<64-hex-sha256-of-canonical-payload>",
  "recordHash": "<64-hex-sha256-of-prevHash-plus-canonical-event>"
}
```

Verification rules:

1. Record `seq = 1` anchors to the well-known genesis digest (`64` zeros).
2. For every subsequent record `i`, `record[i].prevHash == record[i-1].recordHash`.
3. Recomputing `SHA-256` over the canonical JSON fields MUST match `record[i].recordHash`.
4. Any mismatch, truncation, or out-of-order sequence immediately fails verification with a non-zero exit code.

## 3. Eliminating Single Sources of Failure (SSoF)

Replace fragile single-file task trackers with a resilient three-layer topology:

1. **Local Sovereign Replica**: Each node persists its own CRDT snapshot and append-only WORM ledger under `$GLOBAL_TASK_SSOT_DATA_DIR`.
2. **Event Bus Replication**: State deltas publish over NATS JetStream (`${NATS_URL:-nats://127.0.0.1:4222}`) on subject `sovereign.tasks.delta.v1`; offline nodes catch up by replaying missed sequence numbers and running CRDT `merge`.
3. **Quarantine-Only Retention**: Superseded or cancelled tasks transition to `CANCELED` / `ARCHIVED` status in the CRDT rather than being physically deleted, upholding the Zero-Deletion invariant.

## 4. Standard Operational Workflow

Resolve binaries and data paths from `PATH` and environment variables (`GLOBAL_TASK_SSOT_BIN`, `GLOBAL_TASK_SSOT_DATA_DIR`):

```bash
# 1. Verify WORM SHA-256 chain integrity before mutating state
"${GLOBAL_TASK_SSOT_BIN:-global-task-ssot}" verify \
  --data-dir "${GLOBAL_TASK_SSOT_DATA_DIR:-./state/global_task_ssot}"

# 2. Register or update a task with explicit owner and priority
"${GLOBAL_TASK_SSOT_BIN:-global-task-ssot}" upsert \
  --data-dir "${GLOBAL_TASK_SSOT_DATA_DIR:-./state/global_task_ssot}" \
  --id "task-001" \
  --owner "a2a-core" \
  --status "IN_PROGRESS" \
  --priority "P0"

# 3. Merge a peer CRDT snapshot exported from another worker or node
"${GLOBAL_TASK_SSOT_BIN:-global-task-ssot}" merge \
  --data-dir "${GLOBAL_TASK_SSOT_DATA_DIR:-./state/global_task_ssot}" \
  --peer-snapshot "${PEER_SNAPSHOT_JSON}"

# 4. Export deterministic SSoT view for A2A ListTasks / TimelineEntry sync
"${GLOBAL_TASK_SSOT_BIN:-global-task-ssot}" export \
  --data-dir "${GLOBAL_TASK_SSOT_DATA_DIR:-./state/global_task_ssot}" \
  | jq '{taskCount: (.tasks | length), generation: .generation}'
```

## 5. Audit & Recovery Procedure

If a node experiences crash recovery or network partition:

1. Run `verify` on the local WORM ledger to confirm zero corruption.
2. Quarantine any corrupted trailing partial line to a timestamped backup before replaying from NATS JetStream or a verified peer snapshot.
3. Re-run `merge` across all available peer snapshots; CRDT commutativity and idempotence guarantee identical converged state on every node.
4. Confirm `verify` exits `0` and publish the converged tip digest to the swarm board.
