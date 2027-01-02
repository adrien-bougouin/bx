#!/usr/bin/env bash
#
# Builtins overrides to enforce bx's runtime behavior.

__BX_OVERRIDES_PATH__="${__BX_SRC_PATH__}/overrides"

readonly __BX_OVERRIDES_PATH__

################################################################################
# Execute a builtin on behalf of an override, suppressing its stderr and
# reporting failures relative to the caller's source location. Returns with the
# builtin's status on failure.
#
# Arguments:
#   - The builtin's name followed by its arguments (e.g. `set -o pipefail`).
#
# Returns:
#   The builtin's own returned status.
################################################################################
_bx::overrides::execute_builtin_as_caller() {
  local builtin_status=0

  if [[ ${BASH_SOURCE[1]-} != "${__BX_OVERRIDES_PATH__}/"* ]]; then
    _bx::abort "internal error: ${FUNCNAME[0]} must be called from an override!"
  fi

  local caller_source="${BASH_SOURCE[2]}"
  local caller_lineno="${BASH_LINENO[1]}"

  if ! { builtin "$@" 2>/dev/null || { builtin_status="$?" && false; }; }; then
    printf "%s: line %d: %s: invalid usage\n" \
      "${caller_source}" \
      "${caller_lineno}" \
      "$*" \
      >&2
  fi

  { return "${builtin_status}"; } 2>/dev/null
}

source "${__BX_OVERRIDES_PATH__}/set.sh"
source "${__BX_OVERRIDES_PATH__}/trap.sh"
