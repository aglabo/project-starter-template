#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/get-filelist.lib.get-dirlist.unit.spec.sh
# @(#) : BDD unit tests for get_dirlist() of get-filelist.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# --- test target ---
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# --- helpers ---
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/helpers/get-filelist.helper.sh"

# --- internal helpers ---
# constants
# Line break, for the expected multi-line output of get_dirlist
_NL=$'\n'

# functions

#
# @description Make the search root a git repository with a .gitignore, which rg applies
#              only inside one. Used by the get_dirlist cases with ignored files
# @arg $1 string The .gitignore pattern
#
_make_gitignore() {
  git init -q "$_ROOT"
  printf '%s\n' "$1" > "${_ROOT}/.gitignore"
}

#
# @description Run get_dirlist in a new shell under `set -euo pipefail`, as a strict caller does
# @arg $@ Arguments of get_dirlist
# @stdout Output of get_dirlist
# @exitcode Exit code of get_dirlist, or of the command that stopped the shell
#
_strict_dirlist() {
  bash -c 'set -euo pipefail; source "$1"; shift; get_dirlist "$@"' _ \
    "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh" "$@"
}

# Responsibility of get_dirlist(): list the directories under a root whose own name
# matches a glob, among those holding a file rg lists
Describe "T-WDV-GDL: get_dirlist()"
  BeforeEach '_setup'
  AfterEach '_cleanup'

  # --- test body ---
  Describe "Given: a matching directory name in two packages"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-01] - each matching directory is listed once"
        It "[Normal] T-WDV-GDL-01: lists a directory whose files are direct or only in subdirectories"
          _make_files pkg/__tests__/unit/a.txt pkg/__tests__/unit/b.txt lib/__tests__/c.txt
          When call get_dirlist "$_ROOT" '__tests__'
          The status should equal 0
          The output should equal "./lib/__tests__${_NL}./pkg/__tests__"
        End
      End
    End
  End

  Describe "Given: directory names sharing a prefix"
    Describe "When: the name glob ends with *"
      Describe "Then: [T-01-01] - * is zero or more characters"
        It "[Normal] T-WDV-GDL-02: lists the name equal to the prefix and the longer one"
          _make_files a/tests/x.txt b/tests-e2e/y.txt c/docs/z.txt
          When call get_dirlist "$_ROOT" 'tests*'
          The status should equal 0
          The output should equal "./a/tests${_NL}./b/tests-e2e"
        End
      End
    End
  End

  Describe "Given: directory names of one to three characters"
    Describe "When: the name glob holds ?"
      Describe "Then: [T-01-01] - ? is exactly one character"
        It "[Normal] T-WDV-GDL-03: lists only the two character name"
          _make_files v/a.txt v1/b.txt v10/c.txt
          When call get_dirlist "$_ROOT" 'v?'
          The status should equal 0
          The output should equal "./v1"
        End
      End
    End
  End

  Describe "Given: directory names holding the searched name as a part"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-02] - the whole name has to match"
        It "[Edge] T-WDV-GDL-04: lists only the directory of exactly that name"
          _make_files tests/a.txt my-tests/b.txt tests2/c.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./tests"
        End
      End
    End
  End

  Describe "Given: a directory nested in one whose name matches"
    Describe "When: the glob would match the path only by crossing /"
      Describe "Then: [T-01-02] - only the last segment is matched"
        It "[Edge] T-WDV-GDL-05: does not list a directory below the matching one"
          _make_files ab/cd/x.txt
          When call get_dirlist "$_ROOT" 'a*'
          The status should equal 0
          The output should equal "./ab"
        End
      End
    End
  End

  Describe "Given: a matching directory inside another matching directory"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-02] - both are listed"
        It "[Edge] T-WDV-GDL-06: lists the outer and the nested directory"
          _make_files tests/sub/tests/a.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./tests${_NL}./tests/sub/tests"
        End
      End
    End
  End

  Describe "Given: a file and a directory with the same name"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-02] - only the directory is listed"
        It "[Edge] T-WDV-GDL-07: does not list the file of that name"
          _make_files a/tests b/tests/x.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./b/tests"
        End
      End
    End
  End

  Describe "Given: a file directly under the root and one in a subdirectory"
    Describe "When: get_dirlist is called with *"
      Describe "Then: [T-01-02] - the root is not listed"
        It "[Edge] T-WDV-GDL-08: lists the subdirectory only"
          _make_files top.txt sub/a.txt
          When call get_dirlist "$_ROOT" '*'
          The status should equal 0
          The output should equal "./sub"
        End
      End
    End
  End

  Describe "Given: matching directories under an uppercase and a lowercase parent"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-02] - the output is in LC_ALL=C order"
        It "[Edge] T-WDV-GDL-09: sorts the uppercase path first"
          _make_files a/tests/x.txt Z/tests/y.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./Z/tests${_NL}./a/tests"
        End
      End
    End
  End

  Describe "Given: a matching directory holding a gitignored file and a listed file"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-01] - the directory is listed"
        It "[Normal] T-WDV-GDL-10: lists the directory for its listed file"
          _make_gitignore '*.log'
          _make_files a/tests/x.txt b/tests/y.log b/tests/z.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./a/tests${_NL}./b/tests"
        End
      End
    End
  End

  Describe "Given: a matching directory that is empty"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-02] - the empty directory is omitted"
        It "[Edge] T-WDV-GDL-11: lists only the directory holding a file"
          _make_files a/tests/x.txt
          mkdir -p "${_ROOT}/b/tests"
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: a matching directory holding only gitignored files"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-02] - that directory is omitted"
        It "[Edge] T-WDV-GDL-12: lists only the directory holding a listed file"
          _make_gitignore '*.log'
          _make_files a/tests/x.txt b/tests/y.log
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: a hidden directory whose name matches"
    Describe "When: get_dirlist is called with a glob matching it"
      Describe "Then: [T-01-03] - the hidden directory is omitted"
        It "[Edge] T-WDV-GDL-13: lists only the visible directory"
          _make_files a/tests/x.txt .tests/y.txt
          When call get_dirlist "$_ROOT" '*tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: a matching directory under a hidden directory"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-03] - the directory under it is omitted"
        It "[Edge] T-WDV-GDL-14: lists only the directory outside the hidden one"
          _make_files a/tests/x.txt .cache/tests/y.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: a node_modules directory without .gitignore"
    Describe "When: get_dirlist is called with a glob matching it"
      Describe "Then: [T-01-04] - node_modules is omitted"
        It "[Edge] T-WDV-GDL-15: lists no node_modules directory"
          _make_files a/tests/x.txt node_modules/y.txt
          When call get_dirlist "$_ROOT" '*s'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: a matching directory under node_modules without .gitignore"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-04] - the directory under node_modules is omitted"
        It "[Edge] T-WDV-GDL-16: lists only the directory outside node_modules"
          _make_files a/tests/x.txt a/node_modules/m/tests/y.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: a matching directory under a gitignored node_modules"
    Describe "When: get_dirlist is called with the name"
      Describe "Then: [T-01-04] - the directory under node_modules is omitted"
        It "[Edge] T-WDV-GDL-17: lists only the directory outside node_modules"
          _make_gitignore 'node_modules/'
          _make_files a/tests/x.txt a/node_modules/m/tests/y.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: matching directories in two packages"
    # Fixture shared by the cases below
    BeforeEach "_make_files a/tests/f.txt b/tests/f.txt"

    Describe "When: a keep filter is given"
      Describe "Then: [T-01-01] - only the matching directories remain"
        It "[Normal] T-WDV-GDL-18: lists the directory passing the keep filter"
          When call get_dirlist "$_ROOT" 'tests' 'a/'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End

    Describe "When: an exclusion is given"
      Describe "Then: [T-01-01] - the matching directories are removed"
        It "[Normal] T-WDV-GDL-19: lists the directory outside the excluded one"
          When call get_dirlist "$_ROOT" 'tests' '!b/'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End

    Describe "When: the exclusion uses backslashes"
      Describe "Then: [T-01-03] - the backslashes are read as /"
        It "[Edge] T-WDV-GDL-28: removes the directory spelled the Windows way"
          When call get_dirlist "$_ROOT" 'tests' '!b\tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: unit and e2e directories in two packages"
    Describe "When: two keep filters are given"
      Describe "Then: [T-01-01] - both have to match"
        It "[Normal] T-WDV-GDL-20: lists the directory passing both keep filters"
          _make_files a/unit/tests/f.txt a/e2e/tests/f.txt b/unit/tests/f.txt
          When call get_dirlist "$_ROOT" 'tests' 'a/' 'unit/'
          The status should equal 0
          The output should equal "./a/unit/tests"
        End
      End
    End
  End

  Describe "Given: unit, e2e and slow directories in two packages"
    Describe "When: a keep filter and two exclusions are given"
      Describe "Then: [T-01-01] - all of them are ANDed"
        It "[Normal] T-WDV-GDL-21: lists the directory passing the three filters"
          _make_files a/unit/tests/f.txt a/e2e/tests/f.txt a/slow/tests/f.txt b/unit/tests/f.txt
          When call get_dirlist "$_ROOT" 'tests' 'a/' '!e2e/' '!slow'
          The status should equal 0
          The output should equal "./a/unit/tests"
        End
      End
    End
  End

  Describe "Given: an exclusion without a pattern for get_dirlist"
    # Fixture shared by the cases below
    BeforeEach "_make_files a/tests/f.txt b/tests/f.txt"

    Describe "When: the filter is a bare !"
      Describe "Then: [T-01-02] - the filter is rejected"
        It "[Error] T-WDV-GDL-22: fails with status 2 and names the filter"
          When call get_dirlist "$_ROOT" 'tests' '!'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: exclusion filter without a pattern: !"
        End
      End
    End

    Describe "When: the filter is !./"
      Describe "Then: [T-01-02] - the filter is rejected"
        It "[Error] T-WDV-GDL-23: fails like a bare ! does"
          When call get_dirlist "$_ROOT" 'tests' '!./'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: exclusion filter without a pattern: !./"
        End
      End
    End
  End

  Describe "Given: a file in a and one in a subdirectory of b"
    Describe "When: the exclusion ends with /"
      Describe "Then: [T-01-03] - only what is below b is removed"
        It "[Edge] T-WDV-GDL-24: keeps ./b itself"
          _make_files a/f.txt b/sub/f.txt
          When call get_dirlist "$_ROOT" '*' '!b/'
          The status should equal 0
          The output should equal "./a${_NL}./b"
        End
      End
    End

    Describe "When: the exclusion has no trailing /"
      Describe "Then: [T-01-03] - b and what is below it are removed"
        It "[Edge] T-WDV-GDL-25: lists only ./a"
          _make_files a/f.txt b/sub/f.txt
          When call get_dirlist "$_ROOT" '*' '!b'
          The status should equal 0
          The output should equal "./a"
        End
      End
    End
  End

  Describe "Given: unit, e2e and slow directories in two packages"
    Describe "When: the exclusions come before the keep filter"
      Describe "Then: [T-01-03] - the order does not change the result"
        It "[Edge] T-WDV-GDL-26: lists the directory passing the three filters"
          _make_files a/unit/tests/f.txt a/e2e/tests/f.txt a/slow/tests/f.txt b/unit/tests/f.txt
          When call get_dirlist "$_ROOT" 'tests' '!slow' '!e2e/' 'a/'
          The status should equal 0
          The output should equal "./a/unit/tests"
        End
      End
    End
  End

  Describe "Given: a directory below one whose name holds a !"
    Describe "When: a filter holds a ! after its first character"
      Describe "Then: [T-01-03] - the ! is literal"
        It "[Edge] T-WDV-GDL-27: keeps the directory matching the filter"
          _make_files 'a!b/tests/f.txt' c/tests/f.txt
          When call get_dirlist "$_ROOT" 'tests' 'a!b'
          The status should equal 0
          The output should equal "./a!b/tests"
        End
      End
    End
  End

  Describe "Given: a directory whose name ends with the filtered name"
    Describe "When: the filter starts with ./"
      Describe "Then: [T-01-03] - the ./ is not part of the pattern"
        It "[Edge] T-WDV-GDL-29: lists the directory holding the pattern"
          _make_files ab/f.txt
          When call get_dirlist "$_ROOT" 'ab' './b'
          The status should equal 0
          The output should equal "./ab"
        End
      End
    End
  End

  Describe "Given: a matching directory two levels deep"
    Describe "When: the exclusion holds * before the name"
      Describe "Then: [T-01-03] - * also matches /"
        It "[Edge] T-WDV-GDL-30: removes the nested directory"
          _make_files a/x/tests/f.txt b/tests/f.txt
          When call get_dirlist "$_ROOT" 'tests' '!a*tests'
          The status should equal 0
          The output should equal "./b/tests"
        End
      End
    End
  End

  Describe "Given: parents with two and three character names"
    Describe "When: the exclusion holds ?"
      Describe "Then: [T-01-03] - ? matches one character"
        It "[Edge] T-WDV-GDL-31: removes only the directory of the two character parent"
          _make_files a1/tests/f.txt a12/tests/f.txt
          When call get_dirlist "$_ROOT" 'tests' '!a?/tests'
          The status should equal 0
          The output should equal "./a12/tests"
        End
      End
    End
  End

  Describe "Given: a matching directory and one nested below another package"
    Describe "When: the filter is anchored at the ./ prefix"
      Describe "Then: [T-01-03] - the filter is a regex on the ./-prefixed path"
        It "[Edge] T-WDV-GDL-32: lists only the directory under ./a"
          _make_files a/tests/f.txt b/a/tests/f.txt
          When call get_dirlist "$_ROOT" 'tests' '^./a'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: an empty search root"
    Describe "When: get_dirlist is called under set -euo pipefail"
      Describe "Then: [T-01-01] - nothing is printed and the call succeeds"
        It "[Edge] T-WDV-GDL-33: succeeds with empty stdout and stderr"
          When call _strict_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End
  End

  Describe "Given: no directory name matching the glob"
    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-01] - nothing is printed, not even an empty line"
        It "[Edge] T-WDV-GDL-34: succeeds with empty stdout and stderr"
          _make_files a/tests/x.txt
          When call get_dirlist "$_ROOT" 'nomatch'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End
  End

  Describe "Given: matching directories in two packages"
    # Fixture shared by the cases below
    BeforeEach "_make_files a/tests/x.txt b/tests/y.txt"

    Describe "When: one exclusion matches every directory"
      Describe "Then: [T-01-02] - nothing is printed, not even an empty line"
        It "[Edge] T-WDV-GDL-35: succeeds with empty stdout and stderr"
          When call get_dirlist "$_ROOT" 'tests' '!tests'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End

    Describe "When: further filters follow the exclusion that matched every directory"
      Describe "Then: [T-01-02] - nothing is printed, not even an empty line"
        It "[Edge] T-WDV-GDL-36: succeeds with empty stdout and stderr"
          When call get_dirlist "$_ROOT" 'tests' '!tests' 'a/' '!b/'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End
  End

  Describe "Given: a search root that does not exist"
    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-01] - the root is reported"
        It "[Error] T-WDV-GDL-37: fails with status 2 and names the root"
          When call get_dirlist "${_ROOT}/missing" '__tests__'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: cannot enter search root: ${_ROOT}/missing"
        End
      End
    End
  End

  Describe "Given: a search root that is a regular file"
    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-02] - the root is reported"
        It "[Edge] T-WDV-GDL-38: fails with status 2 and names the root"
          _make_files plain
          When call get_dirlist "${_ROOT}/plain" '__tests__'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should equal "Error: cannot enter search root: ${_ROOT}/plain"
        End
      End
    End
  End

  Describe "Given: an rg whose file listing prints a path and fails"
    # Stub of `rg`: the listing fails after printing, so no partial list may come out
    # shellcheck disable=SC2329 # invoked by the library
    rg() {
      [[ $1 == --files ]] || { command rg "$@"; return; }
      printf 'a/tests/x.txt\n'
      return 2
    }

    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-01] - the rg failure is reported"
        It "[Error] T-WDV-GDL-39: fails with the status of rg and lists nothing"
          _make_files a/tests/x.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 2
          The entire stdout should equal ""
          The stderr should include "Error:"
          The stderr should include "failed (exit 2)"
        End
      End
    End
  End

  Describe "Given: an rg that is not installed"
    # Stub of `rg`: what the shell returns for a missing command
    rg() {
      return 127
    }

    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-01] - the rg failure is reported"
        It "[Error] T-WDV-GDL-40: fails with status 127 and lists nothing"
          _make_files a/tests/x.txt
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 127
          The entire stdout should equal ""
          The stderr should include "Error:"
          The stderr should include "failed (exit 127)"
        End
      End
    End
  End

  Describe "Given: an exclusion that rg cannot parse for get_dirlist"
    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-02] - the rg failure is reported"
        It "[Error] T-WDV-GDL-41: fails with the status of rg and lists nothing"
          _make_files a/tests/x.txt
          When call get_dirlist "$_ROOT" 'tests' '!('
          The status should equal 2
          The entire stdout should equal ""
          The stderr should include "Error: rg filter"
        End
      End
    End
  End

  Describe "Given: a search root without a file"
    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-03] - rg status 1 is not a failure"
        It "[Edge] T-WDV-GDL-42: succeeds with empty stdout and stderr"
          When call get_dirlist "$_ROOT" 'tests'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End
  End

  Describe "Given: a keep filter matching no directory"
    Describe "When: get_dirlist is called"
      Describe "Then: [T-01-03] - rg status 1 is not a failure"
        It "[Edge] T-WDV-GDL-43: succeeds with empty stdout and stderr"
          _make_files a/tests/x.txt
          When call get_dirlist "$_ROOT" 'tests' 'zzz'
          The status should equal 0
          The entire stdout should equal ""
          The entire stderr should equal ""
        End
      End
    End
  End

  Describe "Given: one-character directory names and a name written in [ ]"
    # Fixture shared by the cases below
    BeforeEach "_make_files a/f.txt b/f.txt c/f.txt '[id]/f.txt' i/f.txt"

    Describe "When: the name glob holds [ab]"
      Describe "Then: [T-01-02] - [...] is a character class"
        It "[Edge] T-WDV-GDL-44: lists the directories a and b"
          When call get_dirlist "$_ROOT" '[ab]'
          The status should equal 0
          The output should equal "./a${_NL}./b"
        End
      End
    End

    Describe "When: the [ and ] are escaped"
      Describe "Then: [T-01-02] - both are literal"
        It "[Edge] T-WDV-GDL-45: lists the directory [id]"
          When call get_dirlist "$_ROOT" '\[id\]'
          The status should equal 0
          The output should equal "./[id]"
        End
      End
    End
  End

  Describe "Given: an exported CDPATH naming another directory of the same name"
    Describe "When: the search root is relative"
      Describe "Then: [T-01-03] - the root under the working directory is listed"
        It "[Edge] T-WDV-GDL-46: lists the directories of that root only"
          _make_files pkg/a/tests/f.txt decoy/pkg/b/tests/f.txt
          When call _with_cdpath get_dirlist pkg 'tests'
          The status should equal 0
          The output should equal "./a/tests"
        End
      End
    End
  End

  Describe "Given: a directory written in [ ] and directories a class would match, for filters"
    # Fixture shared by the cases below
    BeforeEach "_make_files '[id]/tests/f.txt' i/tests/f.txt d/tests/f.txt"

    Describe "When: the exclusion holds \\[ and \\]"
      Describe "Then: [T-01-03] - the brackets are literal"
        It "[Edge] T-WDV-GDL-47: removes only the directory below [id]"
          When call get_dirlist "$_ROOT" 'tests' '!\[id\]'
          The status should equal 0
          The output should equal "./d/tests${_NL}./i/tests"
        End
      End
    End

    Describe "When: the keep filter holds \\[ and \\]"
      Describe "Then: [T-01-03] - the brackets are literal"
        It "[Edge] T-WDV-GDL-48: lists only the directory below [id]"
          When call get_dirlist "$_ROOT" 'tests' '\[id\]'
          The status should equal 0
          The output should equal "./[id]/tests"
        End
      End
    End

    Describe "When: the keep filter holds an unescaped [id]"
      Describe "Then: [T-01-03] - it is a character class"
        It "[Edge] T-WDV-GDL-49: lists the directories below i and d"
          When call get_dirlist "$_ROOT" 'tests' '/[id]/'
          The status should equal 0
          The output should equal "./d/tests${_NL}./i/tests"
        End
      End
    End
  End
End
