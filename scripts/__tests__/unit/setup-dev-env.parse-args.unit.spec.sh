#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.parse-args.unit.spec.sh
# @(#) : BDD unit tests for _parse_args() of setup-dev-env.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/setup-dev-env.sh"

Describe "T-SDE-PA: _parse_args"
  Describe "Given: the script is sourced"
    Describe "When: _parse_args is called with arguments"
      Describe "Then: [T-01-01] - sets the options and returns 0"
        It "[Normal] T-SDE-PA-01: a directory argument sets OPTIONS[SHELLSPEC_DIR]"
          shellspec_dir() { _parse_args "$@" && echo "${OPTIONS[SHELLSPEC_DIR]}"; }
          When call shellspec_dir tools/spec
          The status should be success
          The output should eq "tools/spec"
        End

        It "[Edge] T-SDE-PA-05: no argument leaves OPTIONS[SHELLSPEC_DIR] empty"
          shellspec_dir() { _parse_args "$@" && echo "[${OPTIONS[SHELLSPEC_DIR]}]"; }
          When call shellspec_dir
          The status should be success
          The output should eq "[]"
        End

        It "[Edge] T-SDE-PA-04: extra arguments are ignored"
          shellspec_dir() { _parse_args "$@" && echo "${OPTIONS[SHELLSPEC_DIR]}"; }
          When call shellspec_dir tools/spec extra
          The status should be success
          The output should eq "tools/spec"
        End

        It "[Normal] T-SDE-PA-02: -h sets OPTIONS[SHOW_HELP]"
          show_help() { _parse_args "$@" && echo "${OPTIONS[SHOW_HELP]}"; }
          When call show_help -h
          The status should be success
          The output should eq "true"
        End
      End

      Describe "Then: [T-02-01] - reports the parse error and returns 1"
        It "[Error] T-SDE-PA-03: unknown option -> Unknown option"
          When call _parse_args -x
          The status should be failure
          The stderr should eq "Error: Unknown option: -x"
        End
      End
    End
  End
End
