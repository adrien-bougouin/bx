Feature: Recipe -- Failure Handling

  Background:
    Given the Bashfile
      ```bash
      recipe-1() {
        echo "'recipe-1' invoked!"
      }

      recipe-2() {
        echo "'recipe-2' invoked!"
      }

      error-42-recipe() {
        return 42
      }

      panic-recipe() {
        echo "Before 'panic-recipe' failure!"
        call-missing-function
        echo "After 'panic-recipe' failure!"
      }

      resilient-recipe() {
        bx::invoke error-42-recipe recipe-1 recipe-2 || echo "Error caught!"

        echo "'resilient-recipe' invoked!"
      }
      ```

  Scenario: Invoke a recipe that fails
    When invoking
      | RECIPE       |
      | panic-recipe |
    Then bx outputs to stdout
      """
      Before 'panic-recipe' failure!
      """
    And bx outputs to stderr
      | FORMAT      | CONTENT                                                         |
      | bx-trace-in | panic-recipe                                                    |
      | bx-error    | /Bashfile: line \d+: call-missing-function: command not found$/ |
      | bx-error    | Recipe `panic-recipe` exited with status 127!                   |
    And bx fails

  Scenario: Invoke a mix of recipes that succeed and fail
    When invoking
      | RECIPE       |
      | recipe-1     |
      | panic-recipe |
      | recipe-2     |
    Then bx outputs to stdout
      """
      'recipe-1' invoked!
      Before 'panic-recipe' failure!
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT                                                         |
      | bx-trace-in  | recipe-1                                                        |
      | bx-trace-out |                                                                 |
      | bx-trace-in  | panic-recipe                                                    |
      | bx-error     | /Bashfile: line \d+: call-missing-function: command not found$/ |
      | bx-error     | Recipe `panic-recipe` exited with status 127!                   |
    And bx fails

  Scenario: Invoke a recipe that returns a non-zero status
    When invoking
      | RECIPE          |
      | error-42-recipe |
    Then bx outputs nothing to stdout
    And bx outputs to stderr
      | FORMAT      | CONTENT                                         |
      | bx-trace-in | error-42-recipe                                 |
      | bx-error    | Recipe `error-42-recipe` exited with status 42! |
    And bx fails

  @regression
  Scenario: Invoke a chain of nested recipes in a conditional context when the first recipe fails
    When invoking
      | RECIPE           |
      | resilient-recipe |
    Then bx outputs to stdout
      """
      Error caught!
      'resilient-recipe' invoked!
      """
    And bx outputs to stderr
      | FORMAT       | CONTENT          |
      | bx-trace-in  | resilient-recipe |
      | bx-trace-in  | error-42-recipe  |
      | bx-trace-out |                  |
      | bx-trace-out |                  |
    And bx succeeds
