#!/usr/bin/env bash
# src: runners/__tests__/unit/run-textlint.unit.spec.sh
# @(#) : BDD unit tests for runners/run-textlint.sh main()
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/__tests__/lint_runner_helper.sh"

_LINT_RUNNER="${SHELLSPEC_PROJECT_ROOT}/runners/run-textlint.sh"
_LINT_COMMAND='textlint'
_LINT_CONFIG='textlintrc.yaml'

# @description Run main() with a README.md and a failing rg
# @arg $@ Arguments passed to main
_txl_run_main_rg_fails() {
  _lint_touch README.md
  _lint_run_main_rg_fails "$@"
}

# textlint arguments expected before the targets, for the config the specs create
_TXL_BASE_ARGS='[--config][<tmp>/project/configs/textlintrc.yaml][--cache][--cache-location][.cache/textlint/textlintcache]'

Describe "T-RUN-TXL: run-textlint.sh main()"
  BeforeEach '_lint_setup'
  AfterEach '_lint_teardown'

  Describe "Given: a config file is available"
    Describe "When: main is called without a path"
      Describe "Then: [T-01-01-01] - the default glob is linted"
        It "[Normal] T-RUN-TXL-01: textlint receives the files of the default glob"
          _lint_touch README.md docs/guide.md
          When call _lint_run_main
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md][./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with an existing path"
      Describe "Then: [T-01-01-02] - a directory is linted as its md files"
        It "[Normal] T-RUN-TXL-02: textlint receives the directory's md files"
          _lint_touch README.md docs/guide.md
          When call _lint_run_main docs
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with a gitignored file named directly"
      Describe "Then: [T-01-01-04] - the named file is linted"
        It "[Normal] T-RUN-TXL-16: textlint receives the gitignored file as named"
          _lint_gitignore draft.md
          _lint_touch draft.md
          When call _lint_run_main draft.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[draft.md]"
        End
      End
    End

    Describe "When: main is called with two named files and an exclusion matching one"
      Describe "Then: [T-01-06-02] - the excluded file is absent from the arguments"
        It "[Normal] T-RUN-TXL-08: textlint receives only the file that is not excluded"
          _lint_touch README.md CHANGELOG.md
          When call _lint_run_main CHANGELOG.md README.md '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md]"
        End
      End
    End

    Describe "When: main is called with --fix and an exclusion"
      Describe "Then: [T-01-01-07] - the option is kept and the excluded file is not passed"
        It "[Normal] T-RUN-TXL-17: textlint receives --fix and the surviving file"
          _lint_touch README.md CHANGELOG.md
          When call _lint_run_main --fix '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--fix][./README.md]"
        End
      End
    End

    Describe "When: main is called with a path that does not exist"
      Describe "Then: [T-01-02-01] - it fails without running textlint"
        It "[Error] T-RUN-TXL-03: exit 1 with a path-not-found message"
          When call _lint_run_main no-such-dir/none.md
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: no-such-dir/none.md'
        End
      End
    End

    Describe "When: main is called with a glob that matches nothing"
      Describe "Then: [T-01-02-02] - it fails without running textlint"
        It "[Error] T-RUN-TXL-18: exit 1 with a no-files message"
          When call _lint_run_main 'docs/**/*.md'
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: no files to lint'
        End
      End
    End

    Describe "When: main is called with an exclusion and a path that does not exist"
      Describe "Then: [T-01-02-01] - it fails on the nonexistent path"
        It "[Error] T-RUN-TXL-09: exit 1 naming the nonexistent path, not the exclusion"
          When call _lint_run_main '!CHANGELOG.md' no-such-dir/none.md
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: no-such-dir/none.md'
        End
      End
    End
  End

  Describe "Given: a config file is available (edge arguments)"
    Describe "When: main is called with an empty string"
      Describe "Then: [T-01-03-01] - it is treated as a nonexistent path"
        It "[Edge] T-RUN-TXL-05: exit 1 with an empty path in the message"
          When call _lint_run_main ''
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: path not found: '
        End
      End
    End

    Describe "When: main is called with a glob pattern"
      Describe "Then: [T-01-01-03] - its matches are linted without the gitignored file"
        It "[Normal] T-RUN-TXL-06: textlint receives the matching files that git does not ignore"
          _lint_gitignore draft.md
          _lint_touch docs/guide.md docs/draft.md
          When call _lint_run_main 'docs/**/*.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with only an exclusion"
      Describe "Then: [T-01-06-01] - the default glob is linted without the excluded file"
        It "[Normal] T-RUN-TXL-10: textlint receives the surviving files as literal paths"
          _lint_touch README.md CHANGELOG.md docs/guide.md
          When call _lint_run_main '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md][./docs/guide.md]"
        End
      End
    End

    Describe "When: main is called with a '!(...)' exclusion"
      Describe "Then: [T-01-06-03] - the files matching the group are excluded"
        It "[Edge] T-RUN-TXL-12: textlint receives the default glob's files without CHANGELOG*.md"
          _lint_touch README.md CHANGELOG.md CHANGELOG-old.md
          When call _lint_run_main '!(CHANGELOG)*.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[./README.md]"
        End
      End
    End

    Describe "When: main is called with exclusions that leave no file"
      Describe "Then: [T-01-06-04] - it fails without running textlint"
        It "[Error] T-RUN-TXL-13: exit 1 with a no-files message"
          _lint_touch CHANGELOG.md
          When call _lint_run_main CHANGELOG.md '!CHANGELOG.md'
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: no files to lint'
        End
      End
    End

    Describe "When: main is called with an exclusion and rg fails"
      Describe "Then: [T-01-06-05] - it fails without running textlint"
        It "[Error] T-RUN-TXL-14: exit 1 with rg's error message"
          When call _txl_run_main_rg_fails README.md '!CHANGELOG.md'
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: rg --files with exclusions failed (exit 2)'
        End
      End
    End

    Describe "When: main is called without an exclusion and rg fails"
      Describe "Then: [T-01-02-04] - it fails without running textlint"
        It "[Error] T-RUN-TXL-19: exit 1 with rg's error message"
          When call _txl_run_main_rg_fails
          The status should eq 1
          The output should eq ''
          The error should eq 'Error: rg --files in . failed (exit 2)'
        End
      End
    End

    Describe "When: main is called with an exclusion and a named symlink"

      Describe "Then: [T-01-07-14] - it fails without running textlint"
        It "[Error] T-RUN-TXL-15: exit 1 with an Error: naming the symlink"
          _lint_touch README.md
          ln -s README.md "${_LINT_TMP}/work/link.md"
          Skip if 'symlinks cannot be created' [ ! -L "${_LINT_TMP}/work/link.md" ]
          When call _lint_run_main link.md README.md '!CHANGELOG.md'
          The status should eq 1
          The output should eq ''
          The error should eq "Error: file cannot be matched against '!' exclusions: link.md"
        End
      End
    End

    Describe "When: main is called with a file outside the working directory"
      Describe "Then: [T-01-03-01] - the file is linted as named"
        It "[Edge] T-RUN-TXL-20: textlint receives ../outside.md"
          : > "${_LINT_TMP}/outside.md"
          When call _lint_run_main ../outside.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[../outside.md]"
        End
      End
    End

    Describe "When: main is called with a file named by its absolute path"
      Describe "Then: [T-01-03-02] - the file is linted as named"
        It "[Edge] T-RUN-TXL-21: textlint receives the absolute path"
          : > "${_LINT_TMP}/outside.md"
          When call _lint_run_main "${_LINT_TMP}/outside.md"
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[<tmp>/outside.md]"
        End
      End
    End

    Describe "When: main is called with '-'"
      Describe "Then: [T-01-03-04] - stdin is not resolved"
        It "[Edge] T-RUN-TXL-23: textlint receives '-' only"
          _lint_touch README.md
          When call _lint_run_main -
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[-]"
        End
      End
    End

    Describe "When: main is called with --stdin in a tree with no md files"
      Describe "Then: [T-01-03-09] - no file is resolved"
        It "[Edge] T-RUN-TXL-27: textlint receives the arguments as given and no file"
          When call _lint_run_main --stdin --stdin-filename draft.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--stdin][--stdin-filename][draft.md]"
        End
      End
    End

    Describe "When: main is called with a file listed in .textlintignore"
      Describe "Then: [T-01-03-05] - ignoring it is left to textlint"
        It "[Edge] T-RUN-TXL-24: textlint receives the file and no overriding option"
          _lint_touch skip.md
          echo skip.md > "${_LINT_TMP}/work/.textlintignore"
          When call _lint_run_main skip.md
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[skip.md]"
        End
      End
    End

    Describe "When: main is called with a file whose name has glob characters"
      Describe "Then: [T-01-03-06] - the name reaches textlint as a glob matching that file"
        Parameters
          'a[1].md'   'a[[]1].md'
          'd@(e).md'  'd@[(]e).md'
        End

        It "[Edge] T-RUN-TXL-25: textlint receives $2 for $1"
          : > "${_LINT_TMP}/work/$1"
          When call _lint_run_main "$1"
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[$2]"
        End
      End
    End

    Describe "When: main is called with a file whose name has '{'"
      Describe "Then: [T-01-03-08] - it fails without running textlint"
        It "[Error] T-RUN-TXL-26: exit 1 naming the file, because no pattern matches only it"
          _lint_touch 'a{b}.md' 'a b}.md'
          When call _lint_run_main --fix 'a{b}.md'
          The status should eq 1
          The output should eq ''
          The error should eq "Error: path contains '{', which cannot be passed to textlint as a literal path: a{b}.md"
        End
      End
    End

    Describe "When: main is called with option-like arguments"
      Describe "Then: [T-01-03-03] - the option value is not treated as a path"
        It "[Edge] T-RUN-TXL-07: textlint receives '--format json' and the files of the default glob"
          _lint_touch README.md
          When call _lint_run_main --format json
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--format][json][./README.md]"
        End
      End
    End

    Describe "When: main is called with an option that takes a separate value"
      Describe "Then: [T-01-03-03] - the value is not treated as a path"
        Parameters
          '-f'
          '-c'
          '--config'
          '--ignore-path'
          '--stdin-filename'
          '-o'
          '--output-file'
          '--plugin'
          '--rule'
          '--preset'
          '--rulesdir'
          '--cache-location'
          '--rules-base-directory'
        End

        It "[Edge] T-RUN-TXL-22: textlint receives '$1 docs' as option and value, then the default files"
          _lint_touch README.md
          When call _lint_run_main "$1" docs
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[$1][docs][./README.md]"
        End
      End
    End

    Describe "When: main is called with option-like arguments and an exclusion"
      Describe "Then: [T-01-03-02] - the exclusion applies to the default glob"
        It "[Edge] T-RUN-TXL-11: textlint receives '--format json' and the surviving files, not the exclusion"
          _lint_touch README.md CHANGELOG.md
          When call _lint_run_main --format json '!CHANGELOG.md'
          The status should be success
          The output should eq "${_TXL_BASE_ARGS}[--format][json][./README.md]"
        End
      End
    End
  End

  Describe "Given: no config file is available"
    BeforeEach '_lint_remove_configs'

    Describe "When: main is called without a path"
      Describe "Then: [T-01-02-02] - textlint is not run"
        It "[Error] T-RUN-TXL-04: returns 78 with the file name"
          HOME="${_LINT_TMP}/home"
          XDG_CONFIG_HOME=''
          _lint_touch README.md
          When call _lint_run_main
          The status should eq 78
          The output should eq ''
          The error should eq 'Error: config file not found: textlintrc.yaml'
        End
      End
    End
  End
End
