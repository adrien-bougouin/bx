#!/usr/bin/env bash
#
# Bashfile path resolution and loading.

__BX_BASHFILE_LOADED__="${__BOOL_FALSE__}"

__BX_BASHFILE_PATH__=

################################################################################
# Get the loaded Bashfile path.
#
# Globals:
#   __BX_BASHFILE_LOADED__ - Whether a Bashfile was loaded.
#   __BX_BASHFILE_PATH__   - Loaded Bashfile path.
#
# Arguments:
#   -o path_var - (Optional) Name of the variable to receive the path.
#
# Outputs:
#   The loaded Bashfile path, or an empty string when no Bashfile was loaded,
#   when `-o` is not used.
################################################################################
_bx::bashfile::loaded_path() {
  local loaded_bashfile_path=""
  local output_options=()

  if [[ ${__BX_BASHFILE_LOADED__} != "${__BOOL_FALSE__}" ]]; then
    loaded_bashfile_path="${__BX_BASHFILE_PATH__}"
  fi

  case "${1:-} ${2:-}" in
    '-o '?*) output_options=(-v "$2") ;;
  esac

  # shellcheck disable=SC2059
  printf ${output_options[@]+"${output_options[@]}"} "%s" "${loaded_bashfile_path}"
}

################################################################################
# Set the path to the Bashfile, resolving it to an absolute path when possible.
# Aborts when a Bashfile path has already been set.
#
# Globals:
#   __BX_BASHFILE_PATH__ - Path to the Bashfile.
#
# Arguments:
#   input_bashfile - Path to the Bashfile to use.
################################################################################
_bx::bashfile::set_path() {
  if [[ -n ${__BX_BASHFILE_PATH__} ]]; then
    _bx::abort "Too many Bashfiles!"
  fi

  local input_bashfile="$1"

  local bashfile_directory
  if bashfile_directory="$(CDPATH="" cd "$(dirname "${input_bashfile}")" 2>/dev/null && pwd)"; then
    __BX_BASHFILE_PATH__="${bashfile_directory}/$(basename "${input_bashfile}")"
  else
    __BX_BASHFILE_PATH__="${input_bashfile}"
  fi
}

################################################################################
# Locate and source the Bashfile. When no path was set explicitly, search upward
# from the working directory for a `Bashfile`. Aborts when an explicit path does
# not exist or no Bashfile is found.
#
# Globals:
#   __BX_WORKING_DIRECTORY__ - Directory where bx was invoked.
#   __BX_BASHFILE_PATH__     - Path to the Bashfile, set and made readonly.
#   __BX_BASHFILE_LOADED__   - Whether the Bashfile was loaded, made readonly.
################################################################################
_bx::bashfile::load() {
  if [[ -z ${__BX_BASHFILE_PATH__} ]]; then
    local lookup_path="${__BX_WORKING_DIRECTORY__}"

    while [[ ${lookup_path} != "/" && -z ${__BX_BASHFILE_PATH__} ]]; do
      local bashfile_candidate="${lookup_path}/Bashfile"

      if [[ -f ${bashfile_candidate} ]]; then
        _bx::bashfile::set_path "${bashfile_candidate}"
      fi

      lookup_path="$(dirname "${lookup_path}")"
    done
  elif [[ ! -f ${__BX_BASHFILE_PATH__} ]]; then
    _bx::abort "Bashfile not found: \`${__BX_BASHFILE_PATH__}\`!"
  fi

  readonly __BX_BASHFILE_PATH__

  if [[ -f ${__BX_BASHFILE_PATH__} ]]; then
    source "${__BX_BASHFILE_PATH__}"
  else
    _bx::abort "No Bashfile!"
  fi

  __BX_BASHFILE_LOADED__="${__BOOL_TRUE__}"

  readonly __BX_BASHFILE_LOADED__
}
