#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/utils.lib.unit.spec.sh
# @(#) : BDD unit tests for utils.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# utils.lib.unit.spec.sh - BDD spec for utils.lib.sh

# cspell:words TMPBASE

# --- Test infrastructure -----------------------------------------------------

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# --- Target under test -------------------------------------------------------

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/utils.lib.sh"

# --- Internal helpers --------------------------------------------------------

# Constants

# Root of the fake projects and config directories for the config path functions
_RCF_FIXTURE_ROOT="${SPEC_FIXTURE_BASE}/utils-resolve-config-file-fixture"

# Config path relative to a user config directory
_RCF_GLOBAL_RELPATH='tool/tool.yaml'

# PROJECT_ROOT. The space checks that paths are not word-split
_RCF_PROJECT="${_RCF_FIXTURE_ROOT}/my project"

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

# Functions

#
# @description Build the fake project and config directories for the config path functions,
#              and point PROJECT_ROOT, XDG_CONFIG_HOME and HOME at them.
#              mkdir -p and `: >` are idempotent, so repeated calls under `--jobs 4` are safe
# @arg none
# @return 0 when the fixture files exist
# @sideeffect Creates _RCF_FIXTURE_ROOT and its contents on disk; exports PROJECT_ROOT, XDG_CONFIG_HOME, HOME
#
_setup_config_path_fixture() {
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

#
# @description Re-read the environment variables the fixtures changed, then run resolve_configs()
# @arg $@ string Arguments passed to resolve_configs()
# @return Status of resolve_configs()
#
_run_resolve_configs() {
  init_path_environ
  resolve_configs "$@"
}

# --- Test body ---------------------------------------------------------------

#
# Utility lib shared by the runner scripts.
#
Describe 'utils.lib.sh'
  #
  # Exit code constants shared by the runner scripts
  #
  Describe 'T-LIB-EC: exit code constants'
    Describe 'When: Normal cases'
      It '[Normal] T-LIB-EC-01: EXIT_CONFIG_NOT_FOUND is 78 (EX_CONFIG)'
        The value "$EXIT_CONFIG_NOT_FOUND" should equal 78
      End
    End
  End

  #
  # Print the first existing file of the arguments, in the given order
  #
  Describe 'T-LIB-RCF: resolve_configs()'
    Before '_setup_config_path_fixture'

    Describe 'When: Normal cases'
      It '[Normal] T-LIB-RCF-01: returns the first path when it exists'
        When call _run_resolve_configs skip 'tool.yaml' 'configs/tool.yaml'
        The output should equal "${_RCF_PROJECT}/tool.yaml"
        The status should be success
      End

      It '[Normal] T-LIB-RCF-02: returns a later path when the earlier ones are absent'
        When call _run_resolve_configs skip 'none.yaml' 'configs/tool.yaml'
        The output should equal "${_RCF_PROJECT}/configs/tool.yaml"
        The status should be success
      End

      It '[Normal] T-LIB-RCF-08: expands ${XDG_CONFIG_HOME}'
        When call _run_resolve_configs skip 'none.yaml' "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
        The output should equal "${_RCF_XDG}/global-configs/${_RCF_GLOBAL_RELPATH}"
        The status should be success
      End

      It '[Normal] T-LIB-RCF-09: expands ${HOME} when XDG_CONFIG_HOME lacks the file'
        export XDG_CONFIG_HOME="${_RCF_HOME}/.config/missing"
        When call _run_resolve_configs skip "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
        The output should equal "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
        The status should be success
      End
    End

    Describe 'When: No config file'
      It '[Error] T-LIB-RCF-04: prints an empty string and returns 78 when no path exists'
        When call _run_resolve_configs skip 'none.yaml' 'none2.yaml'
        The output should equal ""
        The stderr should be blank
        The status should equal 78
      End

      It '[Error] T-LIB-RCF-07: returns 78 without a message when every path is rejected'
        When call _run_resolve_configs skip '../tool.yaml' "${_RCF_SIBLING}/tool.yaml"
        The output should equal ""
        The stderr should be blank
        The status should equal 78
      End
    End

    Describe 'When: Edge cases'
      It '[Edge] T-LIB-RCF-03: skips a directory'
        When call _run_resolve_configs skip 'configs' 'tool.yaml'
        The output should equal "${_RCF_PROJECT}/tool.yaml"
      End

      It '[Edge] T-LIB-RCF-05: returns 78 without arguments'
        When call _run_resolve_configs skip
        The output should equal ""
        The status should equal 78
      End

      It '[Edge] T-LIB-RCF-06: skips a rejected path and returns a later one'
        When call _run_resolve_configs skip "${_RCF_SIBLING}/tool.yaml" 'tool.yaml'
        The output should equal "${_RCF_PROJECT}/tool.yaml"
        The stderr should be blank
        The status should be success
      End

      It '[Edge] T-LIB-RCF-10: skips a path with an unset variable'
        unset XDG_CONFIG_HOME
        When call _run_resolve_configs skip "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
        The output should equal "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
        The stderr should be blank
        The status should be success
      End

      It '[Edge] T-LIB-RCF-11: follows the given order, not the kind of path'
        When call _run_resolve_configs skip "$_RCF_XDG_CANDIDATE" 'tool.yaml'
        The output should equal "${_RCF_XDG}/global-configs/${_RCF_GLOBAL_RELPATH}"
      End
    End
  End

  #
  # strict mode: a rejected path is an error
  #
  Describe 'T-LIB-RCS: resolve_configs strict'
    Before '_setup_config_path_fixture'

    Describe 'When: Normal cases'
      It '[Normal] T-LIB-RCS-01: returns the first existing file'
        When call _run_resolve_configs strict 'none.yaml' 'tool.yaml'
        The output should equal "${_RCF_PROJECT}/tool.yaml"
        The status should be success
      End

      It '[Normal] T-LIB-RCS-02: returns 78 without a message when no path exists'
        When call _run_resolve_configs strict 'none.yaml' 'none2.yaml'
        The output should equal ""
        The stderr should be blank
        The status should equal 78
      End
    End

    Describe 'When: Error cases'
      It '[Error] T-LIB-RCS-03: returns 1 and shows a rejected path, without trying later ones'
        When call _run_resolve_configs strict "${_RCF_SIBLING}/tool.yaml" 'tool.yaml'
        The output should equal ""
        The stderr should equal "Error: path not accessible: ${_RCF_SIBLING}/tool.yaml"
        The status should equal 1
      End

      It '[Error] T-LIB-RCS-04: returns 1 for a Japanese directory name'
        When call _run_resolve_configs strict '日本語/tool.yaml' 'tool.yaml'
        The stderr should equal 'Error: invalid path: 日本語/tool.yaml'
        The status should equal 1
      End

      It '[Error] T-LIB-RCS-05: returns 1 for an empty path'
        When call _run_resolve_configs strict '' 'tool.yaml'
        The stderr should equal 'Error: invalid path: '
        The status should equal 1
      End

      It '[Error] T-LIB-RCS-06: returns 1 for an unknown mode'
        When call _run_resolve_configs 'tool.yaml'
        The stderr should equal 'Error: invalid mode: tool.yaml'
        The status should equal 1
      End
    End

    Describe 'When: Edge cases'
      It '[Edge] T-LIB-RCS-07: skips a path with an unset variable'
        unset XDG_CONFIG_HOME
        When call _run_resolve_configs strict "$_RCF_XDG_CANDIDATE" "$_RCF_HOME_CANDIDATE"
        The output should equal "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
        The stderr should be blank
        The status should be success
      End

      It '[Edge] T-LIB-RCS-08: skips a path with a relative variable value'
        export XDG_CONFIG_HOME='relative/config'
        When call _run_resolve_configs strict "$_RCF_XDG_CANDIDATE" 'tool.yaml'
        The output should equal "${_RCF_PROJECT}/tool.yaml"
        The stderr should be blank
      End
    End
  End

  #
  # Print the missing-config message and pass the status through
  #
  Describe 'T-LIB-RCE: report_config_error()'
    It '[Error] T-LIB-RCE-01: shows the file name for 78'
      When call report_config_error 78 tool.yaml
      The stderr should equal 'Error: config file not found: tool.yaml'
      The status should equal 78
    End

    It '[Error] T-LIB-RCE-02: adds no message for another status'
      When call report_config_error 1 tool.yaml
      The stderr should be blank
      The status should equal 1
    End
  End

  #
  # The lib cannot be loaded before _AGLA_LIB_DIR is set
  #
  Describe 'T-LIB-LGU: load guard'
    # shellcheck disable=SC2016 # expanded by the child shell, not here
    _LOAD_SCRIPT='. "$1"; echo "status=$?"; _AGLA_LIB_DIR="$2"; . "$1" && declare -F resolve_configs'

    _run_load_without_lib_dir() {
      env -u _AGLA_LIB_DIR -u _LIB_UTILS_LOADED bash -c "$_LOAD_SCRIPT" _ \
        "${SHELLSPEC_PROJECT_ROOT}/runners/libs/utils.lib.sh" "${SHELLSPEC_PROJECT_ROOT}/runners/libs"
    }

    It '[Error] T-LIB-LGU-01: returns 1 without _AGLA_LIB_DIR, and loads once it is set'
      When call _run_load_without_lib_dir
      The line 1 of output should equal 'status=1'
      The line 2 of output should equal 'resolve_configs'
      The stderr should equal 'Error: utils.lib.sh: source init-vars.lib.sh first'
    End
  End
End
