#!/usr/bin/env bash
#
# Stack of recipes where annotations are currently being parsed.

__BX_ANNOTATION_PARSING_STACK__=()

################################################################################
# Check whether the annotation parsing stack is empty.
#
# Globals:
#   __BX_ANNOTATION_PARSING_STACK__ - Stack where recipes under annotation
#                                     parsing are stored.
#
# Returns:
#   0 (true) if the stack is empty, 1 (false) otherwise.
################################################################################
_bx::annotation_parsing_stack::is_empty() {
  ((${#__BX_ANNOTATION_PARSING_STACK__[@]} == 0)) && return "${__BOOL_TRUE__}"

  return "${__BOOL_FALSE__}"
}

################################################################################
# Get the last recipe under annotation parsing.
#
# Globals:
#   __BX_ANNOTATION_PARSING_STACK__ - Stack where recipes under annotation
#                                     parsing are stored.
#
# Outputs:
#   The last recipe under annotation parsing.
################################################################################
_bx::annotation_parsing_stack::last() {
  printf "%s" "${__BX_ANNOTATION_PARSING_STACK__[${#__BX_ANNOTATION_PARSING_STACK__[@]} - 1]}"
}

################################################################################
# Add a recipe to the stack of recipes under annotation parsing.
#
# Globals:
#   __BX_ANNOTATION_PARSING_STACK__ - Stack where the recipe is stored.
#
# Arguments:
#   recipe - The recipe to add.
################################################################################
_bx::annotation_parsing_stack::push() {
  __BX_ANNOTATION_PARSING_STACK__+=("$1")
}

################################################################################
# Remove the last recipe from the stack of recipes under annotation parsing.
#
# Globals:
#   __BX_ANNOTATION_PARSING_STACK__ - Stack where the last recipe under
#                                     annotation parsing will be removed.
################################################################################
_bx::annotation_parsing_stack::pop() {
  unset '__BX_ANNOTATION_PARSING_STACK__[${#__BX_ANNOTATION_PARSING_STACK__[@]}-1]'
}
