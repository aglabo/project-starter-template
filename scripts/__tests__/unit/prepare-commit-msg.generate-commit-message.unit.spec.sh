#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.generate-commit-message.unit.spec.sh
# @(#) : BDD unit tests for generate_commit_message() of prepare-commit-msg.sh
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

Describe "T-PCM-GC: generate_commit_message"
  make_context_block() { echo "context"; }
  # Stands in for the AI CLI: ignores the prompt and prints _REPLY
  claude() {
    cat >/dev/null
    printf '%s\n' "$_REPLY"
  }

  _generate_with() {
    _REPLY="$1"
    generate_commit_message
  }

  _NL=$'\n'

  Describe "Given: a reply in a supported format"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-01] - prints the message only"
        It "[Normal] T-PCM-GC-01: header and footer markers"
          When call _generate_with "note${_NL}=== commit header ===${_NL}fix: a${_NL}${_NL}body${_NL}=== commit footer ===${_NL}tail"
          The output should eq "fix: a${_NL}${_NL}body"
        End

        It "[Edge] T-PCM-GC-02: backtick-wrapped markers"
          When call _generate_with "\`=== commit header ===\`${_NL}fix: a${_NL}\`=== commit footer ===\`"
          The output should eq "fix: a"
        End

        It "[Normal] T-PCM-GC-03: a text code block"
          When call _generate_with "\`\`\`text${_NL}fix: a${_NL}\`\`\`"
          The output should eq "fix: a"
        End

        It "[Edge] T-PCM-GC-04: markers inside an echoed diff are skipped"
          When call _generate_with "=== commit header ===${_NL}old${_NL}=== commit footer ===${_NL}===== END DIFF =====${_NL}=== commit header ===${_NL}new${_NL}=== commit footer ==="
          The output should eq "new"
        End

        It "[Edge] T-PCM-GC-05: a test message argument is returned as it is"
          When call generate_commit_message "  fix: a  "
          The output should eq "  fix: a  "
        End

        It "[Normal] T-PCM-GC-11: a code block without a language tag"
          When call _generate_with "\`\`\`${_NL}fix: a${_NL}\`\`\`"
          The output should eq "fix: a"
        End

        It "[Edge] T-PCM-GC-12: text after the closing fence is ignored"
          When call _generate_with "\`\`\`text${_NL}fix: a${_NL}\`\`\`${_NL}tail"
          The output should eq "fix: a"
        End
      End
    End
  End

  Describe "Given: an AI command that records what it receives"
    BeforeEach '_setup_msg'
    AfterEach '_teardown_msg'

    claude() {
      cat >"${_DIR}/prompt"
      printf '%s\n' "$@" >"${_DIR}/args"
      printf '%s\n' "=== commit header ===" "fix: a" "=== commit footer ==="
    }

    # Generates a message with the model $1, then prints the recorded file $2
    _received() {
      AI_MODEL="$1"
      generate_commit_message >/dev/null && cat "${_DIR}/$2"
    }

    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-07] - passes the prompt and the model to the AI command"
        It "[Normal] T-PCM-GC-14: the prompt holds the agent template, then the context"
          When call _received sonnet prompt
          The line 1 of output should eq "$(head -n1 .claude/agents/commit-message-generator.md)"
          The output should end with "context"
        End

        It "[Normal] T-PCM-GC-15: the command ends with the selected model"
          When call _received sonnet args
          The output should end with "--model${_NL}sonnet"
        End
      End
    End
  End

  Describe "Given: a working directory with the agent template"
    BeforeEach '_setup_msg'
    AfterEach '_teardown_msg'

    claude() {
      cat >"${_DIR}/prompt"
      : >"${_DIR}/ai-called"
      printf '%s\n' "=== commit header ===" "fix: a" "=== commit footer ==="
    }

    # Runs generate_commit_message with the mktemp dir as cwd (the template path is cwd-relative)
    _generate_in_dir() {
      (cd "$_DIR" && OUTPUT_FILE="${_DIR}/out" && generate_commit_message)
    }

    _write_template() {
      mkdir -p "${_DIR}/.claude/agents"
      printf '%s\n' "$1" >"${_DIR}/${AGENT_TEMPLATE_PATH}"
    }

    Describe "When: the template is readable"
      Describe "Then: [T-05-08] - the AI is called with the template"
        It "[Normal] T-PCM-GC-16: the message is printed and the prompt starts with the template"
          _write_template "tpl"
          When call _generate_in_dir
          The status should be success
          The output should eq "fix: a"
          The path "${_DIR}/ai-called" should be exist
          The contents of file "${_DIR}/prompt" should start with "tpl"
        End
      End
    End

    Describe "When: the template does not exist"
      Describe "Then: [T-05-09] - returns 1 before the AI is called"
        It "[Error] T-PCM-GC-17: a missing template file"
          printf 'keep\n' >"${_DIR}/out"
          When call _generate_in_dir
          The status should be failure
          The output should eq ""
          The stderr should include "Error:"
          The stderr should include "${AGENT_TEMPLATE_PATH}"
          The path "${_DIR}/ai-called" should not be exist
          The contents of file "${_DIR}/out" should eq "keep"
        End
      End
    End

    Describe "When: the template path is a directory"
      Describe "Then: [T-05-10] - returns 1 before the AI is called"
        It "[Edge] T-PCM-GC-18: a directory instead of the template file"
          mkdir -p "${_DIR}/${AGENT_TEMPLATE_PATH}"
          When call _generate_in_dir
          The status should be failure
          The stderr should include "Error:"
          The path "${_DIR}/ai-called" should not be exist
        End
      End
    End
  End

  Describe "Given: a reply without a message"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-02] - returns 1"
        Parameters
          "01" "empty reply" ""
          "02" "no markers" "fix: a"
          "03" "nothing between markers" $'=== commit header ===\n=== commit footer ==='
        End

        It "[Error] T-PCM-GC-06-$1: $2"
          When call _generate_with "$3"
          The status should be failure
          The stderr should start with "Error: commit message not found"
        End
      End
    End
  End
  Describe "Given: a reply truncated before the footer"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-03] - returns 1 instead of a partial message"
        It "[Error] T-PCM-GC-07: a header without a footer"
          When call _generate_with "=== commit header ===${_NL}fix: a${_NL}${_NL}body"
          The status should be failure
          The stderr should start with "Error: commit message not found"
        End
      End
    End
  End

  Describe "Given: a reply truncated before the closing fence"
    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-05] - returns 1 instead of a partial message"
        It "[Error] T-PCM-GC-10: a code block without a closing fence"
          When call _generate_with "\`\`\`text${_NL}fix: a${_NL}${_NL}body"
          The status should be failure
          The stderr should start with "Error: commit message not found"
        End
      End
    End
  End

  Describe "Given: an AI command that fails after printing a message"
    claude() {
      cat >/dev/null
      printf '%s\n' "=== commit header ===" "fix: a" "=== commit footer ==="
      return 1
    }

    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-06] - returns 1 without a message"
        It "[Error] T-PCM-GC-13: a non-zero exit status"
          When call generate_commit_message
          The status should be failure
          The output should eq ""
        End
      End
    End
  End

  Describe "Given: a reply with CRLF line endings"
    # Git Bash grep/sed drop CR by default; keep it so the test can see it
    grep() { command grep -U "$@"; }
    sed() { command sed -b "$@"; }

    Describe "When: generate_commit_message is called"
      Describe "Then: [T-05-04] - prints the message without CR"
        It "[Edge] T-PCM-GC-08: CRLF header and footer markers"
          When call _generate_with $'=== commit header ===\r\nfix: a\r\n\r\nbody\r\n=== commit footer ===\r'
          The output should eq "fix: a${_NL}${_NL}body"
        End

        It "[Edge] T-PCM-GC-09: a CRLF text code block"
          When call _generate_with $'```text\r\nfix: a\r\n```\r'
          The output should eq "fix: a"
        End
      End
    End
  End
End
