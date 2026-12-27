#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/path.lib.normalize-path.inputs.unit.spec.sh
# @(#) : BDD unit tests for the paths that normalize_path() of path.lib.sh accepts and rejects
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

# --- test body ---
# @description normalize_path prints the bash form of a path that is in an allowed directory, and rejects any
#              other. Scenarios: default and --allow directories, names, links, realpath failures, UNC and
#              drive paths per shell, and unusable values.
Describe "T-LIB-PTH: normalize_path"
  BeforeEach 'setup_path_environ'

  Describe "Given: _PATH_ENVIRON holds fixed directories"
    Describe "When: normalize_path is called"
      Describe "Then: [T-01-01] - returns an accessible path in the bash form"
        It "[Normal] T-LIB-PTH-01: puts a relative path under ProjectRoot"
          When call normalize_path 'scripts/libs'
          The status should be success
          The output should eq "/c/proj/scripts/libs"
        End

        It "[Normal] T-LIB-PTH-02: converts a Windows path into a bash path"
          When call normalize_path 'W:\temp'
          The status should be success
          The output should eq "/w/temp"
        End

        It '[Normal] T-LIB-PTH-03: resolves "." and ".."'
          When call normalize_path 'a/./b/../c'
          The status should be success
          The output should eq "/c/proj/a/c"
        End

        It '[Normal] T-LIB-PTH-04: expands a leading ${NAME}'
          When call normalize_path '${ScriptRoot}/x'
          The status should be success
          The output should eq "/c/proj/runners/x"
        End
      End

      Describe "Then: [T-01-02] - rejects the path with a message and prints no path"
        It "[Error] T-LIB-PTH-05: rejects an empty path"
          When call normalize_path ''
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: "
        End

        It '[Error] T-LIB-PTH-06: rejects an unregistered ${NAME}'
          When call normalize_path '${NOPE}/x'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid environ: NOPE"
        End

        It "[Error] T-LIB-PTH-07: rejects a path outside the allowed directories"
          When call normalize_path '/etc'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /etc"
        End

        It '[Error] T-LIB-PTH-08: rejects a name holding "*"'
          When call normalize_path 'a/b*c'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: a/b*c"
        End
      End

      Describe "Then: [T-01-03] - holds at the boundaries of the directory tree"
        It '[Edge] T-LIB-PTH-09: returns ProjectRoot itself for "."'
          When call normalize_path '.'
          The status should be success
          The output should eq "/c/proj"
        End

        It '[Edge] T-LIB-PTH-10: stops ".." at the root, which is not accessible'
          When call normalize_path '/..'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /.."
        End
      End

      Describe "Then: [T-01-04] - accepts a path under a directory given by --allow"
        It "[Normal] T-LIB-PTH-16: accepts a path under the --allow directory"
          When call normalize_path '/etc/x' --allow '/etc'
          The status should be success
          The output should eq "/etc/x"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-PTH-17: accepts a path under the first of several --allow directories"
          When call normalize_path '/etc/x' --allow '/etc' --allow '/opt'
          The status should be success
          The output should eq "/etc/x"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-PTH-18: accepts a path under the second of several --allow directories"
          When call normalize_path '/opt/x' --allow '/etc' --allow '/opt'
          The status should be success
          The output should eq "/opt/x"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-19: expands a ${NAME} at the start of an --allow directory'
          When call normalize_path '/c/home/u/data/f' --allow '${HOME}/data'
          The status should be success
          The output should eq "/c/home/u/data/f"
          The stderr should eq ""
        End

        It "[Normal] T-LIB-PTH-11: keeps the default directories with --allow"
          When call normalize_path 'scripts' --allow '/etc'
          The status should be success
          The output should eq "/c/proj/scripts"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-01-05] - allows the .config directory of HOME by default"
        It '[Normal] T-LIB-PTH-20: accepts a path under HOME/.config'
          When call normalize_path '${HOME}/.config/x'
          The status should be success
          The output should eq "/c/home/u/.config/x"
          The stderr should eq ""
        End
      End

      Describe "Then: [T-01-06] - rejects a path outside the allowed directories"
        It '[Error] T-LIB-PTH-21: rejects a path directly under HOME other than .config'
          When call normalize_path '${HOME}/.ssh'
          The status should be failure
          The output should eq ""
          The stderr should eq 'Error: path not accessible: ${HOME}/.ssh'
        End

        It "[Error] T-LIB-PTH-22: rejects a path outside both the default and the --allow directories"
          When call normalize_path '/var/x' --allow '/etc'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /var/x"
        End
      End

      Describe "Then: [T-01-07] - rejects invalid arguments"
        It "[Error] T-LIB-PTH-23: rejects --allow without a value"
          When call normalize_path 'scripts' --allow
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid argument: --allow"
        End

        It "[Error] T-LIB-PTH-24: rejects a directory given without --allow"
          When call normalize_path '/etc/x' '/etc'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid argument: /etc"
        End

        It "[Error] T-LIB-PTH-25: rejects an extra argument after --allow and its directory"
          When call normalize_path '/etc/x' --allow '/etc' '/opt'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid argument: /opt"
        End
      End

      Describe "Then: [T-01-08] - holds at the limits of the allowed directories"
        It "[Edge] T-LIB-PTH-26: adds nothing for an empty --allow value"
          When call normalize_path '/etc/x' --allow ''
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /etc/x"
        End

        It "[Edge] T-LIB-PTH-12: fails for an invalid --allow value although the path is in a default directory"
          When call normalize_path 'scripts' --allow 'sub'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: invalid path: sub"
        End

        It "[Edge] T-LIB-PTH-27: rejects a sibling directory sharing the first part of the name"
          When call normalize_path '/c/projX' --allow '/c/proj'
          The status should be failure
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/projX"
        End
      End

      Describe 'Then: [T-01-09] - accepts a Windows short name with "~" in the middle of a name'
        It '[Normal] T-LIB-PTH-28: accepts a short directory name in a Windows path'
          When call normalize_path 'W:\temp\RUNNER~1\x'
          The status should be success
          The output should eq "/w/temp/RUNNER~1/x"
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-29: accepts a short file name with an extension'
          When call normalize_path 'ABCDEF~1.TXT'
          The status should be success
          The output should eq "/c/proj/ABCDEF~1.TXT"
          The stderr should eq ""
        End
      End

      Describe 'Then: [T-01-10] - accepts "~" as the last character of a name'
        It '[Edge] T-LIB-PTH-30: accepts a name ending with "~"'
          When call normalize_path 'backup~'
          The status should be success
          The output should eq "/c/proj/backup~"
          The stderr should eq ""
        End
      End

      Describe 'Then: [T-01-11] - reads a leading "~" of a name literally'
        It '[Normal] T-LIB-PTH-31: accepts "~" alone as a name'
          When call normalize_path '~'
          The status should be success
          The output should eq '/c/proj/~'
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-32: accepts "~user" as a directory name'
          When call normalize_path '~user/x'
          The status should be success
          The output should eq '/c/proj/~user/x'
          The stderr should eq ""
        End

        It '[Normal] T-LIB-PTH-33: accepts "~" at the start of a later name'
          When call normalize_path 'a/~b'
          The status should be success
          The output should eq '/c/proj/a/~b'
          The stderr should eq ""
        End
      End

      Describe 'Then: [T-01-12] - rejects a non-ASCII name holding "~"'
        It '[Error] T-LIB-PTH-34: rejects a non-ASCII letter before "~"'
          When call normalize_path $'a/\xc3\xa9~1'
          The status should eq 1
          The output should eq ""
          The stderr should eq $'Error: path not accessible: a/\xc3\xa9~1'
        End
      End
    End
  End

  Describe "Given: a directory written in a form that only the removed bash form read"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-07] - does not accept it"
        It '[Error] T-LIB-PTH-41: rejects an uppercase drive directory /C/'
          When call normalize_path '/C/proj/a'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /C/proj/a"
        End

        It '[Error] T-LIB-PTH-42: rejects a drive --allow that this shell does not convert'
          use_plain_uname
          When call normalize_path '/c/etc/x' --allow 'C:/etc'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/etc/x"
        End
      End
    End
  End

  Describe "Given: an --allow directory holding \"..\""
    Describe "When: normalize_path is called with a path under what \"..\" leads to"
      Describe "Then: [T-06-08] - fails on the directory"
        It '[Error] T-LIB-PTH-43: does not resolve ".." of an allowed directory'
          When call normalize_path '/no-such-deckrd-dir/b/f' --allow '/no-such-deckrd-dir/a/../b'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /no-such-deckrd-dir/a/../b"
        End
      End
    End
  End

  Describe "Given: names holding characters inside and outside the allow-list"
    Describe "When: normalize_path is called"
      Describe "Then: [T-06-09] - rejects a character outside the allow-list"
        Parameters
          "01" '"*"' 'a*b'
          "02" '"?"' 'a?b'
          "03" '";" and "&"' 'a;b&c'
          "04" '"$" and a backquote' 'a$(b)`c`'
          "05" 'quotes' "a'b\"c"
          "06" 'a tab' $'a\tb'
          "07" 'Japanese' '資料'
          "08" 'brackets' 'x[1]'
          "09" 'a space' 'a b'
        End

        It "[Error] T-LIB-PTH-44-$1: rejects $2"
          When call normalize_path "/c/proj/$3" --allow "/c/proj"
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: path not accessible: /c/proj/$3"
        End
      End

      Describe "Then: [T-06-10] - accepts every character of the allow-list"
        It '[Normal] T-LIB-PTH-45: accepts "+_.~:()-" in a directory and a name'
          When call normalize_path '/c/proj/a+_.~:()-/f' --allow '/c/proj/a+_.~:()-'
          The status should be success
          The output should eq '/c/proj/a+_.~:()-/f'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-06-12] - accepts \"@\" in a directory and a name"
        It '[Normal] T-LIB-PTH-47: accepts a path under node_modules/@types'
          When call normalize_path '/c/proj/node_modules/@types/a@b.ts' --allow '/c/proj/node_modules/@types'
          The status should be success
          The output should eq '/c/proj/node_modules/@types/a@b.ts'
          The stderr should eq ""
        End
      End

      Describe "Then: [T-06-11] - fails on an --allow directory holding another character"
        It '[Error] T-LIB-PTH-46: does not read "*" of an --allow directory as a pattern'
          When call normalize_path '/c/proj/abc/f' --allow '/c/proj/a*'
          The status should eq 1
          The output should eq ""
          The stderr should eq "Error: invalid path: /c/proj/a*"
        End
      End
    End
  End
End
