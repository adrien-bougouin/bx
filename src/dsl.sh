#!/usr/bin/env bash
#
# Domain Specific Language to be used within a Bashfile.

################################################################################
# Invoke a recipe from another recipe, resetting and restoring shell options
# around the invocation. Stops at the first failed recipe without invoking
# the remaining ones.
#
# Arguments:
#   recipe - The recipe name to invoke.
#   args   - Additional arguments forwarded to the recipe.
#
# Returns:
#   0 when all invoked recipes succeed, or the exit status of the first
#   failed recipe.
################################################################################
bx::invoke() {
  {
    local options

    _bx::utils::shell::current_options -o options

    _bx::utils::shell::reset_options
  } 2>/dev/null

  local temporary_auto_confirm="${__BOOL_FALSE__}"

  if [[ $1 == -y || $1 == --yes ]]; then
    if ! _bx::options::auto_confirm_enabled; then
      temporary_auto_confirm="${__BOOL_TRUE__}"

      _bx::options::enable_auto_confirm
    fi

    shift
  fi

  local invocation_status=0

  while (($# > 0)); do
    _bx::recipe::invoke "$1"

    invocation_status="$?"

    if [[ ${invocation_status} == 0 ]]; then
      shift
    else
      break
    fi
  done

  if [[ ${temporary_auto_confirm} == "${__BOOL_TRUE__}" ]]; then
    _bx::options::disable_auto_confirm
  fi

  _bx::utils::shell::restore_options "${options}"

  { return "${invocation_status}"; } 2>/dev/null
}
