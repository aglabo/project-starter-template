#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.has-existing-message.unit.spec.sh
# @(#) : BDD unit tests for has_existing_message() of prepare-commit-msg.sh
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

# @description Run has_existing_message() against a file holding $1
# @arg $1 string File content (printf format)
_has_message() {
  # shellcheck disable=SC2059
  printf "$1" >"$_MSG"
  has_existing_message "$_MSG"
}

Describe "T-PCM-HM: has_existing_message"
  BeforeEach '_setup_msg'
  AfterEach '_teardown_msg'

  Describe "Given: a message file"
    Describe "When: it holds no message"
      Describe "Then: [T-03-01] - returns 1"
        Parameters
          "01" "empty file" ''
          "02" "blank lines" '\n\n'
          "03" "spaces and tabs" '  \t \n'
          "04" "CRLF blank lines" '\r\n\r\n'
          "05" "comments" '# a\n  # b\n'
        End

        It "[Edge] T-PCM-HM-01-$1: $2"
          When call _has_message "$3"
          The status should be failure
        End
      End
    End

    Describe "When: it holds a message"
      Describe "Then: [T-03-02] - returns 0"
        Parameters
          "01" "one line" 'fix: a\n'
          "02" "no trailing newline" 'fix: a'
          "03" "leading spaces" '   fix: a\n'
          "04" "after comments" '# c\nfix: a\n'
        End

        It "[Normal] T-PCM-HM-02-$1: $2"
          When call _has_message "$3"
          The status should be success
        End
      End
    End

    Describe "When: the file does not exist"
      Describe "Then: [T-03-03] - returns 1"
        It "[Error] T-PCM-HM-03: a missing file"
          When call has_existing_message "${_DIR}/none"
          The status should be failure
        End
      End
    End

    Describe "When: it has the scissors line of git commit -v"
      # Git's exact scissors line; everything from it on is not part of the message
      _CUT='# ------------------------ >8 ------------------------'
      _BARE='------------------------ >8 ------------------------'
      _DIFF='diff --git a/x b/x\n+added\n'
      _DIFF_CRLF='diff --git a/x b/x\r\n+added\r\n'

      Describe "Then: [T-01-01] - returns 1 when only comments are above the line, else 0"
        Parameters
          "01" "Normal" "diff lines below the line are ignored" "# c\n${_CUT}\n${_DIFF}" 1
          "02" "Normal" "the message above the line is kept" "fix: a\n${_CUT}\n${_DIFF}" 0
          "03" "Normal" "the message after blank lines is kept" "\n\nfix: a\n${_CUT}\n${_DIFF}" 0
          "04" "Edge" "diff-like text without the line is a message" "${_DIFF}" 0
          "05" "Edge" "the line alone" "${_CUT}\n" 1
          "06" "Edge" "the line as the first line, then a diff" "${_CUT}\n${_DIFF}" 1
          "07" "Edge" "the line as the last line without a newline" "# c\n${_CUT}" 1
          "08" "Edge" "fewer dashes is not the line" "# c\n# ---- >8 ----\nfix: a\n" 0
          "09" "Edge" "no '# ' prefix is not the line" "# c\n${_BARE}\n${_DIFF}" 0
          "10" "Edge" "CRLF line endings" "# c\r\n${_CUT}\r\n${_DIFF_CRLF}" 1
        End

        It "[$2] T-PCM-HM-04-$1: $3"
          When call _has_message "$4"
          The status should eq "$5"
        End
      End
    End
  End
End
