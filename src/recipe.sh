#!/usr/bin/env bash
#
# Recipe invocation and canonicalization.

__BX_RECIPE_CANONICAL_QUOTE_ESCAPE__="'\\''"

readonly __BX_RECIPE_CANONICAL_QUOTE_ESCAPE__

################################################################################
# Validate and invoke a recipe, tracing its entry and exit and resetting shell
# options afterward. Skips re-invocation of an invocation already on the stack
# to prevent circular calls. Aborts on invalid, unknown, or private recipes, or
# when confirmation is declined.
#
# Globals:
#   __BX_CONSTANT_COMMAND_NAME__ - Command name displayed in the warning.
#
# Arguments:
#   invocation - The recipe invocation string, including arguments.
#
# Outputs:
#   Writes recipe-level traces to stderr when recipe tracing is enabled, a
#   warning when a re-invocation is skipped, and a confirmation prompt when
#   required.
#
# Returns:
#   0 on success (or when a re-invocation is skipped), or the exit status
#   of the invoked recipe.
################################################################################
_bx::recipe::invoke() {
  local raw_invocation="$1"
  local resolved_invocation=()

  local recipe
  local raw_invocation_tokens
  local canonical_invocation
  local invocation_level
  local invocation_status

  read -r -a raw_invocation_tokens <<<"${raw_invocation}"

  if ((${#raw_invocation_tokens[@]} == 0)); then
    _bx::abort "Invalid recipe invocation \`${raw_invocation}\`!"
  fi

  recipe="${raw_invocation_tokens[0]}"

  if ! _bx::recipe_registry::include "${recipe}"; then
    if [[ ${recipe} == _* ]] && declare -F "${recipe}" &>/dev/null; then
      _bx::abort "\`${recipe}\` is a private function, not a recipe!"
    else
      _bx::abort "No recipe \`${recipe}\`!"
    fi
  fi

  if ! {
    _bx::recipe::resolve_invocation \
      --resolved-invocation-output resolved_invocation \
      --canonicalized-invocation-output canonical_invocation \
      "${raw_invocation}"
  }; then
    _bx::abort "Invalid recipe invocation \`${raw_invocation}\`!"
  fi

  if _bx::invocation_stack::includes "${canonical_invocation}"; then
    _bx::display::warning "{{bold}}${__BX_CONSTANT_COMMAND_NAME__}:{{normal}} Skipping re-invocation of \`${canonical_invocation}\`..."

    return
  fi

  if _bx::recipe::must_confirm "${recipe}"; then
    if ! _bx::ui::confirm "Invoke recipe \`${canonical_invocation}\`?"; then
      _bx::abort "Aborted!"
    fi
  fi

  _bx::invocation_stack::push "${canonical_invocation}"
  _bx::invocation_stack::size -o invocation_level

  if _bx::options::recipe_trace_enabled; then
    _bx::display::trace "${invocation_level}" "{{bold}}${canonical_invocation}{{normal}} {"
  fi

  ##############################################################################
  "${resolved_invocation[@]}"
  ##############################################################################

  # Don't let shell options changed by the last invoked recipe bleed out.
  # Use `{ ... } 2>/dev/null` in case the invoking recipe did `set -x`.
  {
    invocation_status="$?"

    _bx::utils::shell::reset_options
  } 2>/dev/null

  if _bx::options::recipe_trace_enabled; then
    _bx::display::trace \
      "${invocation_level}" \
      "} {{dim}}{{bold}}# ${canonical_invocation}{{normal}}"
  fi

  _bx::invocation_stack::pop

  return "${invocation_status}"
}

################################################################################
# Resolve a recipe invocation string into an argument array and its canonical
# string representation.
#
# Arguments:
#   --resolved-invocation-output var      - Name of the array variable to
#                                           receive the resolved invocation.
#   --canonicalized-invocation-output var - Name of the variable to receive
#                                           the canonical invocation.
#   invocation                            - The invocation string to resolve.
#
# Returns:
#   0 on success, 1 when the invocation is invalid.
################################################################################
_bx::recipe::resolve_invocation() {
  local resolved_invocation_var=""
  local canonicalized_invocation_var=""

  local invocation=()
  local canonical_parts=()

  while (($# > 1)); do
    case "$1" in
      --resolved-invocation-output) resolved_invocation_var="$2" ;;
      --canonicalized-invocation-output) canonicalized_invocation_var="$2" ;;
      *) break ;;
    esac

    shift 2
  done

  if [[ -z ${resolved_invocation_var} ]]; then
    _bx::abort "internal error: ${FUNCNAME[0]}: expected --resolved-invocation-output <var>!"
  fi

  if [[ -z ${canonicalized_invocation_var} ]]; then
    _bx::abort "internal error: ${FUNCNAME[0]}: expected --canonicalized-invocation-output <var>!"
  fi

  # Safely inject invocation component into array, preserving quote boundaries.
  # For instance, with invocation `recipe "arg 1" "arg 2"`
  # - invocation=("$1")       #=> ('recipe' '"arg' '1"' '"arg' '2')
  # - eval "invocation+=($1)" #=> ('recipe' 'arg 1' 'arg 2')
  eval "invocation+=($1)" 2>/dev/null

  ((${#invocation[@]} > 0)) || return 1

  canonical_parts+=("${invocation[0]}")

  local i
  for ((i = 1; i < ${#invocation[@]}; i++)); do
    local arg

    printf -v arg "'%q' " "${invocation[i]}"
    arg="${arg% }"

    # Single quotes can't be escaped inside single quote string. Instead, close
    # the string before the single quote, then concatenate the single quote, and
    # finally concatenat the reminder of the string by reopening with single
    # quote.
    arg="${arg//\\\'/${__BX_RECIPE_CANONICAL_QUOTE_ESCAPE__}}"
    arg="${arg//\\ / }"

    canonical_parts+=("${arg}")
  done

  eval "${resolved_invocation_var}=(\"\${invocation[@]}\")"
  printf -v "${canonicalized_invocation_var}" "%s" "${canonical_parts[*]}"
}
