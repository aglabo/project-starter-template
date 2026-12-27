#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/get-filelist.lib.resolve-lint-filelist.exclusions.unit.spec.sh
# @(#) : BDD unit tests for the exclusions of resolve_lint_filelist() of get-filelist.lib.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# --- internal helpers ---
# @description Run resolve_lint_filelist in a subshell, with the search root as the working directory
# @arg $@ Lint arguments, including '!' exclusions
# @stdout One LINT_FILES element per line
gfl_run_excluding() {
  (
    cd "${_RGS_TMP}/root" || exit 99
    # shellcheck disable=SC1090
    . "$_GFL_LIB"
    resolve_lint_filelist '' "$@" || exit $?
    printf '%s\n' "${LINT_FILES[@]}"
  )
}

# --- test body ---
#
# Resolves lint runner arguments (files, directories, globs, '!' exclusions) into LINT_FILES.
#
Describe 'T-LIB-RLF: resolve_lint_filelist()'
  AfterEach '_rgs_teardown'

  # A search root without a git work tree of its own
  Describe 'Fixture: plain search root'
    BeforeEach 'gfl_setup'

    Describe "Given: a search root with markdown files (T-01-05-02)"
      Describe "When: resolve_lint_filelist is called with **/*.md !CHANGELOG.md"
        Describe "Then: [T-01-05-02] - a same-named file in a subdirectory is kept"
          It "[Edge] T-LIB-RLF-44: a same-named file in a subdirectory is kept"
            gfl_make_files README.md CHANGELOG.md sub/CHANGELOG.md
            When call gfl_run_excluding '**/*.md' '!CHANGELOG.md'
            The status should be success
            The line 1 of output should eq "./README.md"
            The line 2 of output should eq "./sub/CHANGELOG.md"
            The lines of output should eq 2
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-05-03)"
      Describe "When: resolve_lint_filelist is called with **/*.md !(CHANGELOG|HISTORY)*.md"
        Describe "Then: [T-01-05-03] - every alternative of the group is excluded"
          It "[Normal] T-LIB-RLF-45: every alternative of the group is excluded"
            gfl_make_files README.md CHANGELOG.md CHANGELOG-old.md HISTORY.md
            When call gfl_run_excluding '**/*.md' '!(CHANGELOG|HISTORY)*.md'
            The status should be success
            The output should eq "./README.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-05-05)"
      Describe "When: resolve_lint_filelist is called with docs README.md !docs/CHANGELOG.md"
        Describe "Then: [T-01-05-05] - the files of the directory and the named file are listed"
          It "[Normal] T-LIB-RLF-46: the files of the directory and the named file are listed"
            gfl_make_files README.md docs/guide.md docs/sub/deep.md docs/CHANGELOG.md
            When call gfl_run_excluding docs README.md '!docs/CHANGELOG.md'
            The status should be success
            The line 1 of output should eq "./README.md"
            The line 2 of output should eq "./docs/guide.md"
            The line 3 of output should eq "./docs/sub/deep.md"
            The lines of output should eq 3
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-05-06)"
      Describe "When: resolve_lint_filelist is called with *.md !CHANGELOG.md"
        Describe "Then: [T-01-05-06] - files in subdirectories are not matched"
          It "[Edge] T-LIB-RLF-47: files in subdirectories are not matched"
            gfl_make_files README.md CHANGELOG.md docs/guide.md
            When call gfl_run_excluding '*.md' '!CHANGELOG.md'
            The status should be success
            The output should eq "./README.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-05-08)"
      # @description Run resolve_lint_filelist on a named file with a stub rg first on PATH
      # @arg $1 string Body of the stub rg script
      gfl_run_excluding_stub() {
        gfl_make_files README.md
        _rgs_write_stub "$1"
        PATH="${_RGS_TMP}/bin:${PATH}" gfl_run_excluding README.md '!CHANGELOG.md'
      }

      Describe "When: the exclusion walk rg exits 2"
        Describe "Then: [T-01-05-08] - resolve_lint_filelist fails with rg's status"
          It "[Error] T-LIB-RLF-48: exit 2, empty stdout, Error: on stderr"
            When call gfl_run_excluding_stub 'exit 2'
            The status should eq 2
            The output should eq ""
            The error should include "Error:"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-01)"
      Describe "When: resolve_lint_filelist is called with a&b !CHANGELOG.md"
        Describe "Then: [T-01-07-01] - the files of a directory named a&b are listed"
          It "[Edge] T-LIB-RLF-49: the files of a directory named a&b are listed"
            gfl_make_files 'a&b/guide.md'
            When call gfl_run_excluding 'a&b' '!CHANGELOG.md'
            The status should be success
            The output should eq "./a&b/guide.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-02)"
      # "|" is not a legal file name on Windows, so the prefixing is tested without a directory
      Describe "When: _print_prefixed is called with the prefix a|b/"
        Describe "Then: [T-01-07-02] - the prefix is printed as it is"
          It "[Edge] T-LIB-RLF-50: the prefix a|b/ is printed as it is"
            When call _print_prefixed 'a|b/' 'guide.md'
            The status should be success
            The output should eq "a|b/guide.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-03)"
      Describe "When: resolve_lint_filelist is called with docs// !CHANGELOG.md"
        Describe "Then: [T-01-07-03] - the files of the directory are listed"
          It "[Edge] T-LIB-RLF-51: the files of the directory are listed"
            gfl_make_files docs/guide.md
            When call gfl_run_excluding docs// '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-04)"
      Describe "When: resolve_lint_filelist is called with docs\sub !CHANGELOG.md"
        Describe "Then: [T-01-07-04] - the files of the directory are listed"
          It "[Edge] T-LIB-RLF-52: the files of the directory are listed"
            gfl_make_files docs/sub/deep.md
            When call gfl_run_excluding 'docs\sub' '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/sub/deep.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-05)"
      Describe "When: resolve_lint_filelist is called with docs\guide.md !CHANGELOG.md"
        Describe "Then: [T-01-07-05] - the named file is listed"
          It "[Edge] T-LIB-RLF-53: the named file is listed"
            gfl_make_files docs/guide.md
            When call gfl_run_excluding 'docs\guide.md' '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-06)"
      Describe "When: resolve_lint_filelist is called with docs//guide.md !CHANGELOG.md"
        Describe "Then: [T-01-07-06] - the named file is listed"
          It "[Edge] T-LIB-RLF-54: the named file is listed"
            gfl_make_files docs/guide.md
            When call gfl_run_excluding docs//guide.md '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-07)"
      Describe "When: resolve_lint_filelist is called with docs/./guide.md !CHANGELOG.md"
        Describe "Then: [T-01-07-07] - the named file is listed"
          It "[Edge] T-LIB-RLF-55: the named file is listed"
            gfl_make_files docs/guide.md
            When call gfl_run_excluding docs/./guide.md '!CHANGELOG.md'
            The status should be success
            The output should eq "./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-08)"
      Describe "When: resolve_lint_filelist is called with readme.md !CHANGELOG.md"
        Describe "Then: [T-01-07-08] - exit non-zero with an Error: naming the argument"
          It "[Error] T-LIB-RLF-56: exit non-zero with an Error: naming the argument"
            gfl_make_files README.md
            When call gfl_run_excluding readme.md '!CHANGELOG.md'
            The status should be failure
            The output should eq ''
            # The wording depends on whether the file system ignores case
            The error should start with 'Error: '
            The error should end with ': readme.md'
          End
        End
      End
    End

    Describe "Given: a named file that rg lists under another spelling (T-01-07-10)"
      # @description Run resolve_lint_filelist on readme.md with a stub rg that lists README.md,
      #   which is what a case-insensitive file system gives: -f succeeds, the listing differs
      gfl_run_excluding_case_variant() {
        gfl_make_files readme.md
        _rgs_write_stub 'echo README.md'
        PATH="${_RGS_TMP}/bin:${PATH}" gfl_run_excluding readme.md '!CHANGELOG.md'
      }

      Describe "When: the file exists as named but the listing spells it differently"
        Describe "Then: [T-01-07-10] - it fails instead of dropping the file"
          It "[Error] T-LIB-RLF-57: exit non-zero with an Error: naming the file"
            When call gfl_run_excluding_case_variant
            The status should be failure
            The output should eq ""
            The error should eq "Error: file cannot be matched against '!' exclusions: readme.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-11)"
      Describe "When: resolve_lint_filelist is called with ignored.md README.md !CHANGELOG.md"
        Describe "Then: [T-01-07-11] - the gitignored named file is listed"
          It "[Edge] T-LIB-RLF-58: the gitignored named file is listed"
            gfl_make_files README.md ignored.md .git/.keep; echo ignored.md > "${_RGS_TMP}/root/.gitignore"
            When call gfl_run_excluding ignored.md README.md '!CHANGELOG.md'
            The status should be success
            The line 1 of output should eq "./README.md"
            The line 2 of output should eq "./ignored.md"
            The lines of output should eq 2
          End
        End
      End
    End

    Describe "Given: a search root with markdown files and a broken sort (T-01-07-12)"
      # @description Run resolve_lint_filelist with a sort stub that exits 3 first on PATH
      gfl_run_excluding_failing_sort() {
        gfl_make_files README.md
        mkdir -p "${_RGS_TMP}/sortbin"
        printf '#!/bin/sh\ncat > /dev/null\nexit 3\n' > "${_RGS_TMP}/sortbin/sort"
        chmod +x "${_RGS_TMP}/sortbin/sort"
        PATH="${_RGS_TMP}/sortbin:${PATH}" gfl_run_excluding README.md '!CHANGELOG.md'
      }

      Describe "When: sort exits 3"
        Describe "Then: [T-01-07-12] - resolve_lint_filelist fails with sort's status"
          It "[Error] T-LIB-RLF-59: exit 3, empty stdout"
            When call gfl_run_excluding_failing_sort
            The status should eq 3
            The output should eq ""
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-07-13)"
      Describe "When: resolve_lint_filelist is called with ./ !CHANGELOG.md"
        Describe "Then: [T-01-07-13] - the files under the working directory are listed"
          It "[Edge] T-LIB-RLF-60: the files under the working directory are listed"
            gfl_make_files README.md CHANGELOG.md
            When call gfl_run_excluding ./ '!CHANGELOG.md'
            The status should be success
            The output should eq "./README.md"
          End
        End
      End
    End

    Describe "Given: a search root with a markdown file under node_modules (T-01-08-01)"
      # @description Run resolve_lint_filelist with a pass-through rg that records
      #   what the --no-ignore walks list, then print the distinct recorded paths
      # @arg $1 string A file to create besides README.md, relative to the search root
      # @stdout The result of resolve_lint_filelist, then one "walked: <path>" line per recorded path
      gfl_run_excluding_recording_walks() {
        gfl_make_files README.md "$1"
        local __rg __log="${_RGS_TMP}/walked.txt"
        __rg="$(command -v rg)"
        _rgs_write_stub "out=\$('${__rg}' \"\$@\"); rc=\$?
case \" \$* \" in *' --no-ignore '*) printf '%s\\n' \"\$out\" >> '${__log}' ;; esac
printf '%s\\n' \"\$out\"
exit \$rc"
        PATH="${_RGS_TMP}/bin:${PATH}" gfl_run_excluding README.md '!CHANGELOG.md' || return $?
        LC_ALL=C sort -u "$__log" | while IFS= read -r __line; do
          printf 'walked: %s\n' "$__line"
        done
      }

      Describe "When: a named file outside node_modules is resolved"
        Describe "Then: [T-01-08-01] - the walks do not enter node_modules"
          It "[Edge] T-LIB-RLF-61: nothing under node_modules/ is listed"
            When call gfl_run_excluding_recording_walks node_modules/pkg/index.md
            The status should be success
            The output should eq "./README.md
