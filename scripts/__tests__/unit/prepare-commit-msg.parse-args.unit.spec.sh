#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.parse-args.unit.spec.sh
# @(#) : BDD unit tests for _parse_args() of prepare-commit-msg.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips the main block (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/prepare-commit-msg.sh"

# Sets OUTPUT_FILE / AI_MODEL from the command-line arguments
Describe "T-PCM-PA: _parse_args"
  Describe "Given: the script is sourced with default settings"
    Describe "When: _parse_args is called with arguments"
      Describe "Then: [T-01-01] - sets the configuration and returns 0"
        It "[Normal] T-PCM-PA-01: --output FILE sets OUTPUT_FILE"
          When call _parse_args --output msg.txt
          The status should be success
          The variable OUTPUT_FILE should eq "msg.txt"
        End

        It "[Normal] T-PCM-PA-02: -o FILE sets OUTPUT_FILE"
          When call _parse_args -o msg.txt
          The status should be success
          The variable OUTPUT_FILE should eq "msg.txt"
        End

        It "[Normal] T-PCM-PA-03: --model MODEL sets AI_MODEL"
          When call _parse_args --model claude-sonnet-4-5
          The status should be success
          The variable AI_MODEL should eq "claude-sonnet-4-5"
        End

        It "[Normal] T-PCM-PA-04: git hook message file argument sets OUTPUT_FILE"
          When call _parse_args .git/COMMIT_EDITMSG message
          The status should be success
          The variable OUTPUT_FILE should eq ".git/COMMIT_EDITMSG"
        End

        It "[Edge] T-PCM-PA-07: no argument keeps the defaults"
          When call _parse_args
          The status should be success
          The variable OUTPUT_FILE should eq ""
          The variable AI_MODEL should eq "${DEFAULT_AI_MODEL}"
        End

        It "[Edge] T-PCM-PA-08: the --name=value form is accepted"
          When call _parse_args --output=msg.txt --model=haiku
          The status should be success
          The variable OUTPUT_FILE should eq "msg.txt"
          The variable AI_MODEL should eq "haiku"
        End

        It "[Edge] T-PCM-PA-09: arguments after the git hook ones are ignored"
          When call _parse_args COMMIT_EDITMSG message abc123 extra
          The status should be success
          The variable OUTPUT_FILE should eq "COMMIT_EDITMSG"
        End
      End

      Describe "Then: [T-01-02] - --output takes priority over the git hook argument"
        It "[Edge] T-PCM-PA-05: hook file and --output -> OUTPUT_FILE is the --output value"
          When call _parse_args .git/COMMIT_EDITMSG --output out.txt
          The status should be success
          The variable OUTPUT_FILE should eq "out.txt"
        End
      End

      Describe "Then: [T-02-01] - reports the parse error and returns 1"
        It "[Error] T-PCM-PA-06: unknown option -> Unknown option"
          When call _parse_args -x
          The status should be failure
          The stderr should eq "Error: Unknown option: -x"
        End

        It "[Error] T-PCM-PA-10: --model without a value"
          When call _parse_args --model
          The status should be failure
          The stderr should include "--model requires a value"
        End
      End
    End
  End
End
