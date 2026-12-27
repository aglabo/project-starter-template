#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.output-commit-message.unit.spec.sh
# @(#) : BDD unit tests for output_commit_message() of prepare-commit-msg.sh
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

Describe "T-PCM-OC: output_commit_message"
  BeforeEach '_setup_msg'
  AfterEach '_teardown_msg'

  _write_and_cat() {
    OUTPUT_FILE="$_MSG"
    output_commit_message "$1" && cat "$_MSG"
  }

  Describe "Given: a message"
    Describe "When: output_commit_message is called"
      Describe "Then: [T-06-01] - writes it to the chosen destination"
        It "[Normal] T-PCM-OC-01: an empty OUTPUT_FILE prints to stdout"
          When call output_commit_message "fix: a"
          The output should eq "fix: a"
        End

        It "[Edge] T-PCM-OC-02: an existing file is replaced"
          echo "old" >"$_MSG"
          When call _write_and_cat "  fix: a"
          The output should eq "  fix: a"
          The stderr should eq "[OK] Commit message written to $_MSG"
        End
      End
    End
  End
End
