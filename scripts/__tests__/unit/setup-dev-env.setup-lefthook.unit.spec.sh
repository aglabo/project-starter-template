#!/usr/bin/env bash
# src: scripts/__tests__/unit/setup-dev-env.setup-lefthook.unit.spec.sh
# @(#) : BDD unit tests for setup_lefthook() of setup-dev-env.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips main (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/setup-dev-env.sh"

Describe "T-SDE-LH: setup_lefthook"
  Describe "Given: lefthook is not on PATH"
    is_lefthook_available() { return 1; }

    Describe "When: setup_lefthook is called"
      Describe "Then: [T-04-01] - returns 1 with a hint"
        It "[Error] T-SDE-LH-01: reports that lefthook is not found"
          When call setup_lefthook
          The status should be failure
          The stderr should include "lefthook not found"
        End
      End
    End
  End

  Describe "Given: lefthook is on PATH"
    Describe "When: setup_lefthook is called"
      Describe "Then: [T-04-02] - installs the hooks only when needed"
        It "[Normal] T-SDE-LH-02: installed hooks are left as they are"
          lefthook() { [[ $1 == check-install ]]; }
          When call setup_lefthook
          The status should be success
          The output should eq "lefthook hooks are already installed."
        End

        It "[Normal] T-SDE-LH-03: missing hooks are installed"
          lefthook() { [[ $1 == install ]]; }
          When call setup_lefthook
          The status should be success
          The output should include "installed successfully"
        End

        It "[Error] T-SDE-LH-04: a failed install returns 1"
          lefthook() { return 1; }
          When call setup_lefthook
          The status should be failure
          The output should include "Installing"
          The stderr should include "lefthook install failed"
        End
      End
    End
  End
End
