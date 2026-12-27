#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/path.lib.environ.unit.spec.sh
# @(#) : BDD unit tests for the _PATH_ENVIRON functions of path.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"

# init-vars.lib.sh sources path.lib.sh. --no-finalize, as the fixtures set SCRIPT_ROOT
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/init-vars.lib.sh" --no-finalize

# --- internal helpers ---
# @description Register one fixed directory in _PATH_ENVIRON.
# @noargs
setup_environ_fixture() {
  _PATH_ENVIRON=([HOME]='/home/user')
}

# --- test body ---
# @description Expand a leading ${NAME} from _PATH_ENVIRON
Describe "T-LIB-REV: _path_resolve_environ()"
  Describe "Given: _PATH_ENVIRON holds HOME"
    BeforeEach 'setup_environ_fixture'

    Describe "When: _path_resolve_environ is called"
      Describe "Then: [T-01-01] - expands an allowed variable"
        It '[Normal] T-LIB-REV-01: expands an allowed variable after unifying separators'
          # shellcheck disable=SC2016 # literal string
          When call _path_resolve_environ '${HOME}\tool.yaml'
          The output should equal '/home/user/tool.yaml'
          The status should be success
        End
      End

      Describe "Then: [T-01-02] - rejects a variable that is not allowed"
        It '[Error] T-LIB-REV-02: prints the name of a variable that is not allowed'
          # shellcheck disable=SC2016 # literal string
          When call _path_resolve_environ '${PATH}/tool.yaml'
          The output should equal 'PATH'
          The status should equal 1
        End
      End

      Describe "Then: [T-01-03] - keeps a path without a variable"
        It '[Edge] T-LIB-REV-03: prints a path without a variable as it is'
          When call _path_resolve_environ 'dir/tool.yaml'
          The output should equal 'dir/tool.yaml'
          The status should be success
        End
      End
    End
  End
End

# @description The lib cannot be loaded before _AGLA_LIB_DIR is set
Describe "T-LIB-LGP: load guard"
  Describe "Given: a shell without _AGLA_LIB_DIR"
    Describe "When: the library is sourced"
      Describe "Then: [T-01-01] - is refused until the variable is set"
        It '[Error] T-LIB-LGP-01: returns 1 without _AGLA_LIB_DIR, and loads once it is set'
          When call run_load_without_lib_dir path.lib.sh _LIB_PATH_LOADED normalize_path
          The line 1 of output should equal 'status=1'
          The line 2 of output should equal 'normalize_path'
          The stderr should equal 'Error: path.lib.sh: source init-vars.lib.sh first'
        End
      End
    End
  End
End

