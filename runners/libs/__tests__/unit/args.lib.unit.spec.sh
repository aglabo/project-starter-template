#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/args.lib.unit.spec.sh
# @(#) : ShellSpec unit tests for args.lib.sh pass-through and "--" handling
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/args.lib.sh"

# --- internal helpers ---
# @description Declares a pass-through parser owning one flag and one value option.
setup_passthrough() {
  args_init
  args_passthrough
  args_flag FLAG --flag
  args_value NAME "" --name -n
}

# @description Declares a strict parser that accepts any number of positionals.
setup_strict() {
  args_init
  args_flag FLAG --flag
  args_rest
}

# @description Prints ARGS_REST as "<count>:<arg>|<arg>|..." after parsing the arguments.
parse_and_dump() {
  parse_args "$@" || return 1
  local IFS='|'
  printf '%s:%s\n' "${#ARGS_REST[@]}" "${ARGS_REST[*]-}"
}

# --- test body ---
Describe "T-LIB-PAPT: parse_args() pass-through"
  Describe "Given: a pass-through parser with a flag and a value option"
    BeforeEach 'setup_passthrough'

    Describe "When: parse_args is called with arguments it does not declare"
      Describe "Then: [T-01-01] - passes them through"
        It '[Normal] T-LIB-PAPT-01: collects unknown options, their values and positionals in order'
          When call parse_and_dump -color a.yml --config x "my file"
          The output should equal '5:-color|a.yml|--config|x|my file'
        End

        It '[Normal] T-LIB-PAPT-02: passes -h, --help and -- through'
          When call parse_and_dump -h --help -- -x
          The output should equal '4:-h|--help|--|-x'
        End
      End
    End

    Describe "When: parse_args is called with declared options"
      Describe "Then: [T-01-02] - applies them and keeps the rest"
        It '[Normal] T-LIB-PAPT-03: applies declared options and keeps the rest'
          When call parse_and_dump --fix --flag -n foo a
          The output should equal '2:--fix|a'
          The variable 'OPTIONS[FLAG]' should equal 'true'
          The variable 'OPTIONS[NAME]' should equal 'foo'
        End
      End

      Describe "Then: [T-01-03] - rejects a value option without a value"
        It '[Error] T-LIB-PAPT-04: rejects a declared value option without a value'
          When call parse_args --name
          The status should equal 1
          The variable ARGS_ERROR should equal '--name requires a value'
        End
      End
    End

    Describe "When: args_init is called again"
      Describe "Then: [T-01-04] - turns pass-through off"
        It '[Edge] T-LIB-PAPT-05: args_init turns pass-through off'
          args_init
          When call parse_args --unknown
          The status should equal 1
          The variable ARGS_ERROR should equal 'Unknown option: --unknown'
        End
      End
    End
  End
End

Describe "T-LIB-PAEO: parse_args() end of options"
  Describe "Given: a strict parser that accepts positionals"
    BeforeEach 'setup_strict'

    Describe "When: parse_args is called with \"--\""
      Describe "Then: [T-01-01] - takes every later argument as a positional"
        It '[Normal] T-LIB-PAEO-01: treats every argument after -- as a positional'
          When call parse_and_dump a -- --flag -h --
          The output should equal '4:a|--flag|-h|--'
          The variable 'OPTIONS[FLAG]' should equal 'false'
        End
      End
    End
  End
End
