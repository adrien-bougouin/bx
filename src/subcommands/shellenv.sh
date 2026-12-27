#!/usr/bin/env bash
#
# Shell configuration emitted by the bx-shellenv command.

################################################################################
# Print shell commands that add bx's bin directory to PATH and set up shell
# completion when supported. Does nothing when the bin directory is already on
# PATH or the shell is unsupported.
#
# Globals:
#   __BX_CONSTANT_COMMAND_NAME__ - Command name used for completion files.
#
# Arguments:
#   shell - (Optional) Shell name; defaults to the basename of `SHELL`.
#
# Outputs:
#   Writes shell configuration commands to stdout.
################################################################################
_bx::shellenv::main() {
  set -euo pipefail

  local __BX_PATH__
  local __BX_BIN_PATH__
  local __BX_SRC_PATH__
  local __BX_COMPLETIONS_PATH__

  __BX_PATH__="$(dirname "$(dirname "$(dirname "${BASH_SOURCE[0]}")")")"
  __BX_BIN_PATH__="${__BX_PATH__}/bin"
  __BX_SRC_PATH__="${__BX_PATH__}/src"
  __BX_COMPLETIONS_PATH__="${__BX_PATH__}/completions"

  readonly __BX_PATH__
  readonly __BX_BIN_PATH__
  readonly __BX_SRC_PATH__
  readonly __BX_COMPLETIONS_PATH__

  source "${__BX_SRC_PATH__}/constants.sh"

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

  printf "%s\n" "export PATH=\"${__BX_BIN_PATH__}:\$PATH\""

  local completion_filename
  case "${shell}" in
    bash) completion_filename="${__BX_CONSTANT_COMMAND_NAME__}" ;;
    zsh) completion_filename="_${__BX_CONSTANT_COMMAND_NAME__}" ;;
    fish) completion_filename="${__BX_CONSTANT_COMMAND_NAME__}.${shell}" ;;
    *) return 0 ;;
  esac

  case "${shell}" in
    zsh)
      local zsh_completions_dir="${__BX_COMPLETIONS_PATH__}/${shell}"

      if [[ -f "${zsh_completions_dir}/${completion_filename}" ]]; then
        printf "%s\n" "fpath=(\"${zsh_completions_dir}\" \$fpath)"
        printf \
          "%s\n" \
          "(( \${+_comps} )) && autoload -Uz ${completion_filename} && compdef ${completion_filename} ${__BX_CONSTANT_COMMAND_NAME__} || true"
      fi
      ;;
    *)
      local completion_path="${__BX_COMPLETIONS_PATH__}/${shell}/${completion_filename}"

      if [[ -f ${completion_path} ]]; then
        printf "%s\n" "source \"${completion_path}\""
      fi
      ;;
  esac
}

_bx::shellenv::main "$@"
