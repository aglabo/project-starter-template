#!/usr/bin/env bash
# src: runners/libs/__tests__/unit/get-filelist.lib.resolve-lint-filelist.targets.unit.spec.sh
# @(#) : BDD unit tests for the files, directories and globs that resolve_lint_filelist() resolves
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/__tests__/spec_helper.sh"
Include "${SHELLSPEC_PROJECT_ROOT}/runners/libs/get-filelist.lib.sh"

# --- test body ---
#
# Resolves lint runner arguments (files, directories, globs, '!' exclusions) into LINT_FILES.
#
Describe 'T-LIB-RLF: resolve_lint_filelist()'
  AfterEach '_rgs_teardown'

  # A search root that is a git work tree with a gitignored file
  Describe 'Fixture: git work tree'
    BeforeEach 'rlf_setup'

    Describe "Given: a git work tree with markdown files, one gitignored"
      Describe "When: no argument is given"
        Describe "Then: [T-71-01-01] - the default glob is listed without the gitignored file"
          It "[Normal] T-LIB-RLF-01: the files matching **/*.md that git does not ignore"
            When call rlf_run
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: an rg that fails when MSYS may rewrite its arguments"
      Describe "When: no argument is given"
        Describe "Then: [T-71-01-01] - every rg call with a '/' argument disables the rewriting"
          It "[Edge] T-LIB-RLF-28: --path-separator is passed with MSYS2_ARG_CONV_EXCL set"
            _rgs_write_stub "case \" \$* \" in
  *' --path-separator '*) [ \"\${MSYS2_ARG_CONV_EXCL:-}\" = '*' ] || exit 2 ;;
esac
exec '$(command -v rg)' \"\$@\""
            PATH="${_RGS_TMP}/bin:${PATH}"
            When call rlf_run
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a git work tree with markdown files and a glob"
      Describe "When: the glob matches a gitignored file"
        Describe "Then: [T-71-01-03] - the gitignored file is not listed"
          It "[Normal] T-LIB-RLF-03: the files of the glob that git does not ignore"
            When call rlf_run '*.md'
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md"
          End
        End
      End
    End

    Describe "Given: a git work tree with a directory holding md, txt and a gitignored md"
      Describe "When: the directory is named"
        Describe "Then: [T-71-01-04] - only its md files that git does not ignore are listed"
          It "[Normal] T-LIB-RLF-04: docs/guide.md only"
            gfl_make_files docs/note.txt docs/ignored.md
            When call rlf_run docs
            The status should be success
            The output should eq "file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a git work tree as the working directory"
      Describe "When: '.' is named"
        Describe "Then: [T-71-01-05] - it is listed as a directory"
          It "[Normal] T-LIB-RLF-05: the md files under the working directory that git does not ignore"
            When call rlf_run .
            The status should be success
            The output should eq "file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and a directly named gitignored file"
      Describe "When: the file is named without an exclusion"
        Describe "Then: [T-71-02-01] - the file is listed as named"
          It "[Normal] T-LIB-RLF-06: ignored.md"
            When call rlf_run ignored.md
            The status should be success
            The output should eq "file: ignored.md"
          End
        End
      End
    End

    Describe "Given: a git work tree, a gitignored named file and a glob"
      Describe "When: the file and the glob are given together"
        Describe "Then: [T-71-02-03] - the union is listed"
          It "[Normal] T-LIB-RLF-08: the named file, then the files of the glob"
            When call rlf_run ignored.md 'docs/*.md'
            The status should be success
            The output should eq "file: ignored.md
file: ./docs/guide.md"
          End

          It "[Edge] T-LIB-RLF-09: a named file that the glob also matches is listed once, as named"
            When call rlf_run README.md '*.md'
            The status should be success
            The output should eq "file: README.md
file: ./CHANGELOG.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and an option that takes a value"
      Describe "When: --format json is given with a named file"
        Describe "Then: [T-71-03-02] - the value stays with its option"
          It "[Normal] T-LIB-RLF-11: json is not resolved as a path"
            When call rlf_run_with '--format' --format json README.md
            The status should be success
            The error should eq ''
            The output should eq "option: --format
option: json
file: README.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and a path that does not exist"
      Describe "When: the path is not a glob"
        Describe "Then: [T-71-04-01] - it fails naming the path"
          It "[Error] T-LIB-RLF-14: exit 1 with a path-not-found message"
            When call rlf_run missing.md
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: path not found: missing.md'
          End
        End
      End
    End

    Describe "Given: a git work tree and a glob using braces or brackets"
      Describe "When: a brace glob is given"
        Describe "Then: [T-71-07-01] - every alternative is listed"
          It "[Normal] T-LIB-RLF-65: docs/{guide,note}.md"
            gfl_make_files docs/note.md
            When call rlf_run 'docs/{guide,note}.md'
            The status should be success
            The output should eq "file: ./docs/guide.md
file: ./docs/note.md"
          End
        End
      End

      Describe "When: a bracket glob is given"
        Describe "Then: [T-71-07-02] - the matching file is listed"
          It "[Normal] T-LIB-RLF-66: docs/guid[e].md"
            When call rlf_run 'docs/guid[e].md'
            The status should be success
            The output should eq "file: ./docs/guide.md"
          End
        End
      End

      Describe "When: a brace glob matches a gitignored file"
        Describe "Then: [T-71-07-03] - the gitignored file is not listed"
          It "[Edge] T-LIB-RLF-67: {README,ignored}.md"
            When call rlf_run '{README,ignored}.md'
            The status should be success
            The output should eq "file: ./README.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and an empty argument"
      Describe "When: the path is the empty string"
        Describe "Then: [T-71-04-02] - it fails as a nonexistent path"
          It "[Error] T-LIB-RLF-15: exit 1 with an empty path in the message"
            When call rlf_run ''
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: path not found: '
          End
        End
      End
    End

    Describe "Given: a git work tree and a glob that matches nothing"
      Describe "When: no exclusion is given"
        Describe "Then: [T-71-04-04] - it fails"
          It "[Error] T-LIB-RLF-17: exit 1 with a no-files message"
            When call rlf_run 'nomatch-*.md'
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: no files to lint'
          End
        End
      End
    End

    Describe "Given: an rg that fails and a glob"
      Describe "When: the glob is resolved without an exclusion"
        Describe "Then: [T-71-04-06] - rg's failure is propagated"
          It "[Error] T-LIB-RLF-20: exit 2 with an Error: line"
            When call rlf_run_rg_fails '*.md'
            The status should eq 2
            The output should eq ''
            The error should start with 'Error: rg --files'
          End
        End
      End
    End

    Describe "Given: a git work tree and a file outside it"
      Describe "When: the outside file is named without an exclusion"
        Describe "Then: [T-71-05-01] - the file is listed as named"
          It "[Edge] T-LIB-RLF-23: ../outside.md"
            gfl_make_files ../outside.md
            When call rlf_run ../outside.md
            The status should be success
            The output should eq "file: ../outside.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and a file named by its absolute path"
      Describe "When: the absolute path is named without an exclusion"
        Describe "Then: [T-71-05-02] - the file is listed as named"
          It "[Edge] T-LIB-RLF-24: the absolute path, unchanged"
            When call rlf_run "${_RGS_TMP}/root/README.md"
            The status should be success
            The output should eq "file: ${_RGS_TMP}/root/README.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and a symlink to a markdown file"
      Describe "When: the symlink is named without an exclusion"
        Describe "Then: [T-71-05-03] - the symlink is listed as named"
          It "[Edge] T-LIB-RLF-25: link.md"
            ln -s README.md "${_RGS_TMP}/root/link.md"
            Skip if 'symlinks cannot be created' [ ! -L "${_RGS_TMP}/root/link.md" ]
            When call rlf_run link.md
            The status should be success
            The output should eq "file: link.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and a file under node_modules"
      Describe "When: the file is named without an exclusion"
        Describe "Then: [T-71-05-04] - the file is listed as named"
          It "[Edge] T-LIB-RLF-26: node_modules/pkg/index.md"
            gfl_make_files node_modules/pkg/index.md
            When call rlf_run node_modules/pkg/index.md
            The status should be success
            The output should eq "file: node_modules/pkg/index.md"
          End
        End
      End
    End

    Describe "Given: a git work tree and stdin as the target"
      Describe "When: '-' is given"
        Describe "Then: [T-71-05-05] - it is passed through without resolution"
          It "[Edge] T-LIB-RLF-27: '-' only, no default glob"
            When call rlf_run -
            The status should be success
            The output should eq "file: -"
          End
        End
      End
    End

    Describe "Given: a directory that rg lists under another spelling"
      # @description Run resolve_lint_filelist on DOCS with an rg that lists it only as docs/,
      #   which is what a case-insensitive file system gives
      rlf_run_case_variant_dir() {
        gfl_make_files DOCS/guide.md
        _rgs_write_stub "set -o pipefail
if [[ \$PWD == */root ]]; then
  '$(command -v rg)' \"\$@\" | { grep -v '^DOCS/' || true; }
else
  exec '$(command -v rg)' \"\$@\"
fi"
        PATH="${_RGS_TMP}/bin:${PATH}" rlf_run README.md DOCS
      }

      Describe "When: the directory is named in another case"
        Describe "Then: [T-71-06-01] - it fails instead of dropping the directory's files"
          It "[Error] T-LIB-RLF-29: exit 1 with an Error: naming the directory"
            When call rlf_run_case_variant_dir
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: files cannot be matched under the given path (another case, or a symlink): DOCS'
          End
        End
      End
    End

    Describe "Given: a symlink to a directory of markdown files"
      Describe "When: the symlinked directory is named"
        Describe "Then: [T-71-06-02] - it fails instead of dropping the directory's files"
          It "[Error] T-LIB-RLF-30: exit 1 with an Error: naming the symlink"
            ln -s docs "${_RGS_TMP}/root/linked"
            Skip if 'symlinks cannot be created' [ ! -L "${_RGS_TMP}/root/linked" ]
            When call rlf_run README.md linked
            The status should eq 1
            The output should eq ''
            The error should eq 'Error: files cannot be matched under the given path (another case, or a symlink): linked'
          End
        End
      End
    End

    Describe "Given: a git work tree with a markdown file in a hidden directory"
      rlf_add_hidden() {
        gfl_make_files .github/pull.md .github/ignored.md .git/notes.md node_modules/pkg/index.md
      }
      BeforeEach 'rlf_add_hidden'

      Describe "When: no argument is given"
        Describe "Then: [T-71-06-03] - the hidden file is listed, without .git and node_modules"
          It "[Normal] T-LIB-RLF-31: the default glob includes .github/pull.md"
            When call rlf_run
            The status should be success
            The output should eq "file: ./.github/pull.md
file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a git work tree with a hidden directory, named as '.'"
      Describe "When: '.' is named"
        Describe "Then: [T-71-06-04] - the hidden file is listed, without .git and node_modules"
          It "[Normal] T-LIB-RLF-32: '.' includes .github/pull.md"
            gfl_make_files .github/pull.md .github/ignored.md .git/notes.md node_modules/pkg/index.md
            When call rlf_run .
            The status should be success
            The output should eq "file: ./.github/pull.md
file: ./CHANGELOG.md
file: ./README.md
file: ./docs/guide.md"
          End
        End
      End
    End

    Describe "Given: a git work tree with a hidden directory, named by a glob"
      Describe "When: a glob of the hidden directory is given"
        Describe "Then: [T-71-06-05] - its files that git does not ignore are listed"
          It "[Normal] T-LIB-RLF-33: .github/*.md lists .github/pull.md"
            gfl_make_files .github/pull.md .github/ignored.md
            When call rlf_run '.github/*.md'
            The status should be success
            The output should eq "file: ./.github/pull.md"
          End
        End
      End
    End

    Describe "Given: a .gitignore whose negations match only case-insensitively"
      # @description Run resolve_lint_filelist with a stub git that answers core.ignorecase
      # @arg $1 string Value of core.ignorecase: true, false or unset
      rlf_run_ignorecase() {
        gfl_make_files release-note.md release-docs/a.md
        printf '%s\n' ignored.md 'release-*' '!Release-Note*' '!Release-Docs' > "${_RGS_TMP}/root/.gitignore"
        local __body='exit 1'
        [[ $1 == unset ]] || __body="echo $1"
        mkdir -p "${_RGS_TMP}/gitbin"
        printf '#!/bin/sh\n[ "$*" = "config --type=bool core.ignorecase" ] || exit 2\n%s\n' "$__body" > "${_RGS_TMP}/gitbin/git"
        chmod +x "${_RGS_TMP}/gitbin/git"
        local __out
        __out="$(PATH="${_RGS_TMP}/gitbin:${PATH}" rlf_run)" || return $?
        __out="${__out//file: /}"
        printf '%s\n' "${__out//$'\n'/ }"
      }

      Describe "When: no argument is given"
        Describe "Then: [T-01-03-05] - the listing matches .gitignore the way git does"
          Parameters
            true  './CHANGELOG.md ./README.md ./docs/guide.md ./release-docs/a.md ./release-note.md'
            false './CHANGELOG.md ./README.md ./docs/guide.md'
            unset './CHANGELOG.md ./README.md ./docs/guide.md'
          End

          It "[Edge] T-LIB-RLF-40: core.ignorecase $1"
            When call rlf_run_ignorecase "$1"
            The status should be success
            The output should eq "$2"
          End
        End
      End
    End

    Describe "Given: a git work tree and a directory or glob that is outside it or absolute"
      # @description Run resolve_lint_filelist with @ROOT@ in the argument replaced by the search root
      # @arg $1 string Lint argument
      rlf_run_unsupported() {
        gfl_make_files ../docs/out.md
        rlf_run "${1/@ROOT@/${_RGS_TMP}/root}" 2>&1 | sed "s|${_RGS_TMP}/root|@ROOT@|g"
        return "${PIPESTATUS[0]}"
      }

      Describe "When: it is given without an exclusion"
        Describe "Then: [T-71-06-14] - it fails with a message that does not mention exclusions"
          Parameters
            '../docs'
            '../docs/*.md'
            '@ROOT@/docs'
            '@ROOT@/*.md'
          End

          It "[Error] T-LIB-RLF-34: $1 is not supported"
            When call rlf_run_unsupported "$1"
            The status should eq 1
            The output should eq "Error: directory or glob outside the working directory is not supported: $1"
          End
        End
      End
    End

    Describe "Given: a git work tree and a file named by its absolute path, with a glob"
      Describe "When: the glob matches the named file under its relative spelling"
        Describe "Then: [T-71-06-11] - the file is listed once, as named"
          It "[Edge] T-LIB-RLF-39: <root>/README.md, then the other match"
            When call rlf_run "${_RGS_TMP}/root/README.md" '*.md'
            The status should be success
            The output should eq "file: ${_RGS_TMP}/root/README.md
file: ./CHANGELOG.md"
          End
        End
      End
    End
  End
End
