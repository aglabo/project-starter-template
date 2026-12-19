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

# Root of the fake directories. Placed in the temp area ShellSpec removes when the run ends
_RC_FIXTURE_ROOT="${SPEC_FIXTURE_BASE}/utils-resolve-config-fixture"

# Existing XDG_CONFIG_HOME holding global-configs (input of T-LIB-RC-01)
_RC_XDG_DIR="${_RC_FIXTURE_ROOT}/xdg"

# global-configs under _RC_XDG_DIR (expected value of T-LIB-RC-01)
_RC_XDG_GLOBAL_DIR="${_RC_XDG_DIR}/global-configs"

# Existing XDG_CONFIG_HOME without global-configs (input of T-LIB-RC-06)
_RC_XDG_WITHOUT_GLOBAL="${_RC_FIXTURE_ROOT}/xdg-without-global"

# HOME with `.config/global-configs` (input of T-LIB-RC-02/03/05/06)
_RC_HOME_WITH_CONFIG="${_RC_FIXTURE_ROOT}/home-with-config"

# `.config/global-configs` under _RC_HOME_WITH_CONFIG (expected value of T-LIB-RC-02/03/05/06)
_RC_HOME_CONFIG_DIR="${_RC_HOME_WITH_CONFIG}/.config/global-configs"

# HOME without `.config` (input of T-LIB-RC-04)
_RC_HOME_WITHOUT_CONFIG="${_RC_FIXTURE_ROOT}/home-without-config"

# Nonexistent XDG_CONFIG_HOME (input of T-LIB-RC-03/04)
_RC_MISSING_DIR="${_RC_FIXTURE_ROOT}/missing"

# Root of the fake projects and config directories for the config path functions
_RCF_FIXTURE_ROOT="${SPEC_FIXTURE_BASE}/utils-resolve-config-file-fixture"

# Config path relative to the global config directory (first argument of require_config_file)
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

# Functions

