#!/usr/bin/env bash
# src: runners/exec/__tests__/unit/shellspec-exec.predicates.unit.spec.sh
# @(#) : BDD unit tests for the argument checks of shellspec-exec.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/exec/shellspec-exec.sh"

# --- test body ---
# @description is_test_type tells whether a word names a test type.
Describe "T-EXE-ITT: is_test_type()"
  Describe "Given: a word"
    Describe "When: is_test_type is called"
      Describe "Then: [T-01-01] - accepts every test type"
        It '[Normal] T-EXE-ITT-01: returns success for all'
          When call is_test_type 'all'
          The status should be success
        End

        It '[Normal] T-EXE-ITT-02: returns success for unit'
          When call is_test_type 'unit'
          The status should be success
        End

        It '[Normal] T-EXE-ITT-03: returns success for functional'
          When call is_test_type 'functional'
          The status should be success
        End

        It '[Normal] T-EXE-ITT-04: returns success for integration'
          When call is_test_type 'integration'
          The status should be success
        End

        It '[Normal] T-EXE-ITT-05: returns success for system'
          When call is_test_type 'system'
          The status should be success
        End

        It '[Normal] T-EXE-ITT-06: returns success for e2e'
          When call is_test_type 'e2e'
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - rejects any other word, in any other case"
        It '[Error] T-EXE-ITT-07: returns failure for spec'
          When call is_test_type 'spec'
          The status should be failure
        End

        It '[Error] T-EXE-ITT-08: returns failure for unknowntype'
          When call is_test_type 'unknowntype'
          The status should be failure
        End

        It '[Edge] T-EXE-ITT-09: returns failure for empty string'
          When call is_test_type ''
          The status should be failure
        End

        It '[Edge] T-EXE-ITT-10: returns failure for uppercase ALL'
          When call is_test_type 'ALL'
          The status should be failure
        End
      End
    End
  End
End

# @description is_spec_file tells whether an argument names a spec file.
Describe "T-EXE-ISF: is_spec_file()"
  Describe "Given: an argument"
    Describe "When: is_spec_file is called"
      Describe "Then: [T-01-01] - accepts a name ending in .spec.sh"
        It '[Normal] T-EXE-ISF-01: returns success for foo.spec.sh'
          When call is_spec_file 'foo.spec.sh'
          The status should be success
        End

        It '[Normal] T-EXE-ISF-02: returns success for path/to/bar.spec.sh'
          When call is_spec_file 'path/to/bar.spec.sh'
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - rejects any other name"
        It '[Error] T-EXE-ISF-03: returns failure for foo.sh'
          When call is_spec_file 'foo.sh'
          The status should be failure
        End

        It '[Error] T-EXE-ISF-04: returns failure for unit'
          When call is_spec_file 'unit'
          The status should be failure
        End

        It '[Edge] T-EXE-ISF-05: returns failure for spec.sh (no .spec. pattern)'
          When call is_spec_file 'spec.sh'
          The status should be failure
        End

        It '[Edge] T-EXE-ISF-06: returns failure for empty string'
          When call is_spec_file ''
          The status should be failure
        End
      End
    End
  End
End

# @description is_spec_glob tells whether an argument is a glob of spec files.
Describe "T-EXE-ISG: is_spec_glob()"
  Describe "Given: an argument"
    Describe "When: is_spec_glob is called"
      Describe "Then: [T-01-01] - accepts a glob of spec files"
        It '[Normal] T-EXE-ISG-01: returns success for runners/libs/__tests__/unit/*.spec.sh'
          When call is_spec_glob 'runners/libs/__tests__/unit/*.spec.sh'
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - rejects an argument without a glob or without .spec.sh"
        It '[Error] T-EXE-ISG-02: returns failure for init* (no .spec.sh)'
          When call is_spec_glob 'init*'
          The status should be failure
        End

        It '[Error] T-EXE-ISG-03: returns failure for foo.spec.sh (no glob)'
          When call is_spec_glob 'foo.spec.sh'
          The status should be failure
        End
      End
    End
  End
End
