# `bx`

[![CI/CD](https://img.shields.io/github/actions/workflow/status/adrien-bougouin/bx/cicd.yml?branch=main&logo=github&label=CI/CD)](https://github.com/adrien-bougouin/bx/actions/workflows/cicd.yml)
[![License](https://img.shields.io/github/license/adrien-bougouin/bx?label=License)](https://github.com/adrien-bougouin/bx/blob/main/LICENSE)
[![Latest](https://img.shields.io/github/v/release/adrien-bougouin/bx?logo=github&label=Latest)](https://github.com/adrien-bougouin/bx/releases/latest)
[![Installs](https://img.shields.io/github/downloads/adrien-bougouin/bx/install.sh?displayAssetName=false&label=Installs)](https://github.com/adrien-bougouin/bx#installation)

A pure Bash-configurable build automation and recipe invocation tool.

`bx` reads a Bash configuration file, `Bashfile`, treats the functions as recipes, and invokes them by name.
A recipe declared in the `Bashfile` as follows:
```bash
lint() {
  shellcheck "src/*.sh"
}
```
is invoked with
```bash
bx lint
```

For the design principles and the scope of `bx`, see [VISION.md](VISION.md).

## Requirements
All you need is Bash 3.2 or above.

## Installation
Install the latest release using the standalone installer:
```bash
curl -fsSL "https://github.com/adrien-bougouin/bx/releases/latest/download/install.sh" | bash
```

<details>
  <summary>Other installation methods</summary>

  ### [Homebrew](https://brew.sh/)
  ```bash
  brew install adrien-bougouin/tap/bx
  ```

  The installer prints a caveat with the resolved skill path. To let AI agents discover the `bx` skill, symlink it:
  ```bash
  mkdir -p ~/.agents/skills
  ln -s "$(brew --prefix bx)/libexec/skills/bx" ~/.agents/skills/bx
  ```

  ### [mise-en-place](https://mise.jdx.dev/)
  ```bash
  mise use -g packslip:github.com/adrien-bougouin/bx
  mise skills sync --global
  ```

  ### Source (edge)
  ```bash
  git clone https://github.com/adrien-bougouin/bx.git
  cd bx
  ./bin/bx install
  ```
</details>

<details>
  <summary>Updating and uninstalling</summary>

  | Method               | Update               | Uninstall               |
  | -------------------- | -------------------- | ----------------------- |
  | Standalone installer | `bx-update`          | `bx-uninstall`          |
  | Homebrew             | `brew upgrade bx`    | `brew uninstall bx`     |
  | `mise`               | `mise upgrade`<br>`mise skills sync --global` | `mise unuse -g packslip:github.com/adrien-bougouin/bx`<br>`mise skills sync --global --prune` |
  | Source (edge)        | `git pull`           | `./bin/bx uninstall`    |
</details>

## Quick Reference
```
$ bx --help
Usage: bx [options] [--] [recipe] ...

Options:
    -f FILE, --file=FILE, --bashfile=FILE
        Read FILE as a bashfile. Only one bashfile may be specified.
    -h, --help
        Show this help.
    -l, --list
        Show the available recipes.
    -q, --quiet
        Do not display the invoked recipe traces, nor the xtrace output.
    -v, --version
        Show version.
    -y, --yes
        Do not ask for confirmation before invoking a recipe
        (automatically confirm).
```

## Important Note
`bx` sources the `Bashfile` on every execution, including `bx --list`, and shell completion on `Tab`.
Any instruction in the `Bashfile` global scope therefore runs before recipes are listed or invoked, including when the `Bashfile` was found by upward lookup in a parent directory.
Prefer using the `Bashfile` global scope to build variables and declare functions, and place commands with side effects inside recipes: they will then run only when explicitly invoked.

## Key Features
### `Bashfile` lookup
`bx` looks for the nearest `Bashfile`, walking up the directory tree from the current working directory, allowing invocation of recipes from any subdirectory of a project.
However, the user is responsible for ensuring the `Bashfile` works regardless of the directory `bx` is invoked from.

### Recipe chaining
Invoke multiple recipes in one go.

```bash
bx format lint
```

### Recipe arguments
Pass arguments to recipes by quoting the recipe name and its arguments.

```bash
bx format 'lint --some-lint-option'
```

### Shell completion
Press `Tab` after `bx`, or after an already-typed recipe, to complete the next recipe name from the current `Bashfile`, or from the file selected with `-f`.

### Recipe annotations
Annotations are directives placed inside a recipe body to instruct `bx` on how to treat the recipe.

All annotations must appear at the top of the recipe body, before any executable instruction.

#### `@help`
Describe a recipe with the annotation `@help`.
The description is displayed by `bx --list`, and can span multiple lines by passing several arguments.

```bash
# Bashfile

recipe() {
  @help "Line 1" \
    "Line 2"

  # ...
}
```

#### `@default`
Set which recipe to invoke when executing `bx` without an explicit recipe.

```bash
# Bashfile

recipe() {
  @default

  # ...
}
```

#### `@confirm`
Mark a recipe as requiring user confirmation before it is executed.
When the recipe is about to be invoked, `bx` prompts with a `[y/N]` question and waits for a single-character reply.
Pressing `y` confirms the invocation; any other input (including an empty reply) cancels it and aborts the `bx` execution.

```bash
# Bashfile

destructive-recipe() {
  @confirm

  rm -rf ./build
}
```

Pass option `-y` (or `--yes`) to skip all confirmation prompts and run every recipe automatically.

### Nested recipe invocation (`bx::invoke`)
Invoke other recipes from within a recipe at runtime.

```bash
# Bashfile

composite-recipe() {
  # Pre-processing...

  bx::invoke recipe-1
  bx::invoke recipe-2

  # Post-processing...
}
```

Similar to when invoking recipes with `bx`, pass option `-y` (or `--yes`) to `bx::invoke` to auto-confirm the nested recipe invocations that require confirmation.

### Scope boundaries
Recipes declared as regular functions (syntax `recipe_name() { ... }`) share the same scope.
If they modify global variables, the changes will be visible from other recipes.

Recipes declared as a subprocess (syntax `recipe_name() ( ... )`) operate in a fork.
Nested invocations inside a subprocess recipe see its global changes; later top-level invocations do not.

```bash
# Bashfile

GLOBAL="default-value"

print-global() {
  echo "GLOBAL=${GLOBAL}"
}

change-global() {
  GLOBAL="changed-value"

  bx::invoke print-global
}

change-global--subprocess() (
  GLOBAL="changed-value"

  bx::invoke print-global
)
```

```bash
bx -q change-global print-global
# stdout: GLOBAL=changed-value
# stdout: GLOBAL=changed-value

bx -q change-global--subprocess print-global
# stdout: GLOBAL=changed-value
# stdout: GLOBAL=default-value
```

### Recipe traces
`bx` prints a trace line to standard error before and after each invoked recipe, prefixed with a character consistent with `PS4` (default `+`).
Nested recipes are annotated with their invocation level, and closing traces name the completed recipe.

```
+ top-level-recipe {
+ [2] nested-recipe {
+ [2] } # nested-recipe
+ } # top-level-recipe
```

Use `-q` (or `--quiet`) to disable traces for a single invocation.
To disable recipe traces by default, export `BX_RECIPE_TRACE=0`.

### Shell options
Recipes can set their own shell options.
For instance, a recipe can set `set -x` to trace the recipe instructions.

```bash
# Bashfile

recipe() {
  # Instructions here will never be traced.

  set -x

  # Instructions here will be traced.
}
```

Shell options set from a recipe are isolated to that recipe.
Subsequent recipe invocations, or nested recipe invocations, will not be impacted by shell option changes from another recipe, nor by those of `bx` itself.

### Failed recipes
When a recipe exits with a nonzero status, `bx` stops the invocation and reports the failure on standard error, naming the requested recipe and its exit status:

```
bx: Recipe `test` exited with status 1!
```

Recipes may define an `EXIT` trap for cleanup.
`bx` runs it before printing the failure summary, and the trap sees the original exit status in `$?`.
Note the summary is not suppressed by `-q`/`--quiet`; only recipe traces and `xtrace` are.

## Contributing
Contributions are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md) for the setup, test, and style guidelines.
Read [VISION.md](VISION.md) before proposing a change.
