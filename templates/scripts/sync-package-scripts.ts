// src: templates/scripts/sync-package-scripts.ts
// @(#) : merge base script templates into a package.json, keeping local-only scripts
//
// Copyright (c) 2025- atsushifx <https://github.com/atsushifx>
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT
//
// usage: node scripts/sync-package-scripts.ts [target_dir | --all] [--dry-run]
//   target_dir omitted: the directory pnpm was invoked from (INIT_CWD), else the package.json
//   that pnpm is running (npm_package_json), else the current directory.
//   --all: sync every workspace package (the root is excluded).
//   Every target uses base-scripts.json; scripts are written in base order, with
//   local-only scripts appended after them. The base root (parent of this script's directory)
//   has no template and is skipped. Ancestors of the base root are rejected.

// libs
import { execSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

type Scripts = Record<string, string>;

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

// pnpm forwards extra args as "--" "<arg>"
const args = process.argv.slice(2).filter((a) => a !== '--');
const dryRun = args.includes('--dry-run');
const syncAll = args.includes('--all');
const positional = args.filter((a) => !a.startsWith('-'));

const readJson = (file: string) => JSON.parse(readFileSync(file, 'utf8'));
const baseScripts: Scripts = readJson(path.join(repoRoot, 'base/configs', 'base-scripts.json')).scripts;

const inferTargetDir = (): string => {
  if (positional[0]) { return path.resolve(positional[0]); }
  if (process.env.INIT_CWD) { return path.resolve(process.env.INIT_CWD); }
  if (process.env.npm_package_json) { return path.dirname(process.env.npm_package_json); }
  return process.cwd();
};

// workspace package directories, excluding the base root
const listWorkspacePackages = (): string[] => {
  const out = execSync('pnpm -r ls --depth -1 --json', { cwd: repoRoot, encoding: 'utf8' });
  return (JSON.parse(out) as { path: string }[])
    .map((p) => path.resolve(p.path))
    .filter((p) => p !== repoRoot);
};

// returns false when the target is rejected
const syncOne = (targetDir: string): boolean => {
  const rootFromTarget = path.relative(targetDir, repoRoot);
  const isBaseRoot = rootFromTarget === '';
  const isAboveBaseRoot = !isBaseRoot && !path.isAbsolute(rootFromTarget)
    && rootFromTarget.split(path.sep)[0] !== '..';

  // an ancestor of the base root is neither the base root nor a subproject: never overwrite it
  if (isAboveBaseRoot) {
    console.error(`error: ${targetDir} contains the base root ${repoRoot}; not a sync target`);
    return false;
  }
  // the root package.json has no template; its scripts are maintained by hand
  if (isBaseRoot) {
    console.log('root package.json has no template; skipped');
    return true;
  }

  const targetFile = path.resolve(targetDir, 'package.json');
  const pkg = readJson(targetFile);
  const current: Scripts = pkg.scripts ?? {};

  // base entries win and keep base order; scripts that exist only in the target are appended after them
  const localOnly = Object.entries(current).filter(([k]) => !(k in baseScripts));
  const merged: Scripts = { ...baseScripts, ...Object.fromEntries(localOnly) };
  const changed = Object.keys(baseScripts).filter((k) => current[k] !== baseScripts[k]);
  const reordered = JSON.stringify(Object.keys(merged)) !== JSON.stringify(Object.keys(current));

  for (const k of changed) {
    console.log(`${current[k] === undefined ? '+' : '~'} ${k}: ${baseScripts[k]}`);
  }
  if (changed.length === 0 && !reordered) {
    console.log('scripts already in sync');
  } else if (reordered) {
    console.log('~ script order differs from base; reordering');
  }
  if ((changed.length > 0 || reordered) && !dryRun) {
    writeFileSync(targetFile, JSON.stringify({ ...pkg, scripts: merged }, null, 2) + '\n');
    console.log(`updated ${targetFile}`);
  }
  return true;
};

const targets = syncAll ? listWorkspacePackages() : [inferTargetDir()];
let ok = true;
for (const t of targets) {
  if (syncAll) { console.log(`== ${path.relative(repoRoot, t)}`); }
  ok = syncOne(t) && ok;
}
process.exit(ok ? 0 : 1);
