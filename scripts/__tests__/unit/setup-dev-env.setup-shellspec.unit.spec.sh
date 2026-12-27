#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.setup-shellspec.unit.spec.sh
# @(#) : BDD unit tests for setup_shellspec() of setup-dev-env.sh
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

Describe "T-SDE-SS: setup_shellspec"
  BeforeEach '_setup_tools'
  AfterEach '_teardown_tools'

  Describe "Given: a target directory"
    Describe "When: setup_shellspec is called"
      Describe "Then: [T-05-01] - clones only when shellspec is absent"
        It "[Normal] T-SDE-SS-01: an existing shellspec is not cloned again"
          git() { echo "unexpected clone" >&2; return 1; }
          : >"${_TOOLS}/shellspec"
          When call setup_shellspec "$_TOOLS"
          The status should be success
          The output should eq "shellspec is already installed in $_TOOLS"
        End

        It "[Edge] T-SDE-SS-02: a path with spaces is passed to git unchanged"
          git() { echo "git:${*: -1}"; }
          When call setup_shellspec "${_TOOLS}/a b"
          The status should be success
          The output should include "installed successfully to ${_TOOLS}/a b"
        End

        It "[Error] T-SDE-SS-03: a failed clone over an existing directory gives a hint"
          git() { return 1; }
          When call setup_shellspec "$_TOOLS"
          The status should be failure
          The output should include "Installing"
          The stderr should include "already exists but is incomplete"
        End
      End
    End
  End
End
