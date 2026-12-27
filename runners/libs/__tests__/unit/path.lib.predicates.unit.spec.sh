#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/path.lib.predicates.unit.spec.sh
# @(#) : BDD unit tests for the path checks of path.lib.sh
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
# @description Make <fixture>/real and the link <fixture>/alias -> <fixture>/real.
# @noargs
# @set FIXTURE_DIR string Fixture directory
setup_alias() {
  make_fixture_dir || return
  mkdir "${FIXTURE_DIR}/real"
  make_link "${FIXTURE_DIR}/real" "${FIXTURE_DIR}/alias"
}

# @description Define a realpath that always fails.
# @noargs
# @exitcode 0 The stub is defined
stub_realpath_fails() {
  realpath() { return 1; }
}

# --- test body ---
# @description is_abs_path tells whether a path is absolute.
#              Scenarios: paths from the root, Windows paths, paths starting with ${NAME}, and relative ones.
Describe "T-LIB-IAP: is_abs_path"
  BeforeEach 'setup_path_environ'

  Describe "Given: a path to classify as absolute or relative"
    Describe "When: is_abs_path is called with a path from the root"
      Describe "Then: [T-03-14] - accepts it"
        Parameters
          "01" "a bash path" '/c/x'
          "02" "the root" '/'
          "03" "a UNC path" '//server/share'
        End

        It "[Normal] T-LIB-IAP-01-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a Windows path"
      Describe "Then: [T-03-14] - accepts it"
        Parameters
          "01" "a drive letter and /" 'C:/x'
          "02" "a drive letter and a backslash" 'c:\x'
          "03" "a UNC path with backslashes" '\\server\share'
        End

        It "[Normal] T-LIB-IAP-02-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a path starting with ${NAME}"
      Describe "Then: [T-03-14] - accepts it"
        Parameters
          "01" "a variable and a rest" '${HOME}/a'
          "02" "a variable alone" '${ProjectRoot}'
          "03" "a variable and a backslash" '${TEMP}\a'
        End

        It "[Normal] T-LIB-IAP-03-$1: $2"
          When call is_abs_path "$3"
          The status should be success
          The output should eq ""
        End
      End
    End

    Describe "When: is_abs_path is called with a relative path"
      Describe "Then: [T-03-15] - rejects it"
        Parameters
          "01" "a relative path" 'a/b'
          "02" "an empty path" ''
          "03" "a drive letter alone" 'C:'
          "04" "a drive relative path" 'C:x'
          "05" "text after the variable" '${HOME}foo'
          "06" "a variable without braces" '$HOME/a'
          "07" "a variable in the middle" 'a/${HOME}'
        End

        It "[Edge] T-LIB-IAP-04-$1: $2"
          When call is_abs_path "$3"
          The status should be failure
          The output should eq ""
        End
      End
    End
  End
End

# @description _path_is_plain rejects a path that would turn into another one later.
#              Scenarios: accepted characters, "." and ".." segments, characters outside the allow-list.
Describe "T-LIB-PIPL: _path_is_plain"
  Describe "Given: a path"
    Describe "When: _path_is_plain is called"
      Describe "Then: [T-07-01] - tells whether the path is usable, printing nothing"
        It '[Normal] T-LIB-PIPL-01: accepts ASCII letters, digits and "+_.~:()-" and "/"'
          When call _path_is_plain '/c/Az09+_.~:()-/x'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-LIB-PIPL-02: rejects "\"'
          When call _path_is_plain '/c/a\b'
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-LIB-PIPL-03: rejects a newline inside'
          When call _path_is_plain $'/c/a\nb'
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End

        It '[Edge] T-LIB-PIPL-04: rejects a trailing newline'
          When call _path_is_plain $'/c/a\n'
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-07-02] - rejects a \".\" or \"..\" segment"
        Parameters
          "01" "/./" '/c/./a'
          "02" "/../" '/c/../a'
          "03" "a trailing /." '/c/a/.'
          "04" "a trailing /.." '/c/a/..'
          "05" "a leading .." '../a'
        End

        It "[Error] T-LIB-PIPL-05-$1: rejects $2"
          When call _path_is_plain "$3"
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-07-04] - rejects a character outside the allow-list"
        Parameters
          "01" "Japanese" '/c/資料'
          "02" "an accented letter" $'/c/\xc3\xa9'
          "03" "a tab" $'/c/a\tb'
          "04" "DEL" $'/c/a\177'
          "05" '"*"' '/c/a*'
          "06" '"?"' '/c/a?'
          "07" '"["' '/c/a['
          "08" '"]"' '/c/a]'
          "09" '";"' '/c/a;b'
          "10" '"&"' '/c/a&b'
          "11" '"|"' '/c/a|b'
          "12" '"<"' '/c/a<b'
          "13" '">"' '/c/a>b'
          "14" '"$"' '/c/$a'
          "15" 'a backquote' '/c/`a`'
          "16" 'a double quote' '/c/a"b'
          "17" 'a single quote' "/c/a'b"
          "18" 'a space' '/c/a b'
        End

        It "[Error] T-LIB-PIPL-07-$1: rejects $2"
          When call _path_is_plain "$3"
          The status should be failure
          The output should eq ""
          The stderr should eq ""
        End
      End

      Describe "Then: [T-07-03] - accepts dots inside a name"
        It '[Edge] T-LIB-PIPL-06: accepts ".config", "..." and "a..b"'
          When call _path_is_plain '/c/.config/.../a..b/c.'
          The status should be success
          The output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