walked: README.md
walked: a/__tests__/unit/x.spec.sh"
          End
        End
      End

      Describe "When: a named file outside .git is resolved"
        Describe "Then: [T-01-08-02] - the walks do not enter .git"
          It "[Edge] T-LIB-RLF-62: nothing under .git/ is listed"
            When call gfl_run_excluding_recording_walks .git/notes/note.md
            The status should be success
            The output should eq "./README.md
walked: README.md
walked: a/__tests__/unit/x.spec.sh"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-08-03)"
      Describe "When: resolve_lint_filelist is called with node_modules/pkg/index.md README.md !CHANGELOG.md"
        Describe "Then: [T-01-08-03] - exit non-zero with an Error: naming the file"
          It "[Error] T-LIB-RLF-63: exit non-zero with an Error: naming the file"
            gfl_make_files README.md node_modules/pkg/index.md
            When call gfl_run_excluding node_modules/pkg/index.md README.md '!CHANGELOG.md'
            The status should be failure
            The output should eq ''
            The error should eq "Error: file cannot be matched against '!' exclusions: node_modules/pkg/index.md"
          End
        End
      End
    End

    Describe "Given: a search root with markdown files (T-01-08-04)"
      Describe "When: resolve_lint_filelist is called with .git/notes/note.md README.md !CHANGELOG.md"
        Describe "Then: [T-01-08-04] - exit non-zero with an Error: naming the file"
          It "[Error] T-LIB-RLF-64: exit non-zero with an Error: naming the file"
            gfl_make_files README.md .git/notes/note.md
            When call gfl_run_excluding .git/notes/note.md README.md '!CHANGELOG.md'
            The status should be failure
            The output should eq ''
            The error should eq "Error: file cannot be matched against '!' exclusions: .git/notes/note.md"
          End
        End
      End
    End
  End

  # A search root that is a git work tree with a gitignored file
  Describe 'Fixture: git work tree'
    BeforeEach 'rlf_setup'

    Describe "Given: a git work tree with markdown files and an exclusion"
      Describe "When: only an exclusion is given"
        Describe "Then: [T-71-01-02] - it is subtracted from the default glob"
          It "[Normal] T-LIB-RLF-02: the default glob's files without the excluded one"
            When call rlf_run '!CHANGELOG.md'
            The status should be success
            The output should eq "file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a git work tree, named files and an exclusion matching one"
      Describe "When: the exclusion matches the gitignored named file"
        Describe "Then: [T-71-02-02] - only that file is dropped"
          It "[Normal] T-LIB-RLF-07: README.md is left"
            When call rlf_run ignored.md README.md '!ignored.md'
            The status should be success
            The output should eq "file: ./README.md"
          End
        End
      End
    End

    Describe "Given: a git work tree, an option and an exclusion"
      Describe "When: --fix is given with the exclusion"
        Describe "Then: [T-71-03-01] - the option is kept apart and the exclusion applies"
          It "[Normal] T-LIB-RLF-10: --fix in LINT_OPTIONS, the surviving files in LINT_FILES"
            When call rlf_run --fix '!CHANGELOG.md'
            The status should be success
            The output should eq "option: --fix
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and an exclusion matching every named file"
      Describe "When: nothing survives the exclusion"
        Describe "Then: [T-71-04-03] - it fails"
          It "[Error] T-LIB-RLF-16: exit 1 with a no-files message"
            When call rlf_run README.md '!README.md'
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: no files to lint'
          End
        End
      End
    End

    Describe "Given: an rg that fails, a glob and an exclusion"
      Describe "When: the glob is resolved with the exclusion"
        Describe "Then: [T-71-04-05] - rg's failure is propagated"
          It "[Error] T-LIB-RLF-18: exit 2 with an Error: line"
            When call rlf_run_rg_fails '*.md' '!CHANGELOG.md'
            The status should eq 2
            The output should eq ''
            The error should start with 'Error: rg --files'
          End

          It "[Error] T-LIB-RLF-19: exit 2 when only the exclusion walk fails"
            _rgs_write_stub "case \" \$* \" in *' !/CHANGELOG.md '*) exit 2 ;; esac
