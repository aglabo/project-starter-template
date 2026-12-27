#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/tempfile.lib.temp-name.unit.spec.sh
# @(#) : BDD unit tests for temp_name() of tempfile.lib.sh
#
# Copyright (c) 2026- aglabo <https://github.com/aglabo>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The single-quoted strings are expanded later, by ShellSpec, a child shell or the library
# shellcheck disable=SC2016

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# --- test body ---
# --- test body ---
# @description temp_name prints a candidate temp path and creates nothing.
#              Scenarios: prefixes, the order of TMPDIR, TEMP and /tmp, and unusable directories.
Describe "T-LIB-TMP: temp_name"
  Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/tempfile.lib.sh"

  BeforeEach 'setup_temp_fixture'
  AfterEach 'cleanup_fixture_dir'

  Describe "Given: TMPDIR is a fixture directory"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - prints a candidate path and creates nothing"
        It "[Normal] T-LIB-TMP-01: prints one candidate path under TMPDIR"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should not end with "XXXXXX"
        End

        It "[Normal] T-LIB-TMP-02: creates nothing"
          When call temp_name
          The output should not be blank
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End

    Describe "When: temp_name is called with a prefix"
      Describe "Then: [T-01-01] - prints a candidate path with the given prefix"
        It "[Normal] T-LIB-TMP-16: uses the given prefix and creates nothing"
          When call temp_name deckrd
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/deckrd-temp.??????"
          The output should not end with "XXXXXX"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End

      Describe "Then: [T-01-01] - treats an empty prefix as omitted"
        It "[Edge] T-LIB-TMP-24: uses agla for an empty prefix and creates nothing"
          When call temp_name ""
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The output should not end with "XXXXXX"
          The stderr should eq ""
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End

      Describe "Then: [T-01-02] - uses a one-character prefix as given"
        It "[Edge] T-LIB-TMP-17: prints a candidate path with a one-character prefix"
          When call temp_name a
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/a-temp.??????"
        End
      End

      Describe "Then: [T-01-01] - rejects a prefix with a disallowed character"
        It "[Error] T-LIB-TMP-18: rejects a path separator and creates nothing"
          When call temp_name a/b
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid prefix: a/b"
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Error] T-LIB-TMP-19: rejects a symbol and creates nothing"
          When call temp_name 'a$b'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: invalid prefix: a$b'
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End

      Describe "Then: [T-01-02] - allows only ASCII letters, digits, \"_\" and \"-\" in every locale"
        It "[Edge] T-LIB-TMP-20: rejects a non-ASCII letter in a UTF-8 locale"
          LC_ALL=C.UTF-8
          When call temp_name $'a\xc3\xa9'
          The status should eq 1
          The output should eq ""
          The stderr should eq $'Error: invalid prefix: a\xc3\xa9'
          The path "${FIXTURE_DIR}" should be empty directory
        End

        It "[Edge] T-LIB-TMP-21: accepts every allowed character class"
          When call temp_name Az09_-
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/Az09_--temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both set"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/tmpdir"' 'TEMP="${FIXTURE_DIR}/temp"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - picks TMPDIR first"
        It "[Normal] T-LIB-TMP-05: prints a candidate path under TMPDIR, not under TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/tmpdir/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is a fixture directory"
    BeforeEach 'unset TMPDIR' 'TEMP="${FIXTURE_DIR}/temp"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - picks TEMP next"
        It "[Normal] T-LIB-TMP-06: prints a candidate path under TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is an empty fixture directory"
    BeforeEach 'unset TMPDIR' 'TEMP="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - creates nothing under TEMP"
        It "[Normal] T-LIB-TMP-07: prints a path under TEMP and leaves it empty"
          When call temp_name
          The output should match pattern "${FIXTURE_DIR}/agla-temp.??????"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR is empty and TEMP is a fixture directory"
    BeforeEach 'TMPDIR=""' 'TEMP="${FIXTURE_DIR}/temp"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - skips the empty TMPDIR"
        It "[Edge] T-LIB-TMP-08: prints a candidate path under TEMP when TMPDIR is empty"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "${FIXTURE_DIR}/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both unset"
    BeforeEach 'unset TMPDIR TEMP'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-LIB-TMP-03: prints a candidate path under /tmp when TMPDIR and TEMP are unset"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR and TEMP are both empty"
    BeforeEach 'TMPDIR=""' 'TEMP=""'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - falls back to /tmp"
        It "[Edge] T-LIB-TMP-04: prints a candidate path under /tmp when TMPDIR and TEMP are empty"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP is empty"
    BeforeEach 'unset TMPDIR' 'TEMP=""'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - falls back to /tmp"
        It "[Edge] T-LIB-TMP-25: prints a candidate path under /tmp when TMPDIR is unset and TEMP is empty"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/tmp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is in the Windows form"
    BeforeEach "TMPDIR='W:\\deckrd-tmp\\tmpdir'" 'use_wsl_uname'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - prints the directory in the bash form"
        It "[Normal] T-LIB-TMP-10: converts the Windows-form TMPDIR"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/mnt/w/deckrd-tmp/tmpdir/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR is a relative path"
    BeforeEach 'TMPDIR="deckrd-tmp/rel"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - fails with the normalize_path message"
        It "[Error] T-LIB-TMP-11: rejects a relative TMPDIR and prints no path"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: deckrd-tmp/rel"
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a \".\" segment"
    BeforeEach 'TMPDIR="${BAD_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - fails with the normalize_path message"
        It "[Error] T-LIB-TMP-12: rejects the \".\" segment and prints no path"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
        End
      End
    End
  End

  Describe "Given: TMPDIR is unset and TEMP holds a \".\" segment"
    BeforeEach 'unset TMPDIR' 'TEMP="${BAD_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-01] - fails with the normalize_path message"
        It "[Error] T-LIB-TMP-22: rejects the TEMP name, prints no path and creates nothing"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a \".\" segment and TEMP is usable"
    BeforeEach 'TMPDIR="${BAD_DIR}"' 'TEMP="${FIXTURE_DIR}"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-02] - does not fall back to TEMP"
        It "[Edge] T-LIB-TMP-23: rejects TMPDIR, prints no path and creates nothing"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${BAD_DIR}"
          The path "${FIXTURE_DIR}" should be empty directory
        End
      End
    End
  End

  Describe "Given: TEMP is in the Windows form"
    BeforeEach 'unset TMPDIR' "TEMP='W:\\deckrd-tmp\\temp'" 'use_wsl_uname'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - prints the directory in the bash form"
        It "[Edge] T-LIB-TMP-09: converts the Windows-form TEMP"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/mnt/w/deckrd-tmp/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TEMP is in the Windows form with a trailing backslash"
    BeforeEach 'unset TMPDIR' "TEMP='W:\\deckrd-tmp\\temp\\'" 'use_wsl_uname'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - leaves no trailing separator before the name"
        It "[Edge] T-LIB-TMP-13: prints a single separator before the name"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/mnt/w/deckrd-tmp/temp/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR contains a space"
    BeforeEach 'TMPDIR="${FIXTURE_DIR}/with space"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - rejects the space"
        It "[Error] T-LIB-TMP-14: rejects a directory whose name holds a space"
          When call temp_name
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: ${FIXTURE_DIR}/with space"
        End
      End
    End
  End

  Describe "Given: TMPDIR is the root directory"
    BeforeEach 'TMPDIR="/"'

    Describe "When: temp_name is called"
      Describe "Then: [T-01-03] - prints a path with a single leading slash"
        It "[Edge] T-LIB-TMP-15: prints a candidate path directly under /"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/agla-temp.??????"
        End
      End
    End
  End

  Describe "Given: TMPDIR holds a Windows short name"
    BeforeEach 'TMPDIR="/c/Users/RUNNER~1/Temp"'

    Describe "When: temp_name is called"
      Describe 'Then: [T-01-04] - keeps the "~" of the short name'
        It "[Normal] T-LIB-TMP-26: prints a candidate path under the short-name directory"
          When call temp_name
          The status should be success
          The lines of output should eq 1
          The output should match pattern "/c/Users/RUNNER~1/Temp/agla-temp.??????"
          The stderr should eq ""
        End
      End
    End
  End
End