# @description _path_under_dirs tells whether a path is in one of the allowed directories.
#              Scenarios: the directory itself, a path below it, a similar name, and empty or omitted lists.
Describe "T-LIB-PUD: _path_under_dirs"
  BeforeEach 'clear_path_environ'

  Describe "Given: allowed directories"
    Describe "When: _path_under_dirs is called"
      Describe "Then: [T-10-01] - tells whether the path is in one of them"
        It '[Normal] T-LIB-PUD-01: accepts an allowed directory itself'
          When call _path_under_dirs /w/proj $'/w/other\n/w/proj'
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PUD-02: accepts a path under an allowed directory'
          When call _path_under_dirs /w/proj/sub/file /w/proj
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Error] T-LIB-PUD-03: rejects a path that only starts with the name of an allowed directory'
          When call _path_under_dirs /w/project /w/proj
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Edge] T-LIB-PUD-04: allows nothing for an empty list'
          # shellcheck disable=SC2154 # ProjectRoot is a key, not a variable
          _PATH_ENVIRON=([ProjectRoot]=/w/proj)
          When call _path_under_dirs /w/proj ""
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Edge] T-LIB-PUD-05: does not add the default directories without a list'
          _PATH_ENVIRON=([ProjectRoot]=/w/proj)
          When call _path_under_dirs /w/proj/file
          The status should be failure
          The entire output should eq ""
          The stderr should eq ""
        End
      End
    End
  End
End

# @description _path_join_allow_dirs checks and converts the --allow values into a one-per-line list.
#              Scenarios: usable values, relative directories, and a directory reached through a link.
Describe "T-LIB-PJL: _path_join_allow_dirs"
  Describe "Given: directories as arguments"
    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-11-01] - prints one directory per line"
        It '[Normal] T-LIB-PJL-01: prints the values in the given order'
          When call _path_join_allow_dirs "/w/a" "/w/b"
          The status should be success
          The entire output should eq "/w/a"$'\n'"/w/b"$'\n'
          The stderr should eq ""
        End

        It '[Error] T-LIB-PJL-02: fails for a value that _path_is_plain rejects'
          When call _path_join_allow_dirs "/w/a" "/w/a b"
          The status should be failure
          The output should eq "/w/a"
          The stderr should eq "Error: invalid path: /w/a b"
        End

        It '[Error] T-LIB-PJL-03: fails for a value holding a newline'
          When call _path_join_allow_dirs $'/w/a\n'
          The status should be failure
          The stderr should eq "Error: invalid path: /w/a"
        End

        It '[Edge] T-LIB-PJL-04: converts "${NAME}" and "\", and leaves out an empty value'
          _PATH_ENVIRON=([TEMP]=/w/temp)
          When call _path_join_allow_dirs "" '${TEMP}\a'
          The status should be success
          The entire output should eq "/w/temp/a"$'\n'
          The stderr should eq ""
        End
      End
    End
  End

  Describe "Given: a relative directory"
    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-11-03] - fails, as it is not absolute"
        It '[Error] T-LIB-PJL-09: fails for a relative directory'
          # shellcheck disable=SC2034 # read by the library under test
          PROJECT_ROOT=/w/proj
          When call _path_join_allow_dirs "sub"
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: sub"
        End

        It '[Error] T-LIB-PJL-10: fails for a variable that is not allowed'
          When call _path_join_allow_dirs '${NOPE}/a'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: invalid path: ${NOPE}/a'
        End
      End
    End
  End

  Describe "Given: a link to a directory under a temporary directory"
    BeforeEach 'setup_alias'
    AfterEach 'cleanup_fixture_dir'

    Describe "When: _path_join_allow_dirs is called"
      Describe "Then: [T-11-02] - prints the directories without following links"
        It '[Normal] T-LIB-PJL-05: keeps the name of a directory that is a link'
          Skip if "a real symlink cannot be created" not_a_symlink "${FIXTURE_DIR}/alias"
          When call _path_join_allow_dirs "${FIXTURE_DIR}/alias"
          The status should be success
          The output should eq "${FIXTURE_DIR}/alias"
          The stderr should eq ""
        End

        It '[Edge] T-LIB-PJL-06: leaves out a directory that realpath fails on'
          stub_realpath_fails
          When call _path_join_allow_dirs "${FIXTURE_DIR}/none" "${FIXTURE_DIR}/real"
          The status should be success
          The entire output should eq ""
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PJL-07: lists a directory whose name holds "@"'
          When call _path_join_allow_dirs "${FIXTURE_DIR}/node_modules/@types"
          The status should be success
          The entire output should eq "${FIXTURE_DIR}/node_modules/@types"$'\n'
          The stderr should eq ""
        End

        It '[Edge] T-LIB-PJL-08: lists a directory that does not exist'
          When call _path_join_allow_dirs "${FIXTURE_DIR}/none" "${FIXTURE_DIR}/real/"
          The status should be success
          The entire output should eq "${FIXTURE_DIR}/none"$'\n'"${FIXTURE_DIR}/real"$'\n'
          The stderr should eq ""
        End
      End
    End
  End
End
