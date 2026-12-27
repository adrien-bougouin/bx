#!/usr/bin/env bash
#
# Annotation for marking recipes that require confirmation.

__BX_RECIPES_TO_CONFIRM__=()

_bx::annotations::register "@confirm"

################################################################################
# Register the recipe currently being parsed as requiring confirmation. Does
# nothing when called outside of annotation parsing.
#
# Globals:
#   __BX_RECIPES_TO_CONFIRM__ - Names of recipes requiring confirmation.
################################################################################
@confirm() {
  if ! _bx::annotation_parsing_stack::is_empty; then
    local recipe

    _bx::annotation_parsing_stack::last -o recipe

    __BX_RECIPES_TO_CONFIRM__+=("${recipe}")
  fi
}

################################################################################
# Check whether a recipe requires interactive confirmation. Always false when
# automatic confirmation is enabled.
#
# Globals:
#   __BX_RECIPES_TO_CONFIRM__ - Names of recipes requiring confirmation.
#
# Arguments:
#   recipe - The recipe name to check.
#
# Returns:
#   0 (true) if the recipe requires confirmation, 1 (false) otherwise.
################################################################################
_bx::recipe::must_confirm() {
  _bx::options::auto_confirm_enabled && return "${__BOOL_FALSE__}" || true

  local recipe="$1"

  ((${#__BX_RECIPES_TO_CONFIRM__[@]} == 0)) && return "${__BOOL_FALSE__}"

  local recipe_to_confirm
  for recipe_to_confirm in "${__BX_RECIPES_TO_CONFIRM__[@]}"; do
    [[ ${recipe} == "${recipe_to_confirm}" ]] && return "${__BOOL_TRUE__}"
  done

  return "${__BOOL_FALSE__}"
}
