#!/usr/bin/env bash
# src: runners/__tests__/unit/run-shellspec.should-use-wsl.unit.spec.sh
# @(#) : BDD unit tests for should_use_wsl() of run-shellspec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/run-shellspec.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/__tests__/shellspec_runner_helper.sh"

# --- internal helpers ---
# `uname -s` values for non-Windows shell environments (input table for T-RUN-SUW-03)
%const _SUW_OTHER_OS_NAMES: Linux Darwin

# `%const` word lists cannot hold an empty word, so a sentinel stands for the empty string
_NO_WSL_EMPTY_TOKEN='EMPTY'

# SHELLSPEC_NO_WSL values that check any value other than `1` keeps the WSL path
# (input table for T-RUN-SUW-04. `EMPTY` is the empty string represented by _NO_WSL_EMPTY_TOKEN)
%const _SUW_KEEP_WSL_FLAGS: 0 EMPTY

#
# @description Applies a value from the input table to SHELLSPEC_NO_WSL.
#              The empty string, which `%const` word lists cannot express, arrives as the sentinel `EMPTY`
# @arg $1 string Input table value, or _NO_WSL_EMPTY_TOKEN
# @return 0 always
# @sideeffect Sets SHELLSPEC_NO_WSL
#
_set_no_wsl_flag() {
  if [[ $1 == "$_NO_WSL_EMPTY_TOKEN" ]]; then
    SHELLSPEC_NO_WSL=''
  else
    SHELLSPEC_NO_WSL="$1"
  fi
}

# --- test body ---
# Pure function that decides on the WSL path from only the `uname -s` value and SHELLSPEC_NO_WSL.
# It does not call uname itself, so OS names can be fed in from a table
Describe 'T-RUN-SUW: should_use_wsl()'
  Describe 'Given: a Windows host name'
    Describe 'When: SHELLSPEC_NO_WSL is unset'
      Describe 'Then: [T-01-01] - it decides to use WSL'
        It '[Normal] T-RUN-SUW-01: decides to use WSL on a Windows host with SHELLSPEC_NO_WSL unset'
          unset SHELLSPEC_NO_WSL
          When call should_use_wsl "$_WINDOWS_OS_NAME"
          The status should be success
        End
      End
    End

    Describe 'When: SHELLSPEC_NO_WSL is set'
      Describe 'Then: [T-01-01] - `1` disables WSL'
        It '[Error] T-RUN-SUW-02: does not use WSL even on a Windows host when SHELLSPEC_NO_WSL=1'
          # shellcheck disable=SC2034 # read by should_use_wsl()
          SHELLSPEC_NO_WSL=1
          When call should_use_wsl "$_WINDOWS_OS_NAME"
          The status should be failure
        End
      End

      Describe 'Then: [T-01-02] - any other value keeps the WSL path'
        # shellcheck disable=SC2086 # split the %const table into one case per word
        Parameters:value $_SUW_KEEP_WSL_FLAGS

        It "[Edge] T-RUN-SUW-04: does not disable the WSL path when SHELLSPEC_NO_WSL is $1"
          _set_no_wsl_flag "$1"
          When call should_use_wsl "$_WINDOWS_OS_NAME"
          The status should be success
        End
      End
    End
  End

  Describe 'Given: a non-Windows host name'
    Describe 'When: SHELLSPEC_NO_WSL is unset'
      Describe 'Then: [T-01-01] - it does not use WSL'
        # shellcheck disable=SC2086 # split the %const table into one case per word
        Parameters:value $_SUW_OTHER_OS_NAMES

        It "[Error] T-RUN-SUW-03: does not use WSL for OS name $1"
          unset SHELLSPEC_NO_WSL
          When call should_use_wsl "$1"
          The status should be failure
        End
      End
    End
  End
End
