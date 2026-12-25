#!/usr/bin/env bash

__BX_RECIPES_TO_CONFIRM__=()

_bx::annotations::register "@confirm"

@confirm() {
  if ! _bx::annotation_parsing_stack::is_empty; then
    local recipe

    _bx::annotation_parsing_stack::last -o recipe

    __BX_RECIPES_TO_CONFIRM__+=("${recipe}")
  fi
}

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
