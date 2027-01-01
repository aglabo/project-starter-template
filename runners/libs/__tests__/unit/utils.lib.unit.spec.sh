#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/utils.lib.unit.spec.sh
# @(#) : BDD unit tests for utils.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# cspell:words TMPBASE

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/utils.lib.sh"

# --- internal helpers ---
# Root of the fake projects and config directories for the config path functions
_RCF_FIXTURE_ROOT="${SPEC_FIXTURE_BASE}/utils-resolve-config-file-fixture"

# Config path relative to a user config directory
_RCF_GLOBAL_RELPATH='tool/tool.yaml'

# PROJECT_ROOT. No space in the name: path.lib.sh does not accept one
_RCF_PROJECT="${_RCF_FIXTURE_ROOT}/project"

# Directory sharing PROJECT_ROOT as a name prefix, outside every allowed directory
_RCF_SIBLING="${_RCF_PROJECT}-sibling"

# XDG_CONFIG_HOME holding the global config
_RCF_XDG="${_RCF_FIXTURE_ROOT}/xdg"

# HOME holding the global config under .config
_RCF_HOME="${_RCF_FIXTURE_ROOT}/home"

# HOME without `.config`
_RCF_HOME_WITHOUT_CONFIG="${_RCF_FIXTURE_ROOT}/home-without-config"

# Global config candidates as a runner passes them, expanded by normalize_path()
# shellcheck disable=SC2016
_RCF_XDG_CANDIDATE='${XDG_CONFIG_HOME}/global-configs/'"$_RCF_GLOBAL_RELPATH"

# shellcheck disable=SC2016
_RCF_HOME_CANDIDATE='${HOME}/.config/global-configs/'"$_RCF_GLOBAL_RELPATH"

# @description Build the fake project and config directories for the config path functions,
#              and point PROJECT_ROOT, XDG_CONFIG_HOME and HOME at them.
#              mkdir -p and `: >` are idempotent, so repeated calls under `--jobs 4` are safe
# @noargs
# @exitcode 0 when the fixture files exist
#   Side effect: Creates _RCF_FIXTURE_ROOT and its contents on disk; exports PROJECT_ROOT, XDG_CONFIG_HOME, HOME
setup_config_path_fixture() {
  mkdir -p "${_RCF_PROJECT}/configs" "$_RCF_SIBLING" "${_RCF_XDG}/global-configs/tool" \
    "${_RCF_HOME}/.config/global-configs/tool" "$_RCF_HOME_WITHOUT_CONFIG"
  : > "${_RCF_PROJECT}/tool.yaml"
  : > "${_RCF_PROJECT}/configs/tool.yaml"
  : > "${_RCF_SIBLING}/tool.yaml"
  : > "${_RCF_HOME}/outside.yaml"
  : > "${_RCF_XDG}/global-configs/${_RCF_GLOBAL_RELPATH}"
  : > "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
  export PROJECT_ROOT="$_RCF_PROJECT"
  export XDG_CONFIG_HOME="$_RCF_XDG"
  export HOME="$_RCF_HOME"
  # The fixtures may live under the temp directory, which would make every path accessible
  unset TEMP TMP
}

# @description Re-read the environment variables the fixtures changed, then run resolve_configs()
# @arg $@ string Arguments passed to resolve_configs()
# @exitcode Status of resolve_configs()
run_resolve_configs() {
  init_path_environ
  resolve_configs "$@"
}

# @description Make a current directory holding c.yaml and abs.conf, with ProjectRoot below it.
#              The directory is set as TEMP, so that it is an allowed directory.
# @noargs
# @set FIXTURE_DIR string Current directory
# @set PROJECT_ROOT string <fixture>/root
setup_config_dir() {
  make_fixture_dir || return
  : >"${FIXTURE_DIR}/c.yaml"
  : >"${FIXTURE_DIR}/abs.conf"
  mkdir "${FIXTURE_DIR}/root"
  cd "$FIXTURE_DIR" || return
  PROJECT_ROOT="${FIXTURE_DIR}/root"
  # shellcheck disable=SC2034 # read by the library under test
  TEMP="$FIXTURE_DIR"
  init_path_environ
}

# --- test body ---
# @description Exit code constants shared by the runner scripts
Describe "T-LIB-EC: exit code constants"
  Describe "Given: the library is loaded"
    Describe "When: an exit code constant is read"
      Describe "Then: [T-01-01] - holds the conventional exit code"
        It '[Normal] T-LIB-EC-01: EXIT_CONFIG_NOT_FOUND is 78 (EX_CONFIG)'
          The value "$EXIT_CONFIG_NOT_FOUND" should equal 78
        End
      End
    End
  End
End

