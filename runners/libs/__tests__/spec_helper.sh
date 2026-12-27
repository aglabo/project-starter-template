#!/usr/bin/env bash
# src: runners/libs/__tests__/spec_helper.sh
# @(#) : shared test helper for runners/libs tests
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The variables set here are read by the specs and the libraries
# shellcheck disable=SC1091,SC2034

# Load the common helpers (temporary directories, stubs)
. "${SHELLSPEC_PROJECT_ROOT}/runners/__tests__/spec_helper.sh"

# Libraries source each other from here; init-vars.lib.sh sets it for the runners
# shellcheck disable=SC2034 # read by the libraries that the specs include
_AGLA_LIB_DIR="${SHELLSPEC_PROJECT_ROOT}/runners/libs"

# --- Shared spec fixture ----------------------------------------------------

# @description Build a deterministic tree of fake spec files mirroring the real
#              repository layout (`__tests__/<type>/`) for testing get_filelist().
#              The tree is built once per ShellSpec invocation and reused afterwards.
#              The memo is an on-disk completion marker rather than a shell variable,
#              because ShellSpec forks a subshell per example and a variable would
#              never reach the parent shell. The marker is stamped only after every
#              mkdir and touch has *succeeded*; a failing step aborts the build with a
#              non-zero return and leaves no marker, so the next caller rebuilds from
#              scratch instead of latching onto a half-built tree. A spec file running
#              in parallel (`.shellspec` sets `--jobs 4`) therefore can never mistake
#              an incomplete tree for a finished one. Two jobs racing while the marker
#              is still absent is harmless: mkdir -p and touch are idempotent, and each
#              job enumerates only after its own build completes.
#
#              Consumer contract: the fixture is a read-only tree shared by every
#              example of every spec file in the run. Once the marker exists it is
#              never rebuilt, so any write to it (adding, renaming or deleting a path)
#              is visible to all later examples. A consumer that needs to mutate a
#              tree must create its own directory instead of touching this one.
# @noargs
# @exitcode 0 when the fixture is ready; 1 when the tree could not be built
#         (no completion marker is left behind in that case)
# @set TEMP_DIR to the fixture root
#             (`${SPEC_FIXTURE_BASE}/deckrd-spec-fixture`)
#   Side effect: Creates that fixture root on disk, and the `.fixture-ready` marker
#             inside it, unless that marker is already present
#   Side effect: Saves the current SPEC_SEARCH_ROOT into ORIG_SPEC_SEARCH_ROOT and
#             repoints SPEC_SEARCH_ROOT at TEMP_DIR
setup_temp_specs() {
  local __root="${SPEC_FIXTURE_BASE}/deckrd-spec-fixture"
  # Marker name must not match `*.spec.sh`: get_filelist() globs the tree for specs
  local __ready="${__root}/.fixture-ready"

  # shellcheck disable=SC2034
  ORIG_SPEC_SEARCH_ROOT="${SPEC_SEARCH_ROOT:-}"
  TEMP_DIR="$__root"
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="$TEMP_DIR"

  # Rebuild until the completion marker exists. Testing the root with `-d` instead
  # would also accept a tree a parallel job is still filling in, yielding a
  # short spec list. `-f` is a builtin test, not a fork()
  if [[ ! -f $__ready ]]; then
    # Fake spec files mirroring the real layout (no e2e directory on purpose)
    local __spec __dir
    local -A __seen=()
    local -a __dirs=() __files=()
    local -a __specs=(
      "runners/__tests__/unit/args-normalize.unit.spec.sh"
      "runners/__tests__/unit/kv-store.unit.spec.sh"
      "runners/__tests__/unit/init.unit.spec.sh"
      "runners/__tests__/integration/args-normalize.integration.spec.sh"
      "runners/__tests__/system/runner.system.spec.sh"
      "runners/libs/__tests__/unit/get-filelist.unit.spec.sh"
      "skills/deckrd/skills/deckrd/scripts/__tests__/unit/project.unit.spec.sh"
      "skills/deckrd/skills/deckrd/scripts/libs/__tests__/functional/kv-store.lib.functional.spec.sh"
      "skills/deckrd/skills/deckrd/scripts/subcommands/__tests__/unit/generate-doc.unit.spec.sh"
    )

    # Collect unique parent directories and full paths, then materialize the whole
    # tree with one mkdir and one touch (each fork() costs ~0.2s on Windows/MSYS2)
    for __spec in "${__specs[@]}"; do
      __dir="${__root}/${__spec%/*}"
      [[ -v __seen["$__dir"] ]] || {
        __seen["$__dir"]=1
        __dirs+=("$__dir")
      }
      __files+=("${__root}/${__spec}")
    done

    # Fail fast: a partially built tree must not be stamped as complete.
    # `||` and `return` are shell internals, so this costs no extra fork().
    # `set -e` is not an option here: ShellSpec does not enable errexit in Before hooks
    mkdir -p "${__dirs[@]}" || return 1
    touch "${__files[@]}" || return 1
    # Stamp completion last and only on success, so the marker always implies a
    # finished tree. A redirection, not a command: no fork()
    : > "$__ready" || return 1
  fi
}