exec '$(command -v rg)' \"\$@\""
            PATH="${_RGS_TMP}/bin:${PATH}"
            When call rlf_run '*.md' '!CHANGELOG.md'
            The status should eq 2
            The output should eq ''
            The error should eq 'Error: rg --files with exclusions failed (exit 2)'
          End
        End
      End
    End

    Describe "Given: a git work tree, a named symlink and an exclusion"
      Describe "When: the exclusion does not match the symlink"
        Describe "Then: [T-71-04-07] - it fails instead of dropping the symlink"
          It "[Error] T-LIB-RLF-21: exit 1 with an Error: naming the symlink"
            ln -s README.md "${_RGS_TMP}/root/link.md"
            Skip if 'symlinks cannot be created' [ ! -L "${_RGS_TMP}/root/link.md" ]
            When call rlf_run README.md link.md '!CHANGELOG.md'
            The status should eq 1
            The output should eq ''
            The error should eq "Error: file cannot be matched against '!' exclusions: link.md"
          End

          It "[Error] T-LIB-RLF-22: exit 1 for a named file outside the working directory"
            gfl_make_files ../outside.md
            When call rlf_run README.md ../outside.md '!CHANGELOG.md'
            The status should eq 1
            The output should eq ''
            The error should eq "Error: path outside the working directory cannot be combined with '!' exclusions: ../outside.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and an argument starting with '#'"
      Describe "When: it is given with a glob"
        Describe "Then: [T-01-03-06] - it excludes like '!', as in markdownlint-cli2"
          It "[Error] T-LIB-RLF-41: '#docs/**' removes the files under docs/"
            When call rlf_run --fix '**/*.md' '#docs/**'
            The status should be success
            The output should eq "option: --fix
