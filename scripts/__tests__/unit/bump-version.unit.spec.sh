#!/usr/bin/env bash
# src: scripts/__tests__/unit/bump-version.unit.spec.sh
# @(#) : ShellSpec unit tests for bump-version.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"

Describe 'bump-version.sh'
  Include scripts/bump-version.sh

  Describe 'T-SCR-AOB: args_options()'
    Describe 'When: Normal cases'
      It '[Normal] T-SCR-AOB-01: stores the new version'
        When call args_options "1.2.3"
        The variable _NEW_VERSION should eq "1.2.3"
        The variable _DRY_RUN should eq false
        The status should be success
      End

      It '[Normal] T-SCR-AOB-02: enables dry-run with --dry-run'
        When call args_options --dry-run "1.2.3"
        The variable _NEW_VERSION should eq "1.2.3"
        The variable _DRY_RUN should eq true
        The status should be success
      End
    End

    Describe 'When: Error cases'
      It '[Error] T-SCR-AOB-03: rejects an unknown option and shows the usage'
        When call args_options --unknown
        The error should include "Unknown option: --unknown"
        The error should include "Usage:"
        The status should eq 1
      End

      It '[Error] T-SCR-AOB-04: rejects a second positional argument'
        When call args_options "1.2.3" "4.5.6"
        The error should include "Unexpected argument: 4.5.6"
        The status should eq 1
      End

      Parameters
        "--help" "Usage:"
        "" "Usage:"
        "v1.2.3" "is not a valid semver"
      End

      It '[Error] T-SCR-AOB-05: main fails for the argument "%1"'
        When run main "$1"
        The error should include "$2"
        The status should eq 1
      End
    End
  End
End