# @description Restore the variables saved by setup_temp_specs(). The fixture tree
#              itself is deliberately left on disk so the next example reuses it;
#              it lives under SHELLSPEC_TMPBASE, which ShellSpec's runner cleanup()
#              removes wholesale when the run ends, so nothing leaks.
#   Side effect: Removes variable TEMP_DIR
#   Side effect: Restores SPEC_SEARCH_ROOT from ORIG_SPEC_SEARCH_ROOT
teardown_temp_specs() {
  unset TEMP_DIR
  # shellcheck disable=SC2034
  SPEC_SEARCH_ROOT="${ORIG_SPEC_SEARCH_ROOT:-}"
}

# @description Set FIXTURE_DIR to a new temporary directory. It is a physical path, so that it has
#              one spelling and a link in it is one an example made itself.
# @noargs
# @set FIXTURE_DIR string Physical path of the new directory
# @exitcode 0 FIXTURE_DIR is set
# @exitcode 1 No directory; FIXTURE_DIR stays unset. A caller must stop with "|| return"
make_fixture_dir() {
  local base
  unset FIXTURE_DIR
  if ! base="$(mktemp -d "${TMPDIR:-/tmp}/deckrd-tmp.XXXXXX")" || [ -z "$base" ] \
    || ! base="$(cd "$base" && pwd -P)"; then
    echo "Error: cannot make a fixture directory" >&2
    return 1
  fi
  FIXTURE_DIR="$base"
}

# @description Remove the directory of make_fixture_dir.
# @noargs
# @exitcode 0 The directory is removed, or there is none
cleanup_fixture_dir() {
  [ -n "${FIXTURE_DIR:-}" ] || return 0
  rm -rf "${FIXTURE_DIR}"
}

# @description uname -s value of Git Bash.
_GITBASH_S='MINGW64_NT-10.0-26300'
# @description uname -r value of Git Bash.
_GITBASH_R='3.6.5-1.x86_64'
# @description uname -r value of WSL.
_WSL_R='5.15.167.4-microsoft-standard-WSL2'
# @description uname -r value of a plain Linux.
_PLAIN_R='6.8.0-45-generic'

# @description Define a stub of uname that answers -s and -r from STUB_UNAME_S and STUB_UNAME_R.
# @noargs
# @exitcode 0 The stub is defined
stub_uname() {
  # shellcheck disable=SC2329
  uname() {
    case $1 in
      -s) printf '%s\n' "$STUB_UNAME_S" ;;
      -r) printf '%s\n' "$STUB_UNAME_R" ;;
    esac
  }
}

# @description Make uname answer as Git Bash does. A drive letter is converted for the shell that
#              uname reports, so this keeps an example independent of the host.
# @noargs
# @set STUB_UNAME_S string uname -s of Git Bash
# @set STUB_UNAME_R string uname -r of Git Bash
use_gitbash_uname() {
  STUB_UNAME_S="$_GITBASH_S"
  STUB_UNAME_R="$_GITBASH_R"
  stub_uname
}

# @description Make uname answer as WSL does.
# @noargs
# @set STUB_UNAME_S string uname -s of WSL
# @set STUB_UNAME_R string uname -r of WSL
use_wsl_uname() {
  STUB_UNAME_S='Linux'
  STUB_UNAME_R="$_WSL_R"
  stub_uname
}

# @description Make uname answer as a plain Linux does, which is neither Git Bash nor WSL.
# @noargs
# @set STUB_UNAME_S string uname -s of Linux
# @set STUB_UNAME_R string uname -r of a plain Linux
use_plain_uname() {
  STUB_UNAME_S='Linux'
  STUB_UNAME_R="$_PLAIN_R"
  stub_uname
}

# @description Make a symbolic link <link> to <target>. A host that cannot make one is not an error;
#              an example that needs the link skips itself with not_a_symlink.
# @arg $1 string Target
# @arg $2 string Link
# @exitcode 0 Always
make_link() {
  ln -s "$1" "$2" 2> /dev/null || true
}

# @description Succeed when <path> is not a real symbolic link (ln -s may copy instead).
# @arg $1 string Path
# @exitcode 0 <path> is not a symbolic link
# @exitcode 1 <path> is a symbolic link
not_a_symlink() {
  [ ! -L "$1" ]
}