file: ./CHANGELOG.md
file: ./README.md"
          End

          It "[Edge] T-LIB-RLF-42: an existing file named '#notes.md' stays a file"
            gfl_make_files '#notes.md'
            When call rlf_run '#notes.md'
            The status should be success
            The output should eq "file: #notes.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and an exclusion with extglob syntax"
      Describe "When: rg cannot express the exclusion"
        Describe "Then: [T-01-03-07] - it fails instead of excluding nothing"
          Parameters
            '!docs/@(guide).md'
            '!docs/+(guide).md'
            '!docs/?(guide).md'
            '!docs/*(guide).md'
            '!docs/!(other).md'
            '!(docs)/@(guide).md'
            '#docs/@(guide).md'
          End

          It "[Error] T-LIB-RLF-43: $1 is rejected"
            When call rlf_run --fix '**/*.md' "$1"
            The status should eq 1
            The output should eq ''
            The error should eq "Error: unsupported extglob syntax in exclusion: $1"
          End
        End
      End
    End

    Describe "Given: a git work tree, an outside directory and an exclusion"
      Describe "When: the outside directory is named with an exclusion"
        Describe "Then: [T-71-06-10] - it still fails"
          It "[Error] T-LIB-RLF-38: exit 1 with the outside-the-working-directory message"
            gfl_make_files ../docs/out.md
            When call rlf_run ../docs '!CHANGELOG.md'
            The status should eq 1
            The output should eq ''
            The error should eq "Error: path outside the working directory cannot be combined with '!' exclusions: ../docs"
          End
        End
      End
    End
  End
End
