---
title: テスト ID スコープ宣言
description: テストコードのテスト ID (`T-<scope>-<target>-NN`) が使う scope と target 略語の宣言表
---

## テスト ID スコープ宣言

このリポジトリは Deckrd のモジュール構成を採らないため、テスト ID の `scope` をこの表で宣言する。
テスト ID の書式は `T-<scope>-<target>-<連番>` とし、グループ名が `T-<scope>-<target>` を、ケース名が連番付きの ID を宣言する。

| `test_scope` | 対象                        | `owns`                                                                                    |
| ------------ | --------------------------- | ----------------------------------------------------------------------------------------- |
| `RUN`        | ランナースクリプト          | `runners/*.sh`, `runners/__tests__/**`                                                    |
| `EXE`        | ShellSpec 実行スクリプト    | `runners/exec/**`                                                                         |
| `LIB`        | ランナー共有ライブラリ      | `runners/libs/**`                                                                         |
| `SCR`        | 開発用スクリプト (greeting) | `scripts/greeting.sh`, `scripts/__tests__/unit/greeting.unit.spec.sh`                     |
| `BV`         | バージョン更新スクリプト    | `scripts/bump-version.sh`, `scripts/__tests__/unit/bump-version.unit.spec.sh`             |
| `PCM`        | コミットメッセージ生成      | `scripts/prepare-commit-msg.sh`, `scripts/__tests__/unit/prepare-commit-msg.unit.spec.sh` |
| `SDE`        | 開発環境セットアップ        | `scripts/setup-dev-env.sh`, `scripts/__tests__/unit/setup-dev-env.unit.spec.sh`           |

## RUN

### テスト対象の略語

| 略語  | 対象                                   |
| ----- | -------------------------------------- |
| `CWR` | `run-shellspec.sh` `check_wsl_ready()` |
| `MAL` | `run-actionlint.sh` `main()`           |
| `MBL` | `run-betterleaks.sh` `main()`          |
| `MDL` | `run-markdownlint.sh` `main()`         |
| `MSC` | `run-shellcheck.sh` `main()`           |
| `MSL` | `run-shellspec.sh` `main()`            |
| `SUW` | `run-shellspec.sh` `should_use_wsl()`  |
| `TXL` | `run-textlint.sh` `main()`             |

## EXE

### テスト対象の略語

| 略語  | 対象                   |
| ----- | ---------------------- |
| `ESG` | `expand_spec_glob()`   |
| `GSF` | `get_spec_files()`     |
| `ISF` | `is_spec_file()`       |
| `ISG` | `is_spec_glob()`       |
| `ITT` | `is_test_type()`       |
| `MRS` | `main()`               |
| `PO`  | `_parse_args()`        |
| `RSF` | `resolve_spec_files()` |

## LIB

### テスト対象の略語

| 略語   | 対象                                            |
| ------ | ----------------------------------------------- |
| `ANC`  | `path.lib.sh` `_anchor_path()`                  |
| `ATF`  | `get-filelist.lib.sh` `args_to_filter()`        |
| `EC`   | `utils.lib.sh` 終了コード定数                   |
| `EIW`  | `wsl.lib.sh` `exec_in_wsl()`                    |
| `FMW`  | `wsl.lib.sh` `find_missing_wsl_commands()`      |
| `GFL`  | `get-filelist.lib.sh` `get_filelist()`          |
| `IAE`  | `path.lib.sh` `_is_allowed_environ()`           |
| `IGP`  | `get-filelist.lib.sh` `is_glob_pattern()`       |
| `IPE`  | `path.lib.sh` `init_path_environ()`             |
| `IUD`  | `path.lib.sh` `_is_under_dirs()`                |
| `ISP`  | `path.lib.sh` `_is_safe_path()`                 |
| `IVFN` | `init-vars.lib.sh` `init_vars()`                |
| `IVPR` | `init-vars.lib.sh` `PROJECT_ROOT`               |
| `IVSR` | `init-vars.lib.sh` `SCRIPT_ROOT`                |
| `IWA`  | `wsl.lib.sh` `is_wsl_available()`               |
| `IWH`  | `wsl.lib.sh` `is_windows_host()`                |
| `LGP`  | `path.lib.sh` ロードガード                      |
| `LGU`  | `utils.lib.sh` ロードガード                     |
| `LAD`  | `path.lib.sh` `_list_allowed_dirs()`            |
| `NP`   | `path.lib.sh` `normalize_path()`                |
| `PAEO` | `args.lib.sh` `parse_args()` の `--`            |
| `PAPT` | `args.lib.sh` `parse_args()` の素通し           |
| `RC`   | `utils.lib.sh` `resolve_global_configdir()`     |
| `RCF`  | `utils.lib.sh` `resolve_config_file()`          |
| `RDT`  | `path.lib.sh` `_resolve_dots()`                 |
| `REV`  | `path.lib.sh` `_resolve_environ()`              |
| `RGS`  | `get-filelist.unit.spec.sh` `_rgs_write_stub()` |
| `RLF`  | `get-filelist.lib.sh` `resolve_lint_filelist()` |
| `RQ`   | `utils.lib.sh` `require_config_file()`          |
| `TBP`  | `path.lib.sh` `_to_bash_path()`                 |
| `TSP`  | `get-filelist.lib.sh` `to_slash_path()`         |
| `XPE`  | `path.lib.sh` `_expand_environ()`               |

## SCR

### テスト対象の略語

| 略語  | 対象                       |
| ----- | -------------------------- |
| `GRT` | `greeting.sh` `greeting()` |

## BV

### テスト対象の略語

| 略語 | 対象                              |
| ---- | --------------------------------- |
| `MN` | `bump-version.sh` `main()`        |
| `PA` | `bump-version.sh` `_parse_args()` |
| `SR` | `bump-version.sh` source ガード   |

## PCM

### テスト対象の略語

| 略語 | 対象                                                |
| ---- | --------------------------------------------------- |
| `DH` | `prepare-commit-msg.sh` `display_help()`            |
| `GC` | `prepare-commit-msg.sh` `generate_commit_message()` |
| `HM` | `prepare-commit-msg.sh` `has_existing_message()`    |
| `MC` | `prepare-commit-msg.sh` `get_model_command()`       |
| `MN` | `prepare-commit-msg.sh` main ブロック               |
| `OC` | `prepare-commit-msg.sh` `output_commit_message()`   |
| `PA` | `prepare-commit-msg.sh` `_parse_args()`             |

## SDE

### テスト対象の略語

| 略語 | 対象                                          |
| ---- | --------------------------------------------- |
| `AT` | `setup-dev-env.sh` `setup_agla_tool()`        |
| `CI` | `setup-dev-env.sh` `is_ci_environment()`      |
| `IT` | `setup-dev-env.sh` `is_agla_tool_installed()` |
| `LH` | `setup-dev-env.sh` `setup_lefthook()`         |
| `MN` | `setup-dev-env.sh` `main()`                   |
| `PA` | `setup-dev-env.sh` `_parse_args()`            |
| `SS` | `setup-dev-env.sh` `setup_shellspec()`        |
