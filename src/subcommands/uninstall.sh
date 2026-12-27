#!/usr/bin/env bash
#
# Uninstallation logic for the bx-uninstall command.

################################################################################
# Uninstall bx from its installation path via the local Bashfile's `uninstall`
# recipe, then remove the installation directory unless it is a Git checkout.
# Aborts when the installation cannot be confirmed.
#
# Globals:
#   __BX_CONSTANT_COMMAND_NAME__ - Command name used in the prefix.
#
# Outputs:
#   Writes status and error messages to stdout/stderr.
################################################################################
_bx::uninstall::main() {
  set -euo pipefail

  local __BX_PATH__
  local __BX_SRC_PATH__

  __BX_SRC_PATH__="$(dirname "$(dirname "${BASH_SOURCE[0]}")")"
  __BX_PATH__="$(dirname "${__BX_SRC_PATH__}")"

  readonly __BX_PATH__
  readonly __BX_SRC_PATH__

  source "${__BX_SRC_PATH__}/constants.sh"
  source "${__BX_SRC_PATH__}/display.sh"

  ##############################################################################

  local __BX_DISPLAY_PREFIX__="{{bold}}${__BX_CONSTANT_COMMAND_NAME__}-uninstall:{{normal}}"

  readonly __BX_DISPLAY_PREFIX__

  if [[ ! -f "${__BX_PATH__}/Bashfile" ]]; then
    _bx::display::error \
      "${__BX_DISPLAY_PREFIX__} Cannot confirm the installation of bx at '${__BX_PATH__}'!"

    return 1
  fi

  _bx::display::info \
    "${__BX_DISPLAY_PREFIX__} Uninstalling bx from '${__BX_PATH__}'..."

  (cd "${__BX_PATH__}" && ./bin/bx -q -y uninstall)

  # Do not delete Git checkouts: `-e` matches `.git` whether it is a file or
  # a directory (worktrees and `--separate-git-dir` clones).
  if [[ -e "${__BX_PATH__}/.git" ]]; then
    _bx::display::info \
      "${__BX_DISPLAY_PREFIX__} Git checkout left in place at '${__BX_PATH__}'."
  else
    rm -rf "${__BX_PATH__}"
  fi

  _bx::display::info "${__BX_DISPLAY_PREFIX__} Done!"
}

_bx::uninstall::main "$@"
