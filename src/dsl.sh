#!/usr/bin/env bash
#
# Domain Specific Language to be used within a Bashfile.

################################################################################
# Invoke a recipe from another recipe, resetting and restoring shell options
# around the invocation.
#
# Arguments:
#   recipe - The recipe name to invoke.
#   args   - Additional arguments forwarded to the recipe.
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

  while (($# > 0)); do
    _bx::recipe::invoke "$1"

    shift
  done

  if [[ ${temporary_auto_confirm} == "${__BOOL_TRUE__}" ]]; then
    _bx::options::disable_auto_confirm
  fi

  _bx::utils::shell::restore_options "${options}"
}
