#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/godot_common.sh"
resolve_godot
prepare_x11_input
renderer=gl_compatibility
while [[ $# -gt 0 ]]; do
  case "$1" in
    --nvidia) enable_nvidia; shift ;;
    --renderer)
      case "${2:-}" in
        compat) renderer=gl_compatibility ;;
        mobile) renderer=mobile ;;
        forward) renderer=forward_plus ;;
        *) echo 'Expected --renderer compat, mobile or forward.' >&2; exit 2 ;;
      esac
      shift 2 ;;
    *) echo 'Usage: bash scripts/sandbox.sh [--nvidia] [--renderer compat|mobile|forward]' >&2; exit 2 ;;
  esac
done
exec "$ARCA_GODOT" --path "$ARCA_ROOT" --display-driver x11 --rendering-method "$renderer" res://arca/sandbox/lab/visual_lab.tscn
