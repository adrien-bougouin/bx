#!/usr/bin/env bash

_bx::shellenv::main() {
  set -euo pipefail

  local __BX_PATH__
  local __BX_BIN_PATH__
  local __BX_COMPLETIONS_PATH__

  __BX_PATH__="$(dirname "$(dirname "$(dirname "${BASH_SOURCE[0]}")")")"
  __BX_BIN_PATH__="${__BX_PATH__}/bin"
  __BX_COMPLETIONS_PATH__="${__BX_PATH__}/completions"

  readonly __BX_PATH__
  readonly __BX_BIN_PATH__
  readonly __BX_COMPLETIONS_PATH__

  ##############################################################################

  case ":${PATH}:" in
    *":${__BX_BIN_PATH__}:"*) return 0 ;;
  esac

  local shell

  shell="${1:-$(basename "${SHELL:-}")}"

  case "${shell}" in
    sh | dash | bash | zsh | fish) ;;
    *) return 0 ;;
  esac

  local completion_path="${__BX_COMPLETIONS_PATH__}/bx.${shell}"

  # $PATH (not ${PATH}) keeps this line valid in fish.
  printf "%s\n" "export PATH=\"${__BX_BIN_PATH__}:\$PATH\""

  if [[ -f ${completion_path} ]]; then
    printf "%s\n" "source \"${completion_path}\""
  fi
}

_bx::shellenv::main "$@"
