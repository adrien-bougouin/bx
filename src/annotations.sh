#!/usr/bin/env bash
#
# Annotation registration and recipe annotation parsing.

__BX_ANNOTATIONS__=()

__BX_RECIPE_ANNOTATION_START_PATTERN__='\{ *$'

################################################################################
# Register an annotation name.
#
# Globals:
#   __BX_ANNOTATIONS__ - Registered annotation names.
#
# Arguments:
#   annotation - The annotation name to register (e.g. `@help`).
################################################################################
_bx::annotations::register() {
  __BX_ANNOTATIONS__+=("$1")
}

################################################################################
# Check whether a line head is a registered annotation.
#
# Globals:
#   __BX_ANNOTATIONS__ - Registered annotation names.
#
# Arguments:
#   candidate - The line head to check.
#
# Returns:
#   0 (true) if the candidate is a registered annotation, 1 (false) otherwise.
################################################################################
_bx::annotations::include() {
  if ((${#__BX_ANNOTATIONS__[@]} == 0)); then
    return "${__BOOL_FALSE__}"
  fi

  local candidate="$1"

  local annotation
  for annotation in "${__BX_ANNOTATIONS__[@]}"; do
    if [[ ${candidate} == "${annotation}" ]]; then
      return "${__BOOL_TRUE__}"
    fi
  done

  return "${__BOOL_FALSE__}"
}

################################################################################
# Parse and evaluate annotations in a recipe's body. Pushes the recipe onto the
# annotation parsing stack while parsing and pops it afterward. Aborts when an
# annotation appears after executable code.
#
# Globals:
#   __BX_RECIPE_ANNOTATION_START_PATTERN__ - Pattern matching the start of a
#                                            recipe body.
#
# Arguments:
#   recipe - The name of the recipe whose annotations are to be loaded.
#
# Outputs:
#   Writes an error message to stderr and exits when an annotation is misplaced.
################################################################################
_bx::recipe::load_annotations() {
  local recipe

  recipe="$1"

  _bx::annotation_parsing_stack::push "${recipe}"

  local line
  local inside_recipe="${__BOOL_FALSE__}"
  local done_parsing_annotations="${__BOOL_FALSE__}"
  while IFS='' read -r line; do
    if [[ ${inside_recipe} != "${__BOOL_TRUE__}" ]]; then
      if [[ ${line} =~ ${__BX_RECIPE_ANNOTATION_START_PATTERN__} ]]; then
        # Start parsing and validating the recipe from next line.
        inside_recipe="${__BOOL_TRUE__}"
      fi

      continue
    fi

    # Trim spaces.
    line="${line#"${line%%[![:space:]]*}"}"
    # Strip subshell surroundings (e.g. '(  @default;').
    line="${line#\(}"
    line="${line%\)}"
    # Trim spaces again.
    line="${line#"${line%%[![:space:]]*}"}"

    local line_head

    line_head="${line%% *}"
    line_head="${line_head%;}"

    if _bx::annotations::include "${line_head}"; then
      if [[ ${done_parsing_annotations} == "${__BOOL_FALSE__}" ]]; then
        eval "${line}"
      else
        _bx::abort "Invalid Bashfile at recipe \`${recipe}\` - Found annotation '${line_head}' after executable code!"
      fi
    else
      # Once a Bash instruction is found instead of an annotation, no more
      # annotations are allowed.
      done_parsing_annotations="${__BOOL_TRUE__}"
    fi
  done < <(declare -f "${recipe}")

  _bx::annotation_parsing_stack::pop
}

source "${__BX_SRC_PATH__}/annotations/confirm.sh"
source "${__BX_SRC_PATH__}/annotations/default.sh"
source "${__BX_SRC_PATH__}/annotations/help.sh"