# @description init_path_environ registers the directories of the environment in _PATH_ENVIRON.
#              Scenarios: unusable values, unset and empty variables, and repeated calls.
Describe "T-LIB-IPE: init_path_environ"
  BeforeEach 'setup_path_environ'

  Describe "Given: a value holding a control character"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-01] - fails"
        Parameters
          "01" "a trailing newline" "/w/temp"$'\n'
          "02" "a newline inside" "/w/a"$'\n'"/b"
          "03" "a tab" "/w/a"$'\t'"b"
          "04" "DEL" "/w/a"$'\177'
        End

        It "[Error] T-LIB-IPE-01-$1: rejects $2"
          TEMP="$3"
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End

  Describe "Given: a value holding a \".\" or \"..\" segment"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-02] - fails"
        Parameters
          "01" "/./" '/w/./temp'
          "02" "/../" '/w/../temp'
          "03" "a trailing /." '/w/temp/.'
          "04" "a trailing /.." '/w/temp/..'
          "05" "\\..\\ of a drive path" 'W:\a\..\temp'
        End

        It "[Error] T-LIB-IPE-02-$1: rejects $2"
          TEMP="$3"
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End

  Describe "Given: a relative PROJECT_ROOT"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-03] - names the variable as _PATH_ENVIRON does"
        It "[Error] T-LIB-IPE-03: reports ProjectRoot"
          PROJECT_ROOT='proj'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: ProjectRoot"
        End
      End
    End
  End

  Describe "Given: a usable HOME before an unusable TEMP"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-04] - registers nothing"
        It "[Error] T-LIB-IPE-04: leaves _PATH_ENVIRON empty"
          TEMP='rel'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
          The value "${#_PATH_ENVIRON[@]}" should eq 0
        End
      End
    End
  End

  Describe "Given: a value with characters that a path to check may not hold"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-05] - registers it"
        It '[Edge] T-LIB-IPE-05: accepts parentheses'
          TEMP='/w/ProgramFiles(x86)'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/ProgramFiles(x86)'
          The stderr should eq ""
        End

        It "[Normal] T-LIB-IPE-10: registers a directory name holding \"@\""
          TEMP='/w/node_modules/@types'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq '/w/node_modules/@types'
          The stderr should eq ""
        End

        It "[Error] T-LIB-IPE-08: rejects a Japanese directory name"
          TEMP='/w/一時'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-LIB-IPE-09: rejects a directory name holding a space"
          TEMP='W:\Program Files'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End
      End
    End
  End

  Describe "Given: a variable that is not set"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-06] - skips it"
        It "[Edge] T-LIB-IPE-06: succeeds without the entry"
          unset TEMP
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a drive value in a shell that does not convert it"
    Describe "When: init_path_environ is called"
      Describe "Then: [T-01-07] - fails"
        It "[Error] T-LIB-IPE-07: rejects C:/ on plain Linux"
          use_plain_uname
          TEMP='C:\temp'
          unset SCRIPT_ROOT
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
        End

        It "[Error] T-LIB-IPE-11: fails without PROJECT_ROOT"
          unset PROJECT_ROOT
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: ProjectRoot"
        End
      End
    End
  End

  Describe "Given: _PATH_ENVIRON is empty"
    BeforeEach 'clear_path_environ'

    Describe "When: init_path_environ is called"
      Describe "Then: [T-02-01] - stores the values in the bash form"
        It "[Normal] T-LIB-IPE-12: stores a variable under its own name"
          TEMP='W:\temp'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]}" should eq "/w/temp"
        End

        It "[Normal] T-LIB-IPE-13: stores PROJECT_ROOT as ProjectRoot"
          # shellcheck disable=SC2034 # read by the library under test
          PROJECT_ROOT='C:\proj'
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[ProjectRoot]}" should eq "/c/proj"
        End
      End

      Describe "Then: [T-02-02] - fails on a value that is not usable"
        It "[Error] T-LIB-IPE-14: rejects a relative value without printing it"
          TEMP='rel/dir'
          When call init_path_environ
          The status should eq 1
          The stderr should eq "Error: invalid environ: TEMP"
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End

      Describe "Then: [T-02-03] - leaves out an empty value"
        It "[Edge] T-LIB-IPE-15: does not store an empty value"
          TEMP=''
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End
    End
  End

  Describe "Given: an earlier call has stored TEMP"
    Describe "When: init_path_environ is called again with TEMP empty"
      Describe "Then: [T-02-04] - keeps no entry of the earlier call"
        It "[Edge] T-LIB-IPE-16: removes the TEMP entry"
          TEMP='/w/temp'
          init_path_environ
          TEMP=''
          When call init_path_environ
          The status should be success
          The value "${_PATH_ENVIRON[TEMP]+set}" should eq ""
        End
      End
    End
  End
End

# @description _path_list_environ_dirs lists the default directories of normalize_path, one per line.
#              Scenarios: every value, HOME as its .config directory, and values left out.
Describe "T-LIB-PLED: _path_list_environ_dirs"
  BeforeEach 'clear_path_environ'

  Describe "Given: values in _PATH_ENVIRON"
    Describe "When: _path_list_environ_dirs is called"
      Describe "Then: [T-08-01] - prints one directory per line"
        It '[Normal] T-LIB-PLED-01: prints every value'
          _PATH_ENVIRON=([TEMP]=/w/temp [ProjectRoot]=/c/proj)
          When call _path_list_environ_dirs
          The status should be success
          The lines of output should eq 2
          The output should include "/w/temp"
          The output should include "/c/proj"
        End

        It '[Normal] T-LIB-PLED-02: prints the .config directory for HOME'
          _PATH_ENVIRON=([HOME]=/c/home/u)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/c/home/u/.config"
        End

        It '[Edge] T-LIB-PLED-03: puts one "/" before .config when HOME is "/"'
          _PATH_ENVIRON=([HOME]=/)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/.config"
        End

        It '[Error] T-LIB-PLED-04: leaves out a value holding a newline'
          # shellcheck disable=SC2153 # TMP is a key, not a misspelling
          _PATH_ENVIRON=([TEMP]=$'/a\n/' [TMP]=/b)
          When call _path_list_environ_dirs
          The status should be success
          The output should eq "/b"
        End

        It '[Edge] T-LIB-PLED-05: prints nothing for an empty _PATH_ENVIRON'
          When call _path_list_environ_dirs
          The status should be success
          The entire output should eq ""
        End
      End
    End
  End
End
