#!/usr/bin/env bash
# src: scripts/__tests__/unit/prepare-commit-msg.get-model-command.unit.spec.sh
# @(#) : BDD unit tests for get_model_command() of prepare-commit-msg.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091

Include "${SHELLSPEC_PROJECT_ROOT}/scripts/__tests__/spec_helper.sh"
# Sourcing skips the main block (BASH_SOURCE guard)
Include "${SHELLSPEC_PROJECT_ROOT}/scripts/prepare-commit-msg.sh"

Describe "T-PCM-MC: get_model_command"
  # "|" after each element keeps the element boundaries visible
  _command_of() { get_model_command "$@" && printf '%s|' "${AI_COMMAND[@]}"; }

  _CODEX='codex|exec|-s|read-only|--color|never|--model|'
  _CLAUDE='claude|-p|--tools|Read,Grep,Glob|--strict-mcp-config|--mcp-config|{"mcpServers":{}}|--model|'

  Describe "Given: a supported model name"
    Describe "When: get_model_command is called"
      Describe "Then: [T-04-01] - builds the whole provider command"
        Parameters
          "01" "gpt-5" "${_CODEX}gpt-5|"
          "02" "o1-mini" "${_CODEX}o1-mini|"
          "03" "claude-x" "${_CLAUDE}claude-x|"
          "04" "haiku" "${_CLAUDE}haiku|"
          "05" "sonnet" "${_CLAUDE}sonnet|"
          "06" "opus" "${_CLAUDE}opus|"
          "07" "fable" "${_CLAUDE}fable|"
          "08" "copilot/gpt-5" "copilot|--model|gpt-5|"
          "09" "openai/gpt-5" "opencode|run|--model|openai/gpt-5|"
          "10" "" "${_CLAUDE}opus|"
        End

        It "[Normal] T-PCM-MC-01-$1: model '$2'"
          When call _command_of "$2"
          The status should be success
          The output should eq "$3"
        End
      End
    End
  End

  Describe "Given: an unsupported model name"
    Describe "When: get_model_command is called"
      Describe "Then: [T-04-02] - returns 1"
        Parameters
          "01" "unknown"
          "02" " opus"
          "03" "opus "
          "04" "OPUS"
        End

        It "[Error] T-PCM-MC-02-$1: rejects '$2'"
          When call get_model_command "$2"
          The status should be failure
          The stderr should eq "Error: Unsupported model: $2"
        End
      End
    End
  End
End
