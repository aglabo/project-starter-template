#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.main.unit.spec.sh
# @(#) : BDD unit tests for the main block of prepare-commit-msg.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/prepare_commit_msg_helper.sh"
# Sourcing skips the main block (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/prepare-commit-msg.sh"

Describe "T-PCM-MN: main block"
  BeforeEach '_setup_msg'
  AfterEach '_teardown_msg'

  _SCRIPT="${SHELLSPEC_PROJECT_ROOT}/scripts/prepare-commit-msg.sh"

  Describe "Given: the script is run as a command"
    Describe "When: no generation is needed"
      Describe "Then: [T-07-01] - exits 0 without calling the AI"
        It "[Normal] T-PCM-MN-01: -h shows the usage"
          When run command bash "$_SCRIPT" -h
          The status should be success
          The output should start with "Usage:"
        End

        It "[Normal] T-PCM-MN-02: an existing message is kept"
          echo "fix: a" >"$_MSG"
          When run command bash "$_SCRIPT" "$_MSG" message
          The status should be success
          The stderr should include "Skipping generation"
          The contents of file "$_MSG" should eq "fix: a"
        End
      End
    End
  End
End
