# Contributing

## Branches

- `develop`: the work in progress. Open pull requests against `develop` of this repository.
- `main`: the published state of each version.

## Release process

1. On `develop`, update the version in `pubspec.yaml` and add its section to `CHANGELOG.md`.
2. Merge `develop` into `main`.
3. Create a release in the GitHub UI from `main`. Name it after the version with a `v` (3.1.1 -> v3.1.1), and give its tag the same name.
4. The `Release to pub.dev` workflow runs the tests and publishes the version on pub.dev.

The workflow can only publish once automated publishing is enabled on pub.dev: in the Admin tab of the package, enable publishing from GitHub Actions for the repository `JavedNicolas/easy_localization_plus`, with the tag pattern `v{{version}}`. The first version, 3.1.0, is published by hand with `dart pub publish`, because pub.dev only offers automated publishing for a package that already exists.
