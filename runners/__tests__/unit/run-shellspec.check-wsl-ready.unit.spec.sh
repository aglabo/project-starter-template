#!/usr/bin/env bash
# src: runners/__tests__/unit/run-shellspec.check-wsl-ready.unit.spec.sh
# @(#) : BDD unit tests for check_wsl_ready() of run-shellspec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/run-shellspec.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/__tests__/shellspec_runner_helper.sh"

# --- internal helpers ---
# Missing commands reported by find_missing_wsl_commands(), one per line (input of T-RUN-CWR-04)
_MISSING_COMMANDS_LINES=$'jq\nrg'

# Expected check_wsl_ready() output for _MISSING_COMMANDS_LINES: the names joined by spaces
_MISSING_COMMANDS_JOINED='jq rg'

# --- test body ---
# Checks that WSL can run ShellSpec. It only reports the result through its exit code
# (and the missing names on stdout); writing the message is main()'s job
Describe 'T-RUN-CWR: check_wsl_ready()'
  After '_teardown_route_stubs'

  Describe 'Given: wsl.exe can be invoked'
    Describe 'When: no command is missing'
      Describe 'Then: [T-01-01] - it succeeds silently'
        It '[Normal] T-RUN-CWR-01: succeeds silently when wsl.exe is callable and no command is missing'
          _setup_route_stubs "$_WSL_AVAILABLE"
          When call check_wsl_ready
          The output should be blank
          The stderr should be blank
          The status should be success
        End
      End
    End

    Describe 'When: commands are missing'
      Describe 'Then: [T-01-01] - it returns 2 and prints their names'
        It '[Error] T-RUN-CWR-03: returns 2 and prints the missing command without writing to stderr'
          _setup_missing_commands_stubs "$_WSL_AVAILABLE"
          When call check_wsl_ready
          The output should equal "$_MISSING_COMMAND"
          The stderr should be blank
          The status should equal 2
        End

        It '[Edge] T-RUN-CWR-04: joins several missing commands with spaces'
          _setup_missing_commands_stubs "$_WSL_AVAILABLE" "$_LOCAL_OS_NAME" "$_MISSING_COMMANDS_LINES"
          When call check_wsl_ready
          The output should equal "$_MISSING_COMMANDS_JOINED"
          The status should equal 2
        End
      End
    End
  End

  Describe 'Given: wsl.exe cannot be invoked'
    Describe 'When: check_wsl_ready is called'
      Describe 'Then: [T-01-01] - it returns 1 silently'
        It '[Error] T-RUN-CWR-02: returns 1 without writing to stderr when wsl.exe cannot be invoked'
          _setup_route_stubs "$_WSL_MISSING"
          When call check_wsl_ready
          The output should be blank
          The stderr should be blank
          The status should equal 1
        End
      End
    End
  End
End
