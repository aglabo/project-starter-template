#!/usr/bin/env bash
# src: runners/exec/__tests__/unit/shellspec-exec.test-mode.unit.spec.sh
# @(#) : BDD unit tests for the test mode of shellspec-exec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# --- internal helpers ---
# Post-source snippet: resolve the `system` type against an empty listing
_SHX_RESOLVE_SYSTEM='get_spec_files() { :; }; resolve_spec_files system'

# @description Run shx_main with one spec on offer and report the mode the ShellSpec stub received
# @arg $1 string Shell snippet run before sourcing (the Case's own environment)
# @arg $@ Arguments of main
# @stdout shellspec_ran=<yes|no> then shellspec_skip=<value the stub saw>
shx_main_skip() {
  local __env="$1"
  shift
  _SHX_ENV="$__env" shx_main "echo ${_SHX_SPEC}" "$@" || return $?
  printf 'shellspec_skip=%s\n' "$(< "${_RGS_TMP}/shellspec.skip")"
}

# @description Print SKIP_INTEGRATION_TESTS as the script leaves it, in a subshell
# @arg $1 string Shell snippet run before sourcing (the Case's own environment)
# @arg $2 string Shell snippet run after sourcing (default: nothing)
# @stdout skip=<value>
shx_mode() {
  local __env="$1" __post="${2:-:}"
  (
    shx_clean_env "$__env"
    # A fresh bash: the mode is decided while the script loads
    # shellcheck disable=SC2016 # expanded by the child bash
    bash -c '. "$1"; eval "$2"; printf "skip=%s\n" "$SKIP_INTEGRATION_TESTS"' _ "$_EXEC_SCRIPT" "$__post"
  )
}

# --- test body ---
# @description _parse_args takes --integration out of the arguments.
Describe "T-EXE-PO: _parse_args()"
  BeforeEach 'SKIP_INTEGRATION_TESTS=1'

  Describe "Given: arguments of the runner"
    Describe "When: _parse_args is called with --integration"
      Describe "Then: [T-01-01] - consumes it and turns integration tests on"
        It '[Normal] T-EXE-PO-01: removes --integration and sets SKIP_INTEGRATION_TESTS=0'
          When call _parse_args 'unit' '--integration'
          The value "${PARSED_ARGS[*]}" should equal 'unit'
          The variable SKIP_INTEGRATION_TESTS should equal '0'
        End

        It '[Normal] T-EXE-PO-02: removes leading --integration flag'
          When call _parse_args '--integration' 'unit'
          The value "${PARSED_ARGS[*]}" should equal 'unit'
        End
      End

      Describe "Then: [T-01-02] - rejects a value"
        It '[Error] T-EXE-PO-05: reports --integration=<value> and returns 1'
          When call _parse_args 'unit' '--integration=1'
          The status should equal 1
          The stderr should equal 'Error: --integration does not take a value'
        End
      End
    End

    Describe "When: _parse_args is called without --integration"
      Describe "Then: [T-01-03] - keeps the arguments"
        It '[Normal] T-EXE-PO-03: passes --focus through unchanged'
          When call _parse_args 'unit' '--focus'
          The value "${PARSED_ARGS[*]}" should include 'unit'
          The value "${PARSED_ARGS[*]}" should include '--focus'
        End

        It '[Edge] T-EXE-PO-04: leaves PARSED_ARGS empty for no arguments'
          When call _parse_args
          The value "${#PARSED_ARGS[@]}" should equal '0'
        End
      End
    End
  End
End

# @description The test mode decided from INTEGRATION_TEST and SKIP_INTEGRATION_TESTS.
#              --integration alone is covered by T-EXE-PO-01, the system type alone by T-EXE-RSF-07.
Describe 'T-EXE-TM: test mode variables'
  BeforeEach '_rgs_setup'
  AfterEach '_rgs_teardown'

  Describe "Given: the test mode variables"
    Describe "When: nothing is set"
      Describe "Then: [T-01-01-01] - SKIP_INTEGRATION_TESTS stays at the default 1"
        It "[Normal] T-EXE-TM-01: skip=1"
          When call shx_mode ':'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and main runs a spec"
      Describe "Then: [T-01-01-02] - ShellSpec is started with SKIP_INTEGRATION_TESTS=0"
        It "[Normal] T-EXE-TM-02: the stub ShellSpec sees skip=0"
          When call shx_main_skip 'export INTEGRATION_TEST=1' unit
          The output should eq "shellspec_ran=yes
shellspec_skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=0"
      Describe "Then: [T-01-01-03] - SKIP_INTEGRATION_TESTS stays at 1"
        It "[Normal] T-EXE-TM-03: skip=1"
          When call shx_mode 'export INTEGRATION_TEST=0'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=yes"
      Describe "Then: [T-01-02-01] - SKIP_INTEGRATION_TESTS stays at 1"
        It "[Edge] T-EXE-TM-04: skip=1"
          When call shx_mode 'export INTEGRATION_TEST=yes'
          The output should eq "skip=1"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and --integration is parsed"
      Describe "Then: [T-01-03-03] - SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-EXE-TM-05: skip=0"
          When call shx_mode 'export INTEGRATION_TEST=1' '_parse_args --integration'
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 and the system test type is resolved"
      Describe "Then: [T-01-03-04] - SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-EXE-TM-06: skip=0"
          When call shx_mode 'export INTEGRATION_TEST=1' "$_SHX_RESOLVE_SYSTEM"
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: SKIP_INTEGRATION_TESTS=0 is exported"
      Describe "Then: [T-01-03-05] - the exported 0 is kept"
        It "[Normal] T-EXE-TM-07: skip=0"
          When call shx_mode 'export SKIP_INTEGRATION_TESTS=0'
          The output should eq "skip=0"
        End
      End
    End

    Describe "When: INTEGRATION_TEST=1 meets an exported SKIP_INTEGRATION_TESTS=1"
      Describe "Then: [T-01-04-01] - INTEGRATION_TEST=1 wins and SKIP_INTEGRATION_TESTS is 0"
        It "[Normal] T-EXE-TM-08: skip=0"
          When call shx_mode 'export INTEGRATION_TEST=1 SKIP_INTEGRATION_TESTS=1'
          The output should eq "skip=0"
        End
      End
    End
  End
End
