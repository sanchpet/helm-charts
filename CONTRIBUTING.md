# Contributing

Branch from `main` and open a pull request. Pull requests are squash-merged and the title becomes the commit on `main`, so it must be a [Conventional Commit](https://www.conventionalcommits.org/) (CI checks it): `feat:` makes a minor release, `fix:` a patch, `docs:`, `test:`, `ci:` and `chore:` none. A change that breaks existing values is `feat!:`.

Do not edit a chart's `version`, its `CHANGELOG.md` or tags: [release-please](https://github.com/googleapis/release-please) opens a release pull request, and merging it publishes the chart. New Miniflux versions arrive as pull requests from the `miniflux-update` workflow.

`mise run ci` must pass. A new value needs a comment in `values.yaml`, an entry in `values.schema.json` and, if it changes what is rendered, a test in `tests/`.
