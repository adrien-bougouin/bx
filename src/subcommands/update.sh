#!/usr/bin/env bash
#
# Update logic for the bx-update command.

################################################################################
# Update bx to the latest released version. Verifies that the installation is
# not a Git checkout, downloads the release archive and SHA256SUMS, verifies
# the archive checksum, swaps it into place, and displays new changelog entries.
#
# Globals:
#   __BX_CONSTANT_AUTHOR__       - Author used to build the repository name.
#   __BX_CONSTANT_COMMAND_NAME__ - Command name used in the prefix.
#   __BX_CONSTANT_VERSION__      - Currently installed version.
#
# Outputs:
#   Writes status, changelog, and error messages to stdout/stderr.
################################################################################
_bx::update::main() {
  set -euo pipefail

  local __BX_PATH__
  local __BX_SRC_PATH__

  __BX_SRC_PATH__="$(dirname "$(dirname "${BASH_SOURCE[0]}")")"
  __BX_PATH__="$(dirname "${__BX_SRC_PATH__}")"

  readonly __BX_PATH__
  readonly __BX_SRC_PATH__

  source "${__BX_SRC_PATH__}/utils.sh"
  source "${__BX_SRC_PATH__}/constants.sh"
  source "${__BX_SRC_PATH__}/display.sh"

  ##############################################################################

  local __BX_DISPLAY_PREFIX__="{{bold}}${__BX_CONSTANT_COMMAND_NAME__}-update:{{normal}}"
  local __BX_REPOSITORY__="${__BX_CONSTANT_AUTHOR__}/${__BX_CONSTANT_COMMAND_NAME__}"

  readonly __BX_DISPLAY_PREFIX__
  readonly __BX_REPOSITORY__

  ##############################################################################
  # Print an error message prefixed with the updater name and exit with status
  # 1.
  #
  # Globals:
  #   __BX_DISPLAY_PREFIX__ - Prefix for error messages.
  #
  # Arguments:
  #   message - The error message text.
  #
  # Outputs:
  #   Writes the formatted error message to stderr.
  ##############################################################################
  _bx::update::abort() {
    _bx::display::error "${__BX_DISPLAY_PREFIX__} $1"

    exit 1
  }

  ##############################################################################
  # Query GitHub's latest release API for the newest bx version. Aborts when the
  # version cannot be determined.
  #
  # Globals:
  #   __BX_REPOSITORY__ - GitHub `owner/repo` of bx releases.
  #
  # Outputs:
  #   The latest version number to stdout.
  ##############################################################################
  _bx::update::latest_version() {
    local api_info

    api_info="$(
      curl \
        -fsSL \
        --proto '=https' \
        "https://api.github.com/repos/${__BX_REPOSITORY__}/releases/latest" \
        | grep -m 1 '"tag_name"' 2>/dev/null \
        || true
    )"

    if [[ ${api_info} =~ \"v([0-9]+\.[0-9]+\.[0-9]+)\" ]]; then
      printf "%s" "${BASH_REMATCH[1]}"

      return 0
    fi

    _bx::update::abort "Cannot confirm the latest release version of bx!"
  }

  ##############################################################################
  # Verify a downloaded archive against an expected SHA256 checksum.
  #
  # Arguments:
  #   filepath - Path to the archive to verify.
  #   file_sha - Expected SHA256 checksum.
  #
  # Returns:
  #   0 (true) if the checksum matches, 1 (false) otherwise.
  ##############################################################################
  _bx::update::check_checksum() {
    local filepath="$1"
    local file_sha="$2"

    local shasum_cmd=()

    if command -v sha256sum &>/dev/null; then
      shasum_cmd=(sha256sum)
    else
      shasum_cmd=(shasum -a 256)
    fi

    printf "%s  %s" "${file_sha}" "${filepath}" | "${shasum_cmd[@]}" -c - >/dev/null
  }

  ##############################################################################
  # Print changelog entries added after a given version. Does nothing when the
  # changelog file is missing.
  #
  # Arguments:
  #   changelog_path   - Path to the changelog file.
  #   previous_version - Version whose section marks the end of the new entries.
  #
  # Outputs:
  #   Writes the new changelog entries to stdout.
  ##############################################################################
  _bx::update::display_changelog() {
    local changelog_path="$1"
    local previous_version="$2"

    if [[ ! -f ${changelog_path} ]]; then
      return 0
    fi

    _bx::display::info ""
    _bx::display::info "# Changelog\n"

    local passed_changelog_header="${__BOOL_FALSE__}"

    local changelog_line
    while IFS= read -r changelog_line; do
      case ${changelog_line} in
        "## [${previous_version}]"*) break ;;
        "## ["*) passed_changelog_header="${__BOOL_TRUE__}" ;;
      esac

      if [[ ${passed_changelog_header} == "${__BOOL_TRUE__}" ]]; then
        printf "%s\n" "${changelog_line}"
      fi
    done <"${changelog_path}"
  }

  ##############################################################################

  # Do not update Git checkouts: `-e` matches `.git` whether it is a file or
  # a directory (worktrees and `--separate-git-dir` clones).
  if [[ -e "${__BX_PATH__}/.git" ]]; then
    _bx::update::abort \
      "Cannot update the Git checkout at '${__BX_PATH__}'! Use \`git pull\` instead!"
  fi

  if [[ ! -f "${__BX_PATH__}/Bashfile" ]]; then
    _bx::update::abort "Cannot confirm the installation of bx at '${__BX_PATH__}'!"
  fi

  local local_version
  local latest_version

  local_version="${__BX_CONSTANT_VERSION__}"
  latest_version="$(_bx::update::latest_version)"

  if [[ ${local_version} == "${latest_version}" ]]; then
    _bx::display::info "${__BX_DISPLAY_PREFIX__} bx is already up to date!"

    return 0
  fi

  local download_host="https://github.com/${__BX_REPOSITORY__}/releases/download/v${latest_version}"
  local tarball_name="${__BX_CONSTANT_COMMAND_NAME__}_${latest_version}.tar.gz"
  local tarball_url="${download_host}/${tarball_name}"
  local sha256sums_url="${download_host}/SHA256SUMS"

  local local_backup_path="${__BX_PATH__}.bkp"
  local swap_path="${__BX_PATH__}.new"

  local tmp_path
  local tarball_path
  local tarball_sha256sum

  tmp_path="$(mktemp -d)"
  tarball_path="${tmp_path}/${tarball_name}"

  # shellcheck disable=SC2064
  trap "
    if [[ ! -d '${__BX_PATH__}' && -d '${local_backup_path}' ]]; then
      mv '${local_backup_path}' '${__BX_PATH__}'
    fi

    rm -rf '${swap_path}'
    rm -rf '${local_backup_path}'
    rm -rf '${tmp_path}'
  " EXIT

  _bx::display::info "${__BX_DISPLAY_PREFIX__} Downloading bx ${latest_version}..."
  if ! curl -fL --proto '=https' --progress-bar "${tarball_url}" -o "${tarball_path}"; then
    _bx::update::abort "Could not download bx ${latest_version}, try again!"
  fi

  if ! tarball_sha256sum="$(
    curl -fsSL --proto '=https' "${sha256sums_url}" | grep -F "  ./${tarball_name}"
  )"; then
    _bx::update::abort "Could not verify the update, try again!"
  fi

  if ! _bx::update::check_checksum "${tarball_path}" "${tarball_sha256sum%%  ./*}"; then
    _bx::update::abort "Download corrupted (checksum mismatch), try again!"
  fi

  _bx::display::info "${__BX_DISPLAY_PREFIX__} Updating to bx ${latest_version} in '${__BX_PATH__}'..."

  rm -rf "${swap_path}"
  mkdir -p "${swap_path}"
  tar -xzf "${tarball_path}" -C "${swap_path}" --strip-components 1

  rm -rf "${local_backup_path}"
  mv "${__BX_PATH__}" "${local_backup_path}"
  mv "${swap_path}" "${__BX_PATH__}"

  _bx::update::display_changelog \
    "${__BX_PATH__}/CHANGELOG.md" \
    "${local_version}" \
    || true

  _bx::display::info "${__BX_DISPLAY_PREFIX__} Done!"
}

_bx::update::main "$@"
