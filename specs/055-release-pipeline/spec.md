# 055 - Tests and builds on GitHub

- Gitflow: work happens on `develop`; `master` only receives releases.
- Every push to `develop` and every pull request runs the whole test suite with
  the Godot version the project is made with (4.8), on Linux.
- A tag `vX.Y.Z` on `master` runs the tests, then builds Windows x64 and Linux
  x64 and publishes them as a GitHub release: one archive each, with the app in
  a single file and the licences next to it. A tag that is not on `master`, or
  a failing test, publishes nothing.
- The export presets of the pipeline are `.github/presets.cfg`; the personal
  `export_presets.cfg` stays out of the repository. Tests, tools and examples
  are not in the builds.
- Try it locally: `GODOT=<godot> bash .github/export.sh v0.0.0` on a clean
  clone, once imported.
- With Godot 4.8 a d12 wedged against another die could stay tilted after six
  nudges: the tray now tries longer, harder each time.

Making a release: merge `develop` into `master`, then
`git tag -a v1.0.0 -m "v1.0.0"` and push `master` and the tag.
