Feature: Recipe--Shell Options

  A recipe can change the shell options locally. The shell option changes do not
  affect bx or other recipes.

  Scenario: Invoke multiple recipes when one sets xtrace
    Given the Bashfile
      ```bash
      hello-xtrace() {
        set -x

        echo "Hello"
      }

      world() {
        echo "World!"
      }
      ```
    When invoking
      | RECIPE       |
      | hello-xtrace |
      | world        |
    Then bx outputs to stdout
      """
      Hello
      World!
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT      |
      | bx-trace-in  | hello-xtrace |
      | xtrace       | echo Hello   |
      | bx-trace-out |              |
      | bx-trace-in  | world        |
      | bx-trace-out |              |
    And bx succeeds

  Scenario: Invoke a recipe that sets xtrace and then invokes another recipe
    Given the Bashfile
      ```bash
      hello-world-xtrace() {
        echo "-----"

        set -x

        echo "Hello"
        bx::invoke world
        echo "-----"
      }

      world() {
        echo "World!"

        set +x
      }
      ```
    When invoking
      | RECIPE             |
      | hello-world-xtrace |
    Then bx outputs to stdout
      """
      -----
      Hello
      World!
      -----
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT            |
      | bx-trace-in  | hello-world-xtrace |
      | xtrace       | echo Hello         |
      | xtrace       | bx::invoke world   |
      | bx-trace-in  | world              |
      | bx-trace-out |                    |
      | xtrace       | echo -----         |
      | bx-trace-out |                    |
    And bx succeeds

  Scenario: Invoke a recipe that alters shell options
    Given the shell environment
      ```bash
      shopt -u shift_verbose
      ```
    And the Bashfile
      ```bash
      recipe() {
        shopt -s shift_verbose
        set -x +o pipefail

        _shopt shift_verbose
        _shopt -o xtrace
        _shopt -o pipefail
      }

      print-options() {
        echo "-----"
        _shopt shift_verbose
        _shopt -o xtrace
        _shopt -o pipefail
      }

      _shopt() {
        {
          shopt "$@" | sed -E 's/[[:space:]]+/ /g' || true
        } 2>/dev/null
      }
      ```
    When invoking
      | RECIPE        |
      | recipe        |
      | print-options |
    Then bx outputs to stdout
      """
      shift_verbose on
      xtrace on
      pipefail off
      -----
      shift_verbose off
      xtrace off
      pipefail on
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT              |
      | bx-trace-in  | recipe               |
      | xtrace       | _shopt shift_verbose |
      | xtrace       | _shopt -o xtrace     |
      | xtrace       | _shopt -o pipefail   |
      | bx-trace-out |                      |
      | bx-trace-in  | print-options        |
      | bx-trace-out |                      |
    And bx succeeds

  Scenario: Invoke a recipe that uses an invalid shell option
    Given the Bashfile
      ```bash
      invalid-recipe() {
        set -o bogus
      }
      ```
    When invoking
      | RECIPE         |
      | invalid-recipe |
    Then bx outputs nothing to stdout
    And bx outputs to stderr
      | FORMAT      | CONTENT                                             |
      | bx-trace-in | invalid-recipe                                      |
      |             | /Bashfile: line 2: set -o bogus: invalid usage$/    |
      | bx-error    | /Recipe `invalid-recipe` exited with status [12]!$/ |
    And bx fails

  Scenario: Invoke a recipe that handles an invalid shell option
    Given the Bashfile
      ```bash
      recipe() {
        set -o bogus 2>/dev/null || echo "Error caught!"

        echo "'recipe' invoked!"
      }
      ```
    When invoking
      | RECIPE |
      | recipe |
    Then bx outputs to stdout
      """
      Error caught!
      'recipe' invoked!
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT |
      | bx-trace-in  | recipe  |
      | bx-trace-out |         |
    And bx succeeds

  @regression
  Scenario: Invoke a recipe that calls set multiple times and sets xtrace twice
    Given the Bashfile
      ```bash
      double-xtrace() {
        echo '-----'

        set -x
        set -x
        set -e

        echo "Hello, World!"

        set +x

        echo '-----'
      }
      ```
    When invoking
      | RECIPE        |
      | double-xtrace |
    Then bx outputs to stdout
      """
      -----
      Hello, World!
      -----
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT              |
      | bx-trace-in  | double-xtrace        |
      | xtrace       | set -x               |
      | xtrace       | set -e               |
      | xtrace       | echo 'Hello, World!' |
      | xtrace       | set +x               |
      | bx-trace-out |                      |
    And bx succeeds

  @regression
  Scenario: Invoke a recipe that invokes another recipe without losing errexit
    Given the Bashfile
      ```bash
      composite-recipe() {
        bx::invoke inner

        if shopt -qo errexit; then
          echo "errexit on"
        else
          echo "errexit off"
        fi
      }

      inner() {
        set +e
      }
      ```
    When invoking
      | RECIPE           |
      | composite-recipe |
    Then bx outputs to stdout
      """
      errexit on
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT          |
      | bx-trace-in  | composite-recipe |
      | bx-trace-in  | inner            |
      | bx-trace-out |                  |
      | bx-trace-out |                  |
    And bx succeeds
