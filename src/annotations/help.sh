#!/usr/bin/env bash

# ( <recipe> <line_count> <line> ... )
__BX_RECIPE_HELPS__=()

_bx::annotations::register "@help"

@help() {
  if (($# > 0)) && ! _bx::annotation_parsing_stack::is_empty; then
    local recipe

    _bx::annotation_parsing_stack::last -o recipe

    __BX_RECIPE_HELPS__+=("${recipe}" "$#" "$@")
  fi
}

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
