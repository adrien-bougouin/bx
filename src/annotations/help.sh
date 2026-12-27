#!/usr/bin/env bash
#
# Annotation for attaching help descriptions to recipes.

# Stored as ( <recipe> <line_count> <line> ... ).
__BX_RECIPE_HELPS__=()

_bx::annotations::register "@help"

################################################################################
# Record help lines for the recipe currently being parsed. Does nothing when no
# lines are given or when called outside of annotation parsing.
#
# Globals:
#   __BX_RECIPE_HELPS__ - Help lines keyed by recipe name.
#
# Arguments:
#   ... - The help lines to record.
################################################################################
@help() {
  if (($# > 0)) && ! _bx::annotation_parsing_stack::is_empty; then
    local recipe

    _bx::annotation_parsing_stack::last -o recipe

    __BX_RECIPE_HELPS__+=("${recipe}" "$#" "$@")
  fi
}

################################################################################
# Print the help description recorded for a recipe.
#
# Globals:
#   __BX_RECIPE_HELPS__ - Help lines keyed by recipe name.
#
# Arguments:
#   recipe - The recipe name to look up.
#
# Outputs:
#   The recipe's help lines to stdout, one per line, or nothing when no help
#   was recorded.
################################################################################
_bx::recipe::help() {
  local recipe="$1"

  local i
  for ((i = 0; i < ${#__BX_RECIPE_HELPS__[@]}; i++)); do
    local candidate_recipe="${__BX_RECIPE_HELPS__[i++]}"
    local line_count="${__BX_RECIPE_HELPS__[i++]}"

    if [[ ${candidate_recipe} == "${recipe}" ]]; then
      printf "%s" "${__BX_RECIPE_HELPS__[i++]}"

      local j
      for ((j = i; j < i + line_count - 1; j++)); do
        printf "\n%s" "${__BX_RECIPE_HELPS__[j]}"

      done

      break
    fi

    i=$((i + line_count - 1))
  done
}
