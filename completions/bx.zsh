#!/usr/bin/env zsh
#
# Zsh completion for bx recipes.

if command -v compdef &>/dev/null; then
  _bx() {
    # Fast fallback to file completion when there are no recipe candidates or when
    # current word is a bx option.
    #
    # shellcheck disable=SC2154
    if ((CURRENT < 2)) || [[ ${words[CURRENT]} == -* ]]; then
      _files

      return 0
    fi

    local -a completion_args

    local index
    for ((index = 2; index <= CURRENT; index++)); do
      # shellcheck disable=SC2154
      completion_args+=("${words[index]}")
    done

    local output

    output="$(bx --completion-list "${completion_args[@]}" 2>/dev/null)"

    # Fall back to file completion when there are no recipe candidates.
    if [[ -z ${output} ]]; then
      _files

      return 0
    fi

    local -a candidates

    local recipe
    while IFS= read -r recipe; do
      candidates+=("${recipe}")
    done <<<"${output}"

    compadd -- "${candidates[@]}"
  }

  compdef _bx bx 2>/dev/null
fi
