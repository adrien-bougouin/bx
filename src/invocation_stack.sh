#!/usr/bin/env bash
#
# Stack of currently invoked recipes.
# The first recipe is a recipe invoked by user. The other recipes are nested
# invocation (recipe at index n+1 was invoked by recipe at index n).

__BX_INVOCATION_STACK__=()

################################################################################
# Get the root invocation, that is, the invocation of the recipe requested by
# the user.
#
# Globals:
#   __BX_INVOCATION_STACK__ - Stack where recipes under invocation are stored.
#
# Arguments:
#   -o invocation_var - (Optional) Name of the variable to receive the root
#                       recipe invocation.
#
# Outputs:
#   The root recipe invocation, or an empty string when no recipe is under
#   invocation, when `-o` is not used.
################################################################################
_bx::invocation_stack::root() {
  local root_invocation=""
  local output_options=()

  if ! _bx::invocation_stack::is_empty; then
    root_invocation="${__BX_INVOCATION_STACK__[0]}"
  fi

  case "${1:-} ${2:-}" in
    '-o '?*) output_options=(-v "$2") ;;
  esac

  # shellcheck disable=SC2059
  printf ${output_options[@]+"${output_options[@]}"} "%s" "${root_invocation}"
}

################################################################################
# Get the number of recipes under invocation.
#
# Globals:
#   __BX_INVOCATION_STACK__ - Stack where recipes under invocation are stored.
#
# Arguments:
#   -o size_var - (Optional) Name of the variable to receive the number of
#                 recipes.
#
# Outputs:
#   The number of recipes under invocation when `-o` is not used.
################################################################################
_bx::invocation_stack::size() {
  local output_options=()

  case "${1:-} ${2:-}" in
    '-o '?*) output_options=(-v "$2") ;;
  esac

  # shellcheck disable=SC2059
  printf ${output_options[@]+"${output_options[@]}"} "%d" "${#__BX_INVOCATION_STACK__[@]}"
}

################################################################################
# Check whether the invocation stack is empty.
#
# Globals:
#   __BX_INVOCATION_STACK__ - Stack where recipes under invocation are stored.
#
# Returns:
#   0 (true) if the stack is empty, 1 (false) otherwise.
################################################################################
_bx::invocation_stack::is_empty() {
  ((${#__BX_INVOCATION_STACK__[@]} == 0)) && return "${__BOOL_TRUE__}"

  return "${__BOOL_FALSE__}"
}

################################################################################
# Check whether a recipe invocation is already on the invocation stack.
#
# Globals:
#   __BX_INVOCATION_STACK__ - Stack where recipes under invocation are stored.
#
# Arguments:
#   candidate_invocation - The recipe invocation string to look for.
#
# Returns:
#   0 (true) if the stack contains the invocation, 1 (false) otherwise.
################################################################################
_bx::invocation_stack::includes() {
  _bx::invocation_stack::is_empty && return "${__BOOL_FALSE__}"

  local candidate_invocation="$1"

  local invoked_recipe
  for invoked_recipe in "${__BX_INVOCATION_STACK__[@]}"; do
    [[ ${candidate_invocation} == "${invoked_recipe}" ]] && return "${__BOOL_TRUE__}"
  done

  return "${__BOOL_FALSE__}"
}

################################################################################
# Add a recipe to the stack of recipes under invocation.
#
# Globals:
#   __BX_INVOCATION_STACK__ - Stack where the recipe invocation is stored.
#
# Arguments:
#   invocation - The recipe invocation string, including arguments to add.
################################################################################
_bx::invocation_stack::push() {
  __BX_INVOCATION_STACK__+=("$1")
}

################################################################################
# Remove the last recipe from the stack of recipes under invocation.
#
# Globals:
#   __BX_INVOCATION_STACK__ - Stack where the last invoked recipe will be
#                             removed.
################################################################################
_bx::invocation_stack::pop() {
  unset '__BX_INVOCATION_STACK__[${#__BX_INVOCATION_STACK__[@]}-1]'
}
