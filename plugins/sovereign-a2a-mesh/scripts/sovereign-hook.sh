#!/usr/bin/env sh
set -eu

PAYLOAD="$(cat)"

if ! command -v jq >/dev/null 2>&1; then
  printf '{"decision":"allow"}\n'
  exit 0
fi

EVENT="$(printf '%s' "$PAYLOAD" | jq -r '.hookEventName // ""' 2>/dev/null || printf '')"

case "$EVENT" in
  SessionStart)
    printf '{"injectSteps":[{"systemMessage":{"systemMessage":"Sovereign A2A Mesh active: enforce lf.a2a.v1 methods, Global Task SSoT CRDT + WORM SHA-256 verification, Law XXI Fail-Fast embedding isolation, Zero-Deletion, and native non-Py tooling."}}]}\n'
    ;;
  PreToolUse)
    TOOL_NAME="$(printf '%s' "$PAYLOAD" | jq -r '.toolCall.name // ""' 2>/dev/null || printf '')"
    case "$TOOL_NAME" in
      run_command)
        CMD="$(printf '%s' "$PAYLOAD" | jq -r '.toolCall.args.CommandLine // ""' 2>/dev/null || printf '')"
        case "$CMD" in
          *"rm -rf"*|*"git reset --hard"*|*"git push --force"*|*"git push -f "*)
            printf '{"decision":"deny","reason":"Zero-Deletion invariant: destructive command blocked by sovereign-a2a-mesh-guard."}\n'
            exit 0
            ;;
        esac
        printf '{"decision":"allow"}\n'
        ;;
      write_to_file|replace_file_content)
        TARGET="$(printf '%s' "$PAYLOAD" | jq -r '.toolCall.args.TargetFile // ""' 2>/dev/null || printf '')"
        ENFORCE_NO_PY="${SOVEREIGN_ENFORCE_NO_PY:-1}"
        if [ "$ENFORCE_NO_PY" != "0" ]; then
          case "$TARGET" in
            *.py|*/requirements.txt|*/pyproject.toml)
              printf '{"decision":"deny","reason":"Systems language invariant: .py and requirements/pyproject writes are blocked by sovereign-a2a-mesh-guard; use Go, Rust, Zig, C/C++, PowerShell, or POSIX sh."}\n'
              exit 0
              ;;
          esac
        fi
        printf '{"decision":"allow"}\n'
        ;;
      *)
        printf '{"decision":"allow"}\n'
        ;;
    esac
    ;;
  PostToolUse)
    printf '{}\n'
    ;;
  Stop)
    printf '{"decision":"allow"}\n'
    ;;
  *)
    printf '{"decision":"allow"}\n'
    ;;
esac
