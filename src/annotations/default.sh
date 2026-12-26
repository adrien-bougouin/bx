#!/usr/bin/env bash
#
# Annotation for designating the default recipe.

__BX_RECIPE_DEFAULT__=""

_bx::annotations::register "@default"

################################################################################
# Register the recipe currently being parsed as the default recipe. Aborts when
# a default recipe has already been registered. Does nothing when called outside
# of annotation parsing.
#
# Globals:
#   __BX_ANNOTATION_PARSING_STACK__ - Stack where recipes under annotation
#                                     parsing are stored.
#   __BX_RECIPE_DEFAULT__           - Name of the default recipe.
################################################################################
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
################################################################################
_bx::recipe_registry::default() {
  local output_options=()

  case "${1:-} ${2:-}" in
    '-o '?*) output_options=(-v "$2") ;;
  esac

  # shellcheck disable=SC2059
  printf ${output_options[@]+"${output_options[@]}"} "%s" "${__BX_RECIPE_DEFAULT__}"
}