# @description Print the first existing file of the arguments, in the given order
Describe "T-LIB-RCF: resolve_configs()"
  Describe "Given: fake project and global config directories"
    BeforeEach 'setup_config_path_fixture'

    Describe "When: resolve_configs is called with existing candidates"
      Describe "Then: [T-01-01] - prints the first one in the given order"
        It '[Normal] T-LIB-RCF-01: returns the first path when it exists'
          When call run_resolve_configs skip 'tool.yaml' 'configs/tool.yaml'
          The output should equal "${_RCF_PROJECT}/tool.yaml"
          The status should be success
        End

        It '[Normal] T-LIB-RCF-02: returns a later path when the earlier ones are absent'
          When call run_resolve_configs skip 'none.yaml' 'configs/tool.yaml'
          The output should equal "${_RCF_PROJECT}/configs/tool.yaml"
          The status should be success
        End

        It '[Edge] T-LIB-RCF-11: follows the given order, not the kind of path'
          When call run_resolve_configs skip "$_RCF_XDG_CANDIDATE" 'tool.yaml'
          The output should equal "${_RCF_XDG}/global-configs/${_RCF_GLOBAL_RELPATH}"
        End
      End

      Describe "Then: [T-01-02] - expands a variable in a candidate"
        # shellcheck disable=SC2016 # literal string
        It '[Normal] T-LIB-RCF-08: expands ${XDG_CONFIG_HOME}'
          When call run_resolve_configs skip 'none.yaml' "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
          The output should equal "${_RCF_XDG}/global-configs/${_RCF_GLOBAL_RELPATH}"
          The status should be success
        End

        # shellcheck disable=SC2016 # literal string
        It '[Normal] T-LIB-RCF-09: expands ${HOME} when XDG_CONFIG_HOME lacks the file'
          export XDG_CONFIG_HOME="${_RCF_HOME}/.config/missing"
          When call run_resolve_configs skip "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
          The output should equal "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
          The status should be success
        End

        It '[Edge] T-LIB-RCF-10: skips a path with an unset variable'
          unset XDG_CONFIG_HOME
          When call run_resolve_configs skip "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
          The output should equal "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
          The stderr should be blank
          The status should be success
        End
      End

      Describe "Then: [T-01-03] - skips a directory or a rejected path"
        It '[Edge] T-LIB-RCF-03: skips a directory'
          When call run_resolve_configs skip 'configs' 'tool.yaml'
          The output should equal "${_RCF_PROJECT}/tool.yaml"
        End

        It '[Edge] T-LIB-RCF-06: skips a rejected path and returns a later one'
          When call run_resolve_configs skip "${_RCF_SIBLING}/tool.yaml" 'tool.yaml'
          The output should equal "${_RCF_PROJECT}/tool.yaml"
          The stderr should be blank
          The status should be success
        End
      End
    End

    Describe "When: resolve_configs is called without a usable candidate"
      Describe "Then: [T-01-04] - returns 78 without a message"
        It '[Error] T-LIB-RCF-04: prints an empty string and returns 78 when no path exists'
          When call run_resolve_configs skip 'none.yaml' 'none2.yaml'
          The output should equal ""
          The stderr should be blank
          The status should equal 78
        End

        It '[Edge] T-LIB-RCF-05: returns 78 without arguments'
          When call run_resolve_configs skip
          The output should equal ""
          The status should equal 78
        End

        It '[Error] T-LIB-RCF-07: returns 78 without a message when every path is rejected'
          When call run_resolve_configs skip '../tool.yaml' "${_RCF_SIBLING}/tool.yaml"
          The output should equal ""
          The stderr should be blank
          The status should equal 78
        End
      End
    End
  End

  Describe "Given: the current directory holds c.yaml and ProjectRoot does not"
    BeforeEach 'setup_config_dir'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: resolve_configs is called with an absolute candidate"
      Describe "Then: [T-01-04] - finds the file"
        It "[Normal] T-LIB-RCF-12: prints an existing absolute candidate"
          When call resolve_configs strict "${FIXTURE_DIR}/c.yaml"
          The status should be success
          The output should eq "${FIXTURE_DIR}/c.yaml"
          The stderr should eq ""
        End
      End
    End

    Describe "When: resolve_configs is called with a relative candidate before an absolute one"
      Describe "Then: [T-01-05] - goes on to the next candidate"
        It "[Normal] T-LIB-RCF-13: prints the absolute candidate in skip mode"
          When call resolve_configs skip 'c.yaml' "${FIXTURE_DIR}/abs.conf"
          The status should be success
          The output should eq "${FIXTURE_DIR}/abs.conf"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-RCF-14: prints the absolute candidate in strict mode"
          When call resolve_configs strict 'c.yaml' "${FIXTURE_DIR}/abs.conf"
          The status should be success
          The output should eq "${FIXTURE_DIR}/abs.conf"
          The stderr should eq ""
        End
      End
    End

    Describe "When: resolve_configs is called with a relative candidate"
      Describe "Then: [T-01-06] - skips the candidate"
        It "[Edge] T-LIB-RCF-15: finds no file in skip mode"
          When call resolve_configs skip 'c.yaml'
          The status should eq 78
          The output should eq ""
          The stderr should eq ""
        End

        It "[Edge] T-LIB-RCF-16: does not find a relative candidate that exists under \$PWD"
          When call resolve_configs strict 'c.yaml'
          The status should eq 78
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

