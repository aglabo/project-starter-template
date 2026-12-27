#!/usr/bin/env bash
# src: scripts/__tests__/prepare_commit_msg_helper.sh
# @(#) : shared fixtures for the specs of prepare-commit-msg.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash

# @description Create a temp directory and set the path of a commit message file in it
# @noargs
# @set _DIR, _MSG
_setup_msg() {
  _DIR="$(make_spec_tmpdir)"
  _MSG="${_DIR}/msg"
}

# @description Remove the directory created by _setup_msg()
# @noargs
_teardown_msg() {
  rm -rf "$_DIR"
}
