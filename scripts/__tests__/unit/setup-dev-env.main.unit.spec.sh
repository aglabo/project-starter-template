#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.main.unit.spec.sh
# @(#) : BDD unit tests for main() of setup-dev-env.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/setup_dev_env_helper.sh"
# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/setup-dev-env.sh"

Describe "T-SDE-MN: main"
  BeforeEach '_clear_ci'

  # Each stub prints its arguments, and fails when its step name is _FAILING_STEP
  _step() { echo "$*"; [[ " $* " != *" ${_FAILING_STEP:-none} "* ]]; }
  setup_lefthook() { _step lefthook "$@"; }
  setup_shellspec() { _step shellspec "$@"; }
  setup_agla_tool() { _step tool "$@"; }

  # Prints the output expected when every step ran with the shellspec directory $1
  _all_steps() {
    printf '%s\n' "Local development environment detected." lefthook "shellspec $1" \
      "tool agla-dev-tools" "tool agla-doc-tools"
  }

  Describe "Given: the setup steps are stubbed"
    Describe "When: main is called"
      Describe "Then: [T-07-01] - runs every step with the chosen directory"
        It "[Normal] T-SDE-MN-01: no argument uses the default directory"
          When call main
          The status should be success
          The output should eq "$(_all_steps .tools/shellspec)"
        End

        It "[Edge] T-SDE-MN-02: an empty argument uses the default directory"
          When call main ""
          The status should be success
          The output should eq "$(_all_steps .tools/shellspec)"
        End

        It "[Normal] T-SDE-MN-06: a directory argument is passed to setup_shellspec"
          When call main tools/spec
          The status should be success
          The output should eq "$(_all_steps tools/spec)"
        End
      End

      Describe "Then: [T-07-03] - returns 1 after every step ran"
        Parameters
          "01" lefthook
          "02" shellspec
          "03" agla-dev-tools
          "04" agla-doc-tools
        End

        It "[Error] T-SDE-MN-03-$1: $2 fails"
          _FAILING_STEP="$2"
          When call main
          The status should be failure
          The output should eq "$(_all_steps .tools/shellspec)"
        End
      End

      Describe "Then: [T-07-02] - skips every step"
        It "[Normal] T-SDE-MN-04: in CI"
          _in_ci() { CI=1 main; }
          When call _in_ci
          The status should be success
          The output should eq "CI environment detected. Skipping dev tools install."
        End

        It "[Normal] T-SDE-MN-05: -h shows the usage"
          When call main -h
          The status should be success
          The output should start with "Usage:"
        End
      End
    End
  End
End