# @description strict mode: a rejected path is an error
Describe "T-LIB-RCS: resolve_configs strict"
  Describe "Given: fake project and global config directories"
    BeforeEach 'setup_config_path_fixture'

    Describe "When: resolve_configs strict is called with acceptable candidates"
      Describe "Then: [T-01-01] - prints the first existing file"
        It '[Normal] T-LIB-RCS-01: returns the first existing file'
          When call run_resolve_configs strict 'none.yaml' 'tool.yaml'
          The output should equal "${_RCF_PROJECT}/tool.yaml"
          The status should be success
        End

        It '[Edge] T-LIB-RCS-07: skips a path with an unset variable'
          unset XDG_CONFIG_HOME
          When call run_resolve_configs strict "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
          The output should equal "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
          The stderr should be blank
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - returns 78 when none exists"
        It '[Normal] T-LIB-RCS-02: returns 78 without a message when no path exists'
          When call run_resolve_configs strict 'none.yaml' 'none2.yaml'
          The output should equal ""
          The stderr should be blank
          The status should equal 78
        End
      End
    End

    Describe "When: resolve_configs is called with a rejected argument"
      Describe "Then: [T-01-03] - returns 1 with an error"
        It '[Error] T-LIB-RCS-03: returns 1 and shows a rejected path, without trying later ones'
          When call run_resolve_configs strict "${_RCF_SIBLING}/tool.yaml" 'tool.yaml'
          The output should equal ""
          The stderr should equal "Error: path not accessible: ${_RCF_SIBLING}/tool.yaml"
          The status should equal 1
        End

        It '[Error] T-LIB-RCS-04: returns 1 for a Japanese directory name'
          When call run_resolve_configs strict '日本語/tool.yaml' 'tool.yaml'
          The stderr should equal 'Error: path not accessible: 日本語/tool.yaml'
          The status should equal 1
        End

        It '[Error] T-LIB-RCS-05: returns 1 for an empty path'
          When call run_resolve_configs strict '' 'tool.yaml'
          The stderr should equal 'Error: invalid path: '
          The status should equal 1
        End

        It '[Error] T-LIB-RCS-06: returns 1 for an unknown mode'
          When call run_resolve_configs 'tool.yaml'
          The stderr should equal 'Error: invalid mode: tool.yaml'
          The status should equal 1
        End
      End
    End
  End
End

# @description Print the missing-config message and pass the status through
Describe "T-LIB-RCE: report_config_error()"
  Describe "Given: a status of a config lookup"
    Describe "When: report_config_error is called"
      Describe "Then: [T-01-01] - names the file for 78"
        It '[Error] T-LIB-RCE-01: shows the file name for 78'
          When call report_config_error 78 tool.yaml
          The stderr should equal 'Error: config file not found: tool.yaml'
          The status should equal 78
        End
      End

      Describe "Then: [T-01-02] - adds no message for another status"
        It '[Error] T-LIB-RCE-02: adds no message for another status'
          When call report_config_error 1 tool.yaml
          The stderr should be blank
          The status should equal 1
        End
      End
    End
  End
End

# @description The config lookup of a runner: configs/, project root, then the global configs
Describe "T-LIB-RRC: resolve_runner_config()"
  Describe "Given: fake project and global config directories"
    BeforeEach 'setup_config_path_fixture' 'init_path_environ'

    Describe "When: resolve_runner_config is called"
      Describe "Then: [T-01-01] - prefers configs/"
        It '[Normal] T-LIB-RRC-01: prefers configs/ over the project root'
          When call resolve_runner_config tool.yaml
          The output should equal "${_RCF_PROJECT}/configs/tool.yaml"
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - reports a missing file"
        It '[Error] T-LIB-RRC-02: reports a missing file and returns 78'
          When call resolve_runner_config none.yaml
          The output should equal ''
          The stderr should equal 'Error: config file not found: none.yaml'
          The status should equal 78
        End
      End
    End
  End
End

# @description The lib cannot be loaded before _AGLA_LIB_DIR is set
Describe "T-LIB-LGU: load guard"
  Describe "Given: a shell without _AGLA_LIB_DIR"
    Describe "When: the library is sourced"
      Describe "Then: [T-01-01] - is refused until the variable is set"
        It '[Error] T-LIB-LGU-01: returns 1 without _AGLA_LIB_DIR, and loads once it is set'
          When call run_load_without_lib_dir utils.lib.sh _LIB_UTILS_LOADED resolve_configs
          The line 1 of output should equal 'status=1'
          The line 2 of output should equal 'resolve_configs'
          The stderr should equal 'Error: utils.lib.sh: source init-vars.lib.sh first'
        End
      End
    End
  End
End
