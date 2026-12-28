---
description: Sovereign A2A Mesh governance invariants covering lf.a2a.v1 protocol compliance, Law XXI embedding isolation, native systems tooling, Zero-Deletion WORM immutability, and portable env-resolved configuration.
---

# Sovereign A2A Mesh Invariants

## 1. Strict A2A v1.0.1 / v1.1.0-rc (`lf.a2a.v1`) Compliance

- **Normative RPC Methods Only**: Every A2A client and server MUST use exclusively `lf.a2a.v1` JSON-RPC 2.0 / HTTP methods:
  - `SendMessage`
  - `SendStreamingMessage` (SSE)
  - `GetTask`
  - `ListTasks`
  - `CancelTask`
  - `SubscribeToTask`
  - `GetExtendedAgentCard`
- **Legacy Method Prohibition**: Legacy v0.3 method names (`message/send`, `tasks/get`, `tasks/create`, `CreateTask`) are forbidden and MUST be rejected with JSON-RPC `-32601` (`Method not found`).
- **Protocol Version Negotiation**: Validate the `A2A-Version` HTTP header against supported versions (`1.0`, `1.0.1`, `1.1`, `1.1.0-rc`).
- **AgentCard Discovery**: Serve spec-compliant AgentCards at `/.well-known/agent-card.json` (and alias `/.well-known/agent.json`) declaring `supportedInterfaces[]`, `capabilities`, `skills`, `defaultInputModes`, and `defaultOutputModes`.
- **v1.1.0-rc Continuity & CRDT Merge**: Track `Task.generation` and `TimelineEntry` records; merge concurrent artifacts losslessly by `(artifactId, sha256)` content digest with set-union of parts and provenance.

## 2. Law XXI: Strict Embedding Isolation & Zero-Fallback

- **Zero-Fallback Rule**: Never fall back across heterogeneous embedding models (e.g., 256D Jina v5 to 768D EmbeddingGemma-2 or 4096D Nemotron-8B). Distinct embedding manifolds are non-isomorphic ($\mathbb{E}[\text{sim}(u, v)] = 0$), and cross-model writes permanently poison vector indices.
- **Fail-Fast Enforcement**: When a requested embedding model is unavailable or mismatched, return `HTTP 503 Service Unavailable` immediately or hold the payload in a transactional queue until the exact model recovers.
- **1-DB-Per-Model & GPU-Only**: Isolate each model into its own physical database and vector collection with schema-level `CHECK(model_signature = '...' AND dimension = ...)` locks, executing exclusively on GPU accelerators.

## 3. Native Systems Programming Mandate (No-Python Policy)

- **Approved Languages**: Implement all new daemons, hooks, MCP servers, CLIs, and automation in **Go** (`CGO_ENABLED=0`), **Rust**, **C++**, **Zig**, **C**, **PowerShell 7+**, or **POSIX sh**.
- **Prohibition**: Do not introduce `.py` scripts, `requirements.txt`, `pyproject.toml`, or `pip`/`uvx` invocations into plugin bundles or runtime services.

## 4. Zero-Deletion & WORM Immutability

- **No Destructive Commands**: Never execute `rm -rf`, `git reset --hard`, `git push --force`, or unverified file deletion.
- **Quarantine & Hash-Chain Verification**: Archive superseded artifacts to a quarantine buffer with SHA-256 verification and record state transitions in append-only WORM ledgers.

## 5. Portability, Security & Context Budget

- **Dynamic Environment Resolution**: Never hardcode user-specific home paths or static service ports in code or manifests; resolve endpoints and directories dynamically from environment variables or `.env`.
- **Credential Hygiene**: Never commit static service-account JSON keys, private keys, or public IAM bindings.
- **Strict Protojson Hooks**: Place `hooks.json` at the plugin root and emit strictly camelCase protojson payloads (`decision`, `reason`, `injectSteps`, `overwriteResult`).
- **Rule Budget Discipline**: Keep every rule file strictly under `24,000` bytes and aggregate active rules well within the `20,000`-token `defaultRulesBudget`.
