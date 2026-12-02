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

  local shell

  shell="${1:-$(basename "${SHELL:-}")}"

  case "${shell}" in
    sh | dash | bash | zsh)
      if [[ ! :"${PATH}": =~ :"${__BX_BIN_PATH__}": ]]; then
        printf "%s\n" "export PATH=\"${__BX_BIN_PATH__}:\${PATH}\""

        case "${shell}" in
          bash | zsh)
            printf "%s\n" "source \"${__BX_COMPLETIONS_PATH__}/bx.${shell}\""
            ;;
        esac
      fi
      ;;

    fish)
      if [[ ! :"${PATH}": =~ :"${__BX_BIN_PATH__}": ]]; then
        printf "%s\n" "export PATH=\"${__BX_BIN_PATH__}:\$PATH\""
        printf "%s\n" "source \"${__BX_COMPLETIONS_PATH__}/bx.fish\""
      fi
      ;;
    *)
      return 1
      ;;
  esac
}

_bx::shellenv::main "$@"
