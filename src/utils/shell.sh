#!/usr/bin/env bash
#
# Shell utilities for the bx tool.

################################################################################
# Capture the current shell options state as replayable `set` and `shopt`
# commands, into a caller-specified variable.
#
# Arguments:
#   -o options_var - (Optional) Name of the variable to receive the replayable
#                    commands.
#
# Outputs:
#   The replayable commands when `-o` is not used.
################################################################################
_bx::utils::shell::current_options() {
  local replayable_options=()

  replayable_options+=("builtin set")
  while IFS= read -r set_cmd; do
    replayable_options+=("${set_cmd#set}")
  done < <(shopt -p -o)

  local shopts_u=()
  local shopts_s=()
  while IFS= read -r shopt_cmd; do
    if [[ ${shopt_cmd} == 'shopt -u'* ]]; then
      shopts_u+=("${shopt_cmd#shopt -u}")
    else
      shopts_s+=("${shopt_cmd#shopt -s}")
    fi
  done < <(shopt -p)

  if ((${#shopts_u[@]} > 0)); then
    replayable_options+=(";" "builtin shopt -u" "${shopts_u[@]}")
  fi

  if ((${#shopts_s[@]} > 0)); then
    replayable_options+=(";" "builtin shopt -s" "${shopts_s[@]}")
  fi

  local output_options=()

  case "${1:-} ${2:-}" in
    '-o '?*) output_options=(-v "$2") ;;
  esac

  # shellcheck disable=SC2059
  printf ${output_options[@]+"${output_options[@]}"} "%s" "${replayable_options[*]}"
}

__BX_ORIGINAL_SHOPTS__=""

_bx::utils::shell::current_options -o __BX_ORIGINAL_SHOPTS__

readonly __BX_ORIGINAL_SHOPTS__

################################################################################
# Reset the current shell options to those captured when this file was sourced.
################################################################################
_bx::utils::shell::reset_options() {
  _bx::utils::shell::restore_options "${__BX_ORIGINAL_SHOPTS__}"
}

################################################################################
# Restore given shell options.
#
# Arguments:
#   - The shell options to restore, in the form of commands as given by
#     `_bx::utils::shell::current_options`.
################################################################################
_bx::utils::shell::restore_options() {
  # - Use builtin `set` instead of the `set` that bx overrides (slower)
  # - Temporarily silence stderr in case the options turn on xtrace
  { eval "$1"; } 2>/dev/null
}
