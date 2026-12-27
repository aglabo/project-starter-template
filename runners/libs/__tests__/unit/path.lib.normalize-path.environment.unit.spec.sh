#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/path.lib.normalize-path.environment.unit.spec.sh
# @(#) : BDD unit tests for normalize_path() of path.lib.sh across shells and environment values
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# The single-quoted strings are expanded later, by ShellSpec, a child shell or the library
# shellcheck disable=SC2016

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# init-vars.lib.sh sources path.lib.sh. --no-finalize, as the fixtures set SCRIPT_ROOT
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

# --- internal helpers ---
# @description Set LOCALAPPDATA to a Windows directory and register the directories again.
# @noargs
# @set LOCALAPPDATA string Windows directory
# @set _PATH_ENVIRON array Directories including LOCALAPPDATA
setup_localappdata() {
  LOCALAPPDATA='C:\Users\u\AppData\Local'
  init_path_environ
}

# @description Make uname answer as WSL, and register a Windows PROJECT_ROOT.
# @noargs
# @set PROJECT_ROOT string Windows directory
# @set _PATH_ENVIRON array Directories registered again
setup_wsl_project_root() {
  use_wsl_uname
  # shellcheck disable=SC2034 # read by the library under test
  PROJECT_ROOT='C:\proj'
  init_path_environ
}

# @description Register a TEMP holding a newline followed by FIXTURE_DIR, which is outside every
#              other default directory: split at the newline, it would be allowed on its own.
# @noargs
# @set FIXTURE_DIR string Fixture directory holding a.md
# @set TEMP string Value holding a newline
setup_newline_temp() {
  setup_path_environ
  make_fixture_dir || return
  : >"${FIXTURE_DIR}/a.md"
  TEMP="/no-such-deckrd-dir"$'\n'"${FIXTURE_DIR}"
  init_path_environ 2>/dev/null || true
}

# --- test body ---
# @description normalize_path prints the bash form of a path that is in an allowed directory, and rejects any
#              other. Scenarios: default and --allow directories, names, links, realpath failures, UNC and
#              drive paths per shell, and unusable values.
Describe "T-LIB-PTH: normalize_path"
  BeforeEach 'setup_path_environ'

  Describe "Given: LOCALAPPDATA is set"
    BeforeEach 'setup_localappdata'

    Describe "When: normalize_path is called with a path under LOCALAPPDATA"
      Describe "Then: [T-01-01] - does not allow LOCALAPPDATA by default"
        It '[Error] T-LIB-PTH-80: rejects a path under LOCALAPPDATA without --allow'
          When call normalize_path 'C:/Users/u/AppData/Local/App/a.md'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:/Users/u/AppData/Local/App/a.md"
        End
      End

      Describe "Then: [T-01-02] - accepts the path when --allow names LOCALAPPDATA"
        It '[Normal] T-LIB-PTH-81: accepts the same path with --allow "$LOCALAPPDATA"'
          When call normalize_path 'C:/Users/u/AppData/Local/App/a.md' --allow "$LOCALAPPDATA"
          The status should be success
          The output should eq "/c/Users/u/AppData/Local/App/a.md"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-01-03] - keeps a default directory below LOCALAPPDATA"
        It '[Edge] T-LIB-PTH-82: accepts a path under TEMP located in LOCALAPPDATA'
          # shellcheck disable=SC2034 # read by the library under test
          TEMP="${LOCALAPPDATA}\Temp"
          init_path_environ
          When call normalize_path 'C:/Users/u/AppData/Local/Temp/a.md'
          The status should be success
          The output should eq "/c/Users/u/AppData/Local/Temp/a.md"
          The stderr should eq ""
        End
      End
    End
  End

  # normalize_path reads a drive path in the form of the current shell
  Describe "Given: the uname values of WSL and a Windows PROJECT_ROOT"
    BeforeEach 'setup_wsl_project_root'

    Describe "When: normalize_path is called"
      Describe "Then: [T-06-01] - accepts the path under the mount root"
        It '[Normal] T-LIB-PTH-13: puts a relative path under the converted ProjectRoot'
          When call normalize_path 'a'
          The status should be success
          The output should eq "/mnt/c/proj/a"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-14: accepts a drive path under a drive --allow directory'
          When call normalize_path 'C:\etc\x' --allow 'C:\etc'
          The status should be success
          The output should eq "/mnt/c/etc/x"
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: the uname values of neither Git Bash nor WSL and a drive path"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-02] - rejects a drive path that this shell does not convert"
        It '[Edge] T-LIB-PTH-15: rejects ".." of a drive path'
          use_plain_uname
          When call normalize_path 'C:/a/../b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:/a/../b"
        End

        It '[Edge] T-LIB-PTH-39: does not read a drive path without ".." as /<letter>'
          use_plain_uname
          When call normalize_path 'C:\a\b' --allow '/c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: C:\a\b"
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and a UNC path"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-06] - rejects \"..\", which is left as written"
        It '[Error] T-LIB-PTH-40: rejects ".." in a UNC path under an allowed share'
          When call normalize_path '//server/share/dir/../a.md' --allow '//server/share'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //server/share/dir/../a.md"
        End
      End
    End
  End

  Describe "Given: the uname values of Git Bash and a share written with repeated or trailing \"/\""
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-13] - collapses them and keeps the leading \"//\""
        It '[Normal] T-LIB-PTH-48: admits the share of an --allow written with a trailing "/"'
          When call normalize_path '//srv/share' --allow '//srv/share/'
          The status should be success
          The output should eq "//srv/share"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-49: prints a path without repeated and trailing "/"'
          When call normalize_path '//srv/share//x/' --allow '//srv//share'
          The status should be success
          The output should eq "//srv/share/x"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-PTH-50: does not admit the server of an allowed share'
          When call normalize_path '//srv//' --allow '//srv/share/'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: //srv//"
        End
      End
    End
  End

  Describe "Given: a value ending with a newline"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-14] - rejects it without dropping the newline"
        It '[Error] T-LIB-PTH-51: rejects a path ending with a newline'
          When call normalize_path $'/c/proj/a\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq 'Error: path not accessible: /c/proj/a'
        End

        It '[Error] T-LIB-PTH-91: fails for an --allow value ending with a newline'
          When call normalize_path '/c/proj/a' --allow $'/c/proj\n'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /c/proj"
        End
      End
    End
  End

  Describe "Given: TEMP holds a newline followed by a directory"
    BeforeEach 'setup_newline_temp'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: normalize_path is called with a path under that directory"
      Describe "Then: [T-06-05] - does not allow the directory after the failed registration"
        It '[Error] T-LIB-PTH-38: rejects a path that only the split TEMP would admit'
          When call normalize_path "${FIXTURE_DIR}/a.md"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: ${FIXTURE_DIR}/a.md"
        End
      End
    End
  End
End
