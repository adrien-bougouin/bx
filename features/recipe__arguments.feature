Feature: Recipe--Arguments

  Background:
    Given the Bashfile
      ```bash
      recipe-1() {
        echo "'recipe-1' invocation: $#, '${1:-}', '${2:-}'"
      }

      recipe-2() {
        echo "'recipe-2' invocation: $#, '$1', '$2'"
      }
      ```

  Scenario Outline: Invoke a recipe with arguments
    When invoking
      | RECIPE                      |
      | recipe-1 <RECIPE ARGUMENTS> |
    Then bx outputs to stdout
      """
      'recipe-1' invocation: <RECEIVED ARGUMENTS INFO>
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT                     |
      | bx-trace-in  | recipe-1 <RECIPE ARGUMENTS> |
      | bx-trace-out |                             |
    And bx succeeds

    Examples:
      | RECIPE ARGUMENTS            | RECEIVED ARGUMENTS INFO         |
      | arg-1                       | 1, 'arg-1', ''                  |
      | arg-1 arg-2                 | 2, 'arg-1', 'arg-2'             |
      | arg\ 1 arg\ 2               | 2, 'arg 1', 'arg 2'             |
      | "arg 1" "arg 2"             | 2, 'arg 1', 'arg 2'             |
      | --arg=arg\ 1 --arg=arg\ 2   | 2, '--arg=arg 1', '--arg=arg 2' |
      | --arg="arg 1" --arg="arg 2" | 2, '--arg=arg 1', '--arg=arg 2' |

  Scenario: Invoke a recipe with arguments including single quote
    When invoking
      | RECIPE                            |
      | recipe-1 "'it's a tricky argument'" |
    Then bx outputs to stderr
      """
      + recipe-1 ''\''it'\''s a tricky argument'\''' {
      + } # recipe-1 ''\''it'\''s a tricky argument'\'''
      """
    And bx succeeds

  Scenario: Invoke multiple recipes with arguments
    When invoking
      | RECIPE               |
      | recipe-1 arg-1 arg-2 |
      | recipe-2 arg-3 arg-4 |
    Then bx outputs to stdout
      """
      'recipe-1' invocation: 2, 'arg-1', 'arg-2'
      'recipe-2' invocation: 2, 'arg-3', 'arg-4'
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT                  |
      | bx-trace-in  | recipe-1 'arg-1' 'arg-2' |
      | bx-trace-out |                          |
      | bx-trace-in  | recipe-2 'arg-3' 'arg-4' |
      | bx-trace-out |                          |
    And bx succeeds

  Scenario Outline: Invoke a recipe with malformed argument
    When invoking
      | RECIPE                 |
      | <MALFORMED INVOCATION> |
    Then bx outputs nothing to stdout
    And bx outputs to stderr
      | FORMAT   | CONTENT                                             |
      | bx-error | Invalid recipe invocation `<MALFORMED INVOCATION>`! |
    And bx fails

    Examples:
      | MALFORMED INVOCATION |
      | recipe-1 arg-1 "     |
      | recipe-1 arg-1 )     |

  Scenario: Invoke with side-effect arguments
    Given the Bashfile
      ```bash
      recipe() {
        echo "'recipe' invocation:   $#, '${1:-}', '${2:-}'"
        echo "'recipe' side-effects: $(wc -l < side-effects.log | tr -d ' ')"
      }
      ```
    And the shell environment
      """
      SIDE_EFFECT='$(echo side-effect >> side-effects.log; echo arg-1)'
      """
    When invoking
      | RECIPE                |
      | recipe ${SIDE_EFFECT} |
    Then bx outputs to stdout
      """
      'recipe' invocation:   1, 'arg-1', ''
      'recipe' side-effects: 1
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT      |
      | bx-trace-in  | recipe arg-1 |
      | bx-trace-out |              |
    And bx succeeds
