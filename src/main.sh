#!/usr/bin/env bash
#
# Main entry point for the bx runtime.

################################################################################
# Run bx: source its runtime modules, parse CLI options, load the Bashfile and
# recipe registry, then dispatch version, help, completion, listing, the
# requested recipe invocations, or the default recipe.
#
# Globals:
#   __BX_CONSTANT_COMMAND_NAME__ - Command name displayed in messages.
#   __BX_CONSTANT_VERSION__      - Version displayed for `--version`.
#
# Arguments:
#   ... - The CLI arguments to parse.
#
# Outputs:
#   Writes CLI responses, recipe output, and diagnostics as applicable.
################################################################################
_bx::main() {
  builtin set -euo pipefail

  local __BX_WORKING_DIRECTORY__
  local __BX_SRC_PATH__

  __BX_WORKING_DIRECTORY__="$(pwd)"
  __BX_SRC_PATH__="$(dirname "${BASH_SOURCE[0]}")"

  readonly __BX_WORKING_DIRECTORY__
  readonly __BX_SRC_PATH__

  source "${__BX_SRC_PATH__}/utils.sh"
  source "${__BX_SRC_PATH__}/constants.sh"
  source "${__BX_SRC_PATH__}/display.sh"
  source "${__BX_SRC_PATH__}/ui.sh"

  source "${__BX_SRC_PATH__}/options.sh"
  source "${__BX_SRC_PATH__}/bashfile.sh"
  source "${__BX_SRC_PATH__}/annotation_parsing_stack.sh"
  source "${__BX_SRC_PATH__}/invocation_stack.sh"
  source "${__BX_SRC_PATH__}/annotations.sh"
  source "${__BX_SRC_PATH__}/recipe_registry.sh"
  source "${__BX_SRC_PATH__}/recipe.sh"

  source "${__BX_SRC_PATH__}/exit_trap.sh"

  source "${__BX_SRC_PATH__}/overrides.sh"
  source "${__BX_SRC_PATH__}/dsl.sh"
  source "${__BX_SRC_PATH__}/cli.sh"

  _bx::exit_trap::install

  ##############################################################################
  # Print an error message prefixed with the command name and exit with status
  # 1.
  #
  # Globals:
  #   __BX_CONSTANT_COMMAND_NAME__ - Command name displayed in the error.
  #
  # Arguments:
  #   message - The error message text.
  #
  # Outputs:
  #   Writes the formatted error message to stderr.
  ##############################################################################
  _bx::abort() {
    _bx::display::error "{{bold}}${__BX_CONSTANT_COMMAND_NAME__}:{{normal}} $1"

    exit 1
  }

  ##############################################################################

  local positional_arguments

  _bx::cli::parse_options -o positional_arguments -- "$@"

  if _bx::cli::version_requested; then
    _bx::display::info \
      "{{bold}}${__BX_CONSTANT_COMMAND_NAME__}:{{normal}} ${__BX_CONSTANT_VERSION__}"

    exit 0
  fi

  if _bx::cli::help_requested; then
    _bx::cli::print_help

    exit 0
  fi

  _bx::bashfile::load
  _bx::recipe_registry::load

  if _bx::cli::completion_requested; then
    # For shell completion, request candidate recipes for last positional
    # argument.
    _bx::recipe_registry::print_completion_list \
      "${positional_arguments[@]+"${positional_arguments[@]: -1}"}"

    exit 0
  elif _bx::recipe_registry::is_empty; then
    _bx::abort "No recipes!"
  elif _bx::cli::list_requested; then
    _bx::recipe_registry::print_list

    exit 0
  fi

  if [[ -n ${BASH_XTRACEFD-} && ${BASH_XTRACEFD} != "2" ]] && _bx::options::xtrace_enabled; then
    _bx::display::warning "{{bold}}${__BX_CONSTANT_COMMAND_NAME__}:{{normal}} BASH_XTRACEFD is not supported, resetting it to stderr."

    BASH_XTRACEFD=2
  fi

  if ((${#positional_arguments[@]} == 0)); then
    local default_recipe

    _bx::recipe_registry::default -o default_recipe

    if [[ -n ${default_recipe} ]]; then
      bx::invoke "${default_recipe}"

      exit 0
    else
      _bx::abort "Nothing to do!"
    fi
  fi

  bx::invoke ${positional_arguments+"${positional_arguments[@]}"}
}

_bx::main "$@"
