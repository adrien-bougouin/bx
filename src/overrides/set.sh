#!/usr/bin/env bash
#
# Override for the `set` builtin.

_bx::recipe_registry::register_ignore_patterns "^set$"

################################################################################
# Override the `set` builtin to align xtrace with bx's quiet option, reporting
# invalid arguments relative to the caller.
#
# Arguments:
#   - The arguments to pass to the `set` builtin.
#
# Returns:
#   The builtin set's own returned status.
################################################################################
set() {
  {
    local reenable_xtrace="${__BOOL_FALSE__}"

    if shopt -qo xtrace; then
      if (builtin set "$@" >/dev/null && shopt -qo xtrace); then
        reenable_xtrace="${__BOOL_TRUE__}"
      fi
    fi

    builtin set +x
  } 2>/dev/null

  _bx::overrides::execute_builtin_as_caller set "$@"

  {
    local set_status="$?"

    if ! _bx::options::xtrace_enabled; then
      builtin set +x
    elif [[ ${reenable_xtrace} == "${__BOOL_TRUE__}" ]]; then
      builtin set -x
    fi

    return "${set_status}"
  } 2>/dev/null
}