#
# @description Build the fake directories for resolve_global_configdir().
#              mkdir -p is idempotent, so repeated calls under `--jobs 4` are safe
# @arg none
# @return 0 when the fixture directories exist
# @sideeffect Creates _RC_FIXTURE_ROOT and its contents on disk
#
_setup_resolve_global_configdir_fixture() {
  mkdir -p "$_RC_XDG_GLOBAL_DIR" "$_RC_XDG_WITHOUT_GLOBAL" "$_RC_HOME_CONFIG_DIR" "$_RC_HOME_WITHOUT_CONFIG"
}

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
  # Resolve the user-shared global-configs directory. Prefers XDG_CONFIG_HOME/global-configs,
  # falls back to ${HOME}/.config/global-configs, and fails with no output if neither exists
  #
  Describe 'T-LIB-RC: resolve_global_configdir()'
    Before '_setup_resolve_global_configdir_fixture'

    Describe 'When: Normal cases'
      It '[Normal] T-LIB-RC-01: returns global-configs under an existing XDG_CONFIG_HOME'
        export XDG_CONFIG_HOME="$_RC_XDG_DIR"
        export HOME="$_RC_HOME_WITH_CONFIG"
        When call resolve_global_configdir
        The output should equal "$_RC_XDG_GLOBAL_DIR"
        The status should be success
      End

      It '[Normal] T-LIB-RC-02: returns .config/global-configs under HOME when XDG_CONFIG_HOME is unset'
        unset XDG_CONFIG_HOME
        export HOME="$_RC_HOME_WITH_CONFIG"
        When call resolve_global_configdir
        The output should equal "$_RC_HOME_CONFIG_DIR"
        The status should be success
      End
    End

    Describe 'When: Error cases'
      It '[Error] T-LIB-RC-03: falls back to .config/global-configs under HOME when XDG_CONFIG_HOME does not exist'
        export XDG_CONFIG_HOME="$_RC_MISSING_DIR"
        export HOME="$_RC_HOME_WITH_CONFIG"
        When call resolve_global_configdir
        The output should equal "$_RC_HOME_CONFIG_DIR"
        The status should be success
      End

      It '[Error] T-LIB-RC-04: prints nothing and fails when neither directory exists'
        export XDG_CONFIG_HOME="$_RC_MISSING_DIR"
        export HOME="$_RC_HOME_WITHOUT_CONFIG"
        When call resolve_global_configdir
        The output should equal ""
        The status should be failure
      End
    End

    Describe 'When: Edge cases'
      It '[Edge] T-LIB-RC-05: treats an empty XDG_CONFIG_HOME as unset'
        export XDG_CONFIG_HOME=''
        export HOME="$_RC_HOME_WITH_CONFIG"
        When call resolve_global_configdir
        The output should equal "$_RC_HOME_CONFIG_DIR"
        The status should be success
      End

      It '[Edge] T-LIB-RC-06: falls back to HOME when XDG_CONFIG_HOME exists without global-configs'
        export XDG_CONFIG_HOME="$_RC_XDG_WITHOUT_GLOBAL"
        export HOME="$_RC_HOME_WITH_CONFIG"
        When call resolve_global_configdir
        The output should equal "$_RC_HOME_CONFIG_DIR"
        The status should be success
      End
    End
  End

  #
  # Print the first existing file of the arguments. A rejected path is skipped
  #
  Describe 'T-LIB-RCF: resolve_config_file()'
    Before '_setup_config_path_fixture'

    It '[Normal] T-LIB-RCF-01: returns the first path when it exists'
      When call resolve_config_file 'tool.yaml' 'configs/tool.yaml'
      The output should equal "${_RCF_PROJECT}/tool.yaml"
      The status should be success
    End

    It '[Normal] T-LIB-RCF-02: returns a later path when the earlier ones are absent'
      When call resolve_config_file 'none.yaml' 'configs/tool.yaml'
      The output should equal "${_RCF_PROJECT}/configs/tool.yaml"
      The status should be success
    End

    It '[Edge] T-LIB-RCF-03: skips a directory'
      When call resolve_config_file 'configs' 'tool.yaml'
      The output should equal "${_RCF_PROJECT}/tool.yaml"
    End

    It '[Error] T-LIB-RCF-04: prints nothing and returns 1 when no path exists'
      When call resolve_config_file 'none.yaml' 'none2.yaml'
      The output should equal ""
      The status should equal 1
    End

    It '[Edge] T-LIB-RCF-05: returns 1 without arguments'
      When call resolve_config_file
      The status should equal 1
    End

    It '[Edge] T-LIB-RCF-06: skips a rejected path and returns a later one without a message'
      When call resolve_config_file '../my project-sibling/tool.yaml' "${_RCF_SIBLING}/tool.yaml" 'tool.yaml'
      The output should equal "${_RCF_PROJECT}/tool.yaml"
      The stderr should be blank
      The status should be success
    End

    It '[Error] T-LIB-RCF-07: returns 1 and reports every rejected path when nothing is found'
      When call resolve_config_file '../tool.yaml' "${_RCF_SIBLING}/tool.yaml" 'none.yaml'
      The output should equal ""
      The line 1 of stderr should equal "Error: path not accessible: ../tool.yaml"
      The line 2 of stderr should equal "Error: path not accessible: ${_RCF_SIBLING}/tool.yaml"
      The lines of stderr should equal 2
      The status should equal 1
    End
  End

  #
  # Resolve a config file for a runner: local paths first, then the global config directories
  #
  Describe 'T-LIB-RQ: require_config_file()'
    Before '_setup_config_path_fixture'

    Describe 'When: Normal cases'
      It '[Normal] T-LIB-RQ-01: prints the local config even when the global config exists'
        When call require_config_file "$_RCF_GLOBAL_RELPATH" 'configs/tool.yaml'
        The output should equal "${_RCF_PROJECT}/configs/tool.yaml"
        The stderr should be blank
        The status should be success
      End

      It '[Normal] T-LIB-RQ-02: prints the global config under XDG_CONFIG_HOME when the local config is absent'
        When call require_config_file "$_RCF_GLOBAL_RELPATH" 'none.yaml'
        The output should equal "${_RCF_XDG}/global-configs/${_RCF_GLOBAL_RELPATH}"
        The status should be success
      End

      It '[Edge] T-LIB-RQ-03: falls back to the global config under HOME when XDG_CONFIG_HOME lacks the file'
        export XDG_CONFIG_HOME="${_RCF_HOME}/.config/missing"
        When call require_config_file "$_RCF_GLOBAL_RELPATH" 'none.yaml'
        The output should equal "${_RCF_HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
        The status should be success
      End
    End

    Describe 'When: Rejected candidates'
      It '[Edge] T-LIB-RQ-06: falls back to the global config when the local path is rejected'
        When call require_config_file "$_RCF_GLOBAL_RELPATH" "${_RCF_SIBLING}/tool.yaml"
        The output should equal "${_RCF_XDG}/global-configs/${_RCF_GLOBAL_RELPATH}"
        The stderr should be blank
        The status should be success
      End
    End

    Describe 'When: Error cases'
      It '[Error] T-LIB-RQ-04: returns 78 and lists every candidate when none exists'
        export XDG_CONFIG_HOME="${_RCF_HOME_WITHOUT_CONFIG}/.config/missing"
        export HOME="$_RCF_HOME_WITHOUT_CONFIG"
        When call require_config_file "$_RCF_GLOBAL_RELPATH" 'none.yaml'
        The output should equal ""
        The stderr should equal "Error: config file not found: ${_RCF_PROJECT}/none.yaml, ${XDG_CONFIG_HOME}/global-configs/${_RCF_GLOBAL_RELPATH}, ${HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
        The status should equal 78
      End

      It '[Error] T-LIB-RQ-05: returns 78 with the rejection and the candidates when nothing is usable'
        export XDG_CONFIG_HOME="${_RCF_HOME_WITHOUT_CONFIG}/.config/missing"
        export HOME="$_RCF_HOME_WITHOUT_CONFIG"
        When call require_config_file "$_RCF_GLOBAL_RELPATH" "${_RCF_SIBLING}/tool.yaml"
        The output should equal ""
        The line 1 of stderr should equal "Error: path not accessible: ${_RCF_SIBLING}/tool.yaml"
        The line 2 of stderr should equal "Error: config file not found: ${_RCF_SIBLING}/tool.yaml, ${XDG_CONFIG_HOME}/global-configs/${_RCF_GLOBAL_RELPATH}, ${HOME}/.config/global-configs/${_RCF_GLOBAL_RELPATH}"
        The status should equal 78
      End
    End
  End

  #
  # The lib cannot be loaded before _AGLA_LIB_DIR is set
  #
  Describe 'T-LIB-LGU: load guard'
    # shellcheck disable=SC2016 # expanded by the child shell, not here
    _LOAD_SCRIPT='. "$1"; echo "status=$?"; _AGLA_LIB_DIR="$2"; . "$1" && declare -F require_config_file'

    _run_load_without_lib_dir() {
      env -u _AGLA_LIB_DIR -u _LIB_UTILS_LOADED bash -c "$_LOAD_SCRIPT" _ \
        "${SHELLSPEC_PROJECT_ROOT}/runners/libs/utils.lib.sh" "${SHELLSPEC_PROJECT_ROOT}/runners/libs"
    }

    It '[Error] T-LIB-LGU-01: returns 1 without _AGLA_LIB_DIR, and loads once it is set'
      When call _run_load_without_lib_dir
      The line 1 of output should equal 'status=1'
      The line 2 of output should equal 'require_config_file'
      The stderr should equal 'Error: utils.lib.sh: source init-vars.lib.sh first'
    End
  End
End