# @description Print a library without its "# src:" line, the only line allowed to differ between
#              a library and its copy.
# @arg $1 string Path from the project root
# @stdout The library without its "# src:" line
body_of() {
  grep -v '^# src:' "${SHELLSPEC_PROJECT_ROOT}/$1"
}

# @description Register fixed values in _PATH_ENVIRON, so that no example depends on the machine.
#              The paths are only processed as strings and do not have to exist.
# @noargs
# @set _PATH_ENVIRON array Fixed directories
setup_path_environ() {
  use_gitbash_uname
  PROJECT_ROOT=/c/proj
  SCRIPT_ROOT=/c/proj/runners
  HOME=/c/home/u
  TEMP='W:\temp'
  unset TMP XDG_CONFIG_HOME
  init_path_environ
}

# @description Empty _PATH_ENVIRON after a setup, so that an example sees only what its own call
#              stores.
# @noargs
# @set _PATH_ENVIRON array Empty
clear_path_environ() {
  _PATH_ENVIRON=()
}

# @description Source a library in a child shell without _AGLA_LIB_DIR, then again with it set.
# @arg $1 string Library file name in runners/libs
# @arg $2 string Load guard variable of the library, removed from the child environment
# @arg $3 string Function that the second load defines
# @stdout "status=<status of the first load>", then the function name
# @stderr The message of the refused load
run_load_without_lib_dir() {
  # shellcheck disable=SC2016 # expanded by the child shell, not here
  env -u _AGLA_LIB_DIR -u "$2" bash -c '. "$1"; echo "status=$?"; _AGLA_LIB_DIR="$2"; . "$1" && declare -F "$3"' _ \
    "${SHELLSPEC_PROJECT_ROOT}/runners/libs/$1" "${SHELLSPEC_PROJECT_ROOT}/runners/libs" "$3"
}

# --- Shared by the get-filelist.lib.sh specs ---

_GFL_LIB="${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# @description Create a search root holding one spec file under __tests__/unit
gfl_setup() {
  _rgs_setup
  mkdir -p "${_RGS_TMP}/root/a/__tests__/unit"
  : > "${_RGS_TMP}/root/a/__tests__/unit/x.spec.sh"
}

# --- Shared by the tempfile.lib.sh specs ---

# @description Make an empty fixture directory. BAD_DIR is a path in it that normalize_path rejects;
#              it is not created.
# @noargs
# @set FIXTURE_DIR string Fixture directory
# @set BAD_DIR string Rejected path
setup_temp_fixture() {
  make_fixture_dir || return
  BAD_DIR="${FIXTURE_DIR}/./bad(name)"
}

# --- Shared by the resolve_lint_filelist() specs ---

# @description Create empty files under the search root
# @arg $@ Paths relative to the search root
gfl_make_files() {
  local __f
  for __f in "$@"; do
    mkdir -p "$(dirname "${_RGS_TMP}/root/${__f}")"
    : > "${_RGS_TMP}/root/${__f}"
  done
}

# @description Create a git work tree as the search root; ignored.md is gitignored
rlf_setup() {
  _rgs_setup
  gfl_make_files README.md CHANGELOG.md docs/guide.md ignored.md .git/.keep
  echo ignored.md > "${_RGS_TMP}/root/.gitignore"
}

# @description Run resolve_lint_filelist in a subshell, with the search root as the working directory
# @arg $1 string Space-separated options that take a value
# @arg $@ Lint arguments
# @stdout One "option: <arg>" line per LINT_OPTIONS element, then one "file: <path>" line per LINT_FILES element
rlf_run_with() {
  (
    cd "${_RGS_TMP}/root" || exit 99
    # the runners call it under these options
    set -euo pipefail
    # shellcheck disable=SC1090
    . "$_GFL_LIB"
    resolve_lint_filelist "$@" || exit $?
    local __e
    for __e in ${LINT_OPTIONS[@]+"${LINT_OPTIONS[@]}"}; do printf 'option: %s\n' "$__e"; done
    for __e in ${LINT_FILES[@]+"${LINT_FILES[@]}"}; do printf 'file: %s\n' "$__e"; done
  )
}

# @description Run resolve_lint_filelist with no value-taking options
# @arg $@ Lint arguments
rlf_run() {
  rlf_run_with '' "$@"
}

# @description Run resolve_lint_filelist with a stub rg that exits 2 first on PATH
# @arg $@ Lint arguments
rlf_run_rg_fails() {
  _rgs_write_stub 'exit 2'
  PATH="${_RGS_TMP}/bin:${PATH}" rlf_run "$@"
}
