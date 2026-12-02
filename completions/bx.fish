# Fish completion for bx recipes.

function __bx_complete_recipes
    set -l tokens (commandline -opc)
    set -l current (commandline -ct)

    if test (count $tokens) -gt 0; and test "$tokens[-1]" = "$current"
        set -e tokens[-1]
    end

    set -l prev ""
    if test (count $tokens) -gt 0
        set prev "$tokens[-1]"
    end

    if contains -- "$prev" -f --file --bashfile
        __fish_complete_path "$current"
        return
    end

    if string match -q -- '-*' "$current"
        __fish_complete_path "$current"
        return
    end

    set -l candidates (bx --completion-list $tokens[2..-1] "$current" 2>/dev/null)

    if test (count $candidates) -gt 0
        printf '%s\n' $candidates
        return
    end

    __fish_complete_path "$current"
end

complete -c bx -f -a '(__bx_complete_recipes)'
