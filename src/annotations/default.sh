#!/usr/bin/env bash

__BX_RECIPE_DEFAULT__=""

_bx::annotations::register "@default"

@default() {
  if ! _bx::annotation_parsing_stack::is_empty; then
    local current_recipe
    local existing_default

    _bx::annotation_parsing_stack::last -o current_recipe
    _bx::recipe_registry::default -o existing_default

    if [[ -n ${existing_default} ]]; then
      _bx::abort \
        "Too many default recipes: \`${existing_default}\` and \`${current_recipe}\`!"
    fi

    __BX_RECIPE_DEFAULT__="${current_recipe}"
  fi
}

################################################################################
# Get the default recipe name.
#
# Globals:
#   __BX_RECIPE_DEFAULT__ - Default recipe name.
#
# Arguments:
#   -o default_recipe_var - (Optional) Name of the variable to receive the
#                           default recipe name.
#
# Outputs:
#   The default recipe name when `-o` is not used.
#
# Side effects:
#   Assigns the default recipe name to the variable named by
#   `default_recipe_var` when `-o` is used.
################################################################################
_bx::recipe_registry::default() {
  local output_options=()

  case "${1:-} ${2:-}" in
    '-o '?*) output_options=(-v "$2") ;;
  esac

  # shellcheck disable=SC2059
  printf ${output_options[@]+"${output_options[@]}"} "%s" "${__BX_RECIPE_DEFAULT__}"
}
