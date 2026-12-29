// Nx plugin: makes every Dart package (a folder with a pubspec.yaml) an Nx project, so
// caching, `nx affected` and CI treat it like the TypeScript projects (ADR-0015).
//
// Targets: lint and test; goldens-update for a package that compares its widgets with
// approved pictures; for an app build-web, build-android and build (both).
// Dependencies between packages come from their pubspecs. They all expect the packages
// to be installed: `flutter pub get` in the repository root, the Dart `pnpm install`.
import { existsSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { parse } from 'yaml';

const readPubspec = (path) => parse(readFileSync(path, 'utf8'));

/** libs/app/design-system -> app-design-system, apps/clients/app -> app */
function projectName(root) {
  const parts = root.split('/');
  return parts[0] === 'libs' ? parts.slice(1).join('-') : parts.at(-1);
}

// Besides the package and the ones it uses: the pinned Flutter version, the locked
// dependencies, the lint rules with our own analyzer plugin, the targets below, and Nx,
// which runs them. Nx is the only npm package here, so that an update of another one
// doesn't check and build the app. For pnpm-lock.yaml, nx.json says the same.
const inputs = [
  'default',
  '^default',
  '{workspaceRoot}/pubspec.yaml',
  '{workspaceRoot}/pubspec.lock',
  '{workspaceRoot}/analysis_options.yaml',
  '{workspaceRoot}/libs/app/lints/lib/**/*',
  '{workspaceRoot}/tools/nx/dart-plugin.mjs',
  { externalDependencies: ['nx'] },
];

const target = (commands, outputs = []) => ({
  executor: 'nx:run-commands',
  options: { cwd: '{projectRoot}', commands, parallel: false },
  cache: true,
  inputs,
  outputs,
});

function targets(dir, pubspec) {
  const flutter = pubspec.dependencies?.flutter !== undefined;
  const result = {
    lint: target([
      'dart format --output=none --set-exit-if-changed .',
      'dart analyze --fatal-infos',
    ]),
  };
  if (existsSync(join(dir, 'test')))
    result.test = target([flutter ? 'flutter test --no-pub' : 'dart test']);
  if (existsSync(join(dir, 'test/goldens')))
    result['goldens-update'] = {
      command: 'flutter test --no-pub --update-goldens',
      options: { cwd: '{projectRoot}' },
    };

  const builds = [];
  if (existsSync(join(dir, 'web'))) {
    // Fonts and the drawing engine are served by us, not by Google's CDN
    result['build-web'] = target(
      ['flutter build web --no-pub --wasm --no-web-resources-cdn'],
      ['{projectRoot}/build/web'],
    );
    builds.push('build-web');
  }
  if (existsSync(join(dir, 'android'))) {
    // Only for 64-bit phones, which halves the size. `flutter run` builds for whatever is
    // connected.
    result['build-android'] = target(
      ['flutter build apk --no-pub --debug --target-platform android-arm64'],
      ['{projectRoot}/build/app/outputs/flutter-apk'],
    );
    builds.push('build-android');
  }
  if (builds.length > 0)
    result.build = {
      executor: 'nx:noop',
      dependsOn: builds,
      cache: true,
      inputs,
    };
  return result;
}

export const name = 'fitadel-dart';

export const createNodes = [
  '{apps,libs}/**/pubspec.yaml',
  (files, _options, { workspaceRoot }) =>
    files.map((file) => {
      const root = dirname(file);
      const dir = join(workspaceRoot, root);
      const pubspec = readPubspec(join(workspaceRoot, file));
      const project = {
        name: projectName(root),
        root,
        projectType: root.startsWith('apps/') ? 'application' : 'library',
        tags: ['platform:flutter'],
        targets: targets(dir, pubspec),
        metadata: { description: pubspec.description },
      };
      return [file, { projects: { [root]: project } }];
    }),
];

export function createDependencies(_options, { projects, workspaceRoot }) {
  const packages = Object.entries(projects)
    .map(([name, { root }]) => ({ name, file: `${root}/pubspec.yaml` }))
    .filter(
      ({ file }) =>
        file !== './pubspec.yaml' && existsSync(join(workspaceRoot, file)),
    )
    .map((project) => ({
      ...project,
      pubspec: readPubspec(join(workspaceRoot, project.file)),
    }));
  const byPackage = new Map(packages.map((p) => [p.pubspec.name, p.name]));
  return packages.flatMap(({ name: source, file, pubspec }) =>
    Object.keys({ ...pubspec.dependencies, ...pubspec.dev_dependencies })
      .filter((dependency) => byPackage.has(dependency))
      .map((dependency) => ({
        source,
        target: byPackage.get(dependency),
        sourceFile: file,
        type: 'static',
      })),
  );
}
