#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/get-filelist.lib.arguments.unit.spec.sh
# @(#) : BDD unit tests for the argument helpers of get-filelist.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# --- internal helpers ---
# @description Create a project holding docs/a.md and enter it.
#   It lives under SHELLSPEC_TMPBASE, which ShellSpec removes after the run
setup_project() {
  local __dir
  __dir=$(mktemp -d "${SHELLSPEC_TMPBASE}/project.XXXXXX") || return 1
  mkdir "${__dir}/docs" || return 1
  : > "${__dir}/docs/a.md"
  cd "$__dir" || return 1
}

# @description Resolve the lint arguments and print the resulting LINT_FILES
# @arg $@ Arguments of resolve_lint_filelist
# @stdout One LINT_FILES entry per line
# @exitcode Exit status of resolve_lint_filelist when it fails, 0 otherwise
print_lint_files() {
  resolve_lint_filelist "$@" || return $?
  printf '%s\n' "${LINT_FILES[@]}"
}

# --- test body ---
Describe "T-LIB-ATF: args_to_filter()"
  Describe "Given: a filter word"
    Describe "When: args_to_filter is called"
      Describe "Then: [T-01-01] - converts a wildcard to a regular expression"
        It '[Normal] T-LIB-ATF-01: converts trailing wildcard init* to init.*'
          When call args_to_filter "init*"
          The output should equal "init.*"
          The status should be success
        End

        It '[Normal] T-LIB-ATF-02: converts single-char wildcard init? to init.'
          When call args_to_filter "init?"
          The output should equal "init."
          The status should be success
        End

        It '[Normal] T-LIB-ATF-04: converts path with wildcard unit/init* to unit/init.*'
          When call args_to_filter "unit/init*"
          The output should equal "unit/init.*"
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - leaves a plain word unchanged"
        It '[Normal] T-LIB-ATF-03: returns kv-store unchanged (no glob)'
          When call args_to_filter "kv-store"
          The output should equal "kv-store"
          The status should be success
        End
      End
    End
  End
End

Describe "T-LIB-TSP: to_slash_path()"
  Describe "Given: a path"
    Describe "When: to_slash_path is called with backslashes"
      Describe "Then: [T-01-01] - converts them to forward slashes"
        It '[Normal] T-LIB-TSP-01: converts backslash separator to forward slash'
          When call to_slash_path 'runners\libs\tests'
          The output should equal 'runners/libs/tests'
          The status should be success
        End

        It '[Normal] T-LIB-TSP-02: converts spec file path with multiple backslashes'
          When call to_slash_path 'runners\libs\tests\unit\kv-store.spec.sh'
          The output should equal 'runners/libs/tests/unit/kv-store.spec.sh'
          The status should be success
        End
      End
    End

    Describe "When: to_slash_path is called without a backslash"
      Describe "Then: [T-01-02] - leaves the path unchanged"
        It '[Edge] T-LIB-TSP-03: leaves forward slash path unchanged'
          When call to_slash_path 'runners/libs/tests'
          The output should equal 'runners/libs/tests'
          The status should be success
        End

        It '[Edge] T-LIB-TSP-04: leaves plain filename unchanged'
          When call to_slash_path 'kv-store.spec.sh'
          The output should equal 'kv-store.spec.sh'
          The status should be success
        End
      End
    End
  End
End

Describe "T-LIB-IGP: is_glob_pattern()"
  Describe "Given: a filter word"
    Describe "When: is_glob_pattern is called with a wildcard"
      Describe "Then: [T-01-01] - succeeds"
        It '[Normal] T-LIB-IGP-01: returns success for trailing wildcard init*'
          When call is_glob_pattern 'init*'
          The status should be success
        End

        It '[Normal] T-LIB-IGP-02: returns success for single-char wildcard init?'
          When call is_glob_pattern 'init?'
          The status should be success
        End

        It '[Normal] T-LIB-IGP-03: returns success for path with wildcard unit/init*'
          When call is_glob_pattern 'unit/init*'
          The status should be success
        End
      End
    End

    Describe "When: is_glob_pattern is called without a wildcard"
      Describe "Then: [T-01-02] - fails"
        It '[Error] T-LIB-IGP-04: returns failure for plain name kv-store'
          When call is_glob_pattern 'kv-store'
          The status should be failure
        End

        It '[Error] T-LIB-IGP-05: returns failure for full file path without glob'
          When call is_glob_pattern 'runners/libs/tests/unit/kv-store.spec.sh'
          The status should be failure
        End
      End
    End
  End
End

# _normalize_positive: normalizes the spelling of a positive argument to match rg's output
Describe 'T-LIB-NPO: _normalize_positive'
  Describe 'Given: a path with a trailing "." segment'
    Describe 'When: _normalize_positive is called'
      Describe 'Then: [T-01-01] - removes the trailing "/." segments'
        It '[Normal] T-LIB-NPO-01: removes one trailing "/."'
          When call _normalize_positive 'docs/.'
          The output should equal 'docs'
        End

        It '[Normal] T-LIB-NPO-02: removes "/./" then the trailing "/."'
          When call _normalize_positive 'docs/./.'
          The output should equal 'docs'
        End

        It '[Normal] T-LIB-NPO-03: removes a trailing backslash dot segment'
          When call _normalize_positive 'docs\.'
          The output should equal 'docs'
        End
      End
    End
  End

  Describe 'Given: a project with docs/a.md'
    BeforeEach 'setup_project'

    Describe 'When: resolve_lint_filelist is called with a directory ending in "/."'
      Describe 'Then: [T-01-02] - lists the *.md files of the directory'
        It '[Normal] T-LIB-NPO-04: lists docs/a.md for "docs/."'
          When call print_lint_files '' docs/.
          The status should equal 0
          The output should equal './docs/a.md'
        End
      End
    End
  End

  Describe 'Given: a spelling of the working directory or the root'
    Describe 'When: _normalize_positive is called'
      Describe 'Then: [T-01-03] - keeps it a directory'
        It '[Edge] T-LIB-NPO-05: turns "./." into the working directory'
          When call _normalize_positive './.'
          The output should equal '.'
        End

        It '[Edge] T-LIB-NPO-06: keeps "."'
          When call _normalize_positive '.'
          The output should equal '.'
        End

        It '[Edge] T-LIB-NPO-07: turns "/." into the root, not "."'
          When call _normalize_positive '/.'
          The output should equal '/'
        End
      End
    End
  End

  Describe 'Given: a name that only starts with a dot'
    Describe 'When: _normalize_positive is called'
      Describe 'Then: [T-01-04] - leaves it unchanged'
        It '[Edge] T-LIB-NPO-08: keeps a hidden file name'
          When call _normalize_positive 'docs/.hidden'
          The output should equal 'docs/.hidden'
        End

        It '[Edge] T-LIB-NPO-09: keeps a trailing ".." segment'
          When call _normalize_positive 'docs/..'
          The output should equal 'docs/..'
        End
      End
    End
  End
End
