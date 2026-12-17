# Release the project file system

Use the eight `feat/file-system` branches together. This plan covers the dynamic runtime.
The versions below are release targets as of 17 December 2026. Only Tucana 1.2.0 is
already required by the branches. Check version availability again before tagging.

## Release order

| Order | Publish or build | What it unlocks | Acceptance check |
| --- | --- | --- | --- |
| 1 | [Tucana](https://github.com/code0-tech/tucana/blob/feat/file-system/.github/workflows/publish.yml) **1.2.0** from the file branch | The Rust gateway, Aquila and Taurus use the `tucana` crate. Rails uses the `tucana` gem. Hercules uses the crate, the `tucana` Python distribution and `@code0-tech/tucana` on npm. | All four registries serve 1.1.0 at the time of this check. Use one plain numeric tag for all four jobs. Verify 1.2.0 in every registry and check that folder and file operations are present. |
| 2a | Build **Sagittarius, Aquila and Taurus** | A working core file system without any external action service. | Refresh all three Cargo locks against the registry, keeping older transitive versions where required. Refresh the Rails bundle. Test clean builds with local patches disabled. |
| 2b | [Triangulum](https://github.com/code0-tech/triangulum/blob/main/gem/triangulum.gemspec) **v0.43.0** suggested, alongside 2a | A clean Rails dependency resolution. The branch temporarily relaxes the gem dependency. | The published 0.42.0 gem still restricts Tucana to 0.x. Test the validator with 1.2.0, allow that version in the gem, update Sagittarius from 0.41.0, remove `RelaxTriangulumTucanaRequirement` and regenerate `Gemfile.lock`. |
| 3 | [code0-definition](https://github.com/code0-tech/code0-definition/blob/main/collector.toml) **def-0.0.40** suggested | One shared FILE schema for SDK generators and the runtime. | Point the Taurus producer at the reviewed revision before generating the archive. The collector defaults to `main`. Inspect `definitions/taurus-file.json` in `definitions.zip` for all 21 functions and the stored reference shape below. |
| 4 | [Hercules](https://github.com/code0-tech/hercules/blob/feat/file-system/.github/workflows/publish.yml) **2.0.0** suggested | Publish `@code0-tech/hercules` on npm, `code0-hercules` on PyPI, then `hercules-macros` before `hercules-sdk` on crates.io. The language jobs can run concurrently. | Use a major bump from 1.9.0 because inline FILE values break. Run the SDK checks below **before** tagging. Only the npm SDK is required for the three migrated actions. |
| 5 | Rebuild **Centaurus S3, Slack and SMTP**, then assemble the stack in **Reticulum** | Registry-only action builds and a deployable image set. | Replace both `file:vendor/` pins in each action with the published npm versions. Refresh the locks, remove the Docker tarball copies and the preparation script, then run clean installs, builds, tests and lint. |

**Sculptor can build alongside step 2.** Its file queries use Sagittarius directly. The
current implementation needs no new Pictor, frontend Tucana or GraphQL types package
to compile. Test against the updated Rails schema and gateway. The file functions live
in Taurus, so there is no separate Files action to publish.

## Checks before publishing Hercules

1. The released [def-0.0.39 archive](https://github.com/code0-tech/code0-definition/releases/tag/def-0.0.39)
   still describes base64 data and only `std::file::size`. Verify that the new FILE type
   has `id`, `fileName`, `contentType`, `size`, `checksum` and optional `expiresAt`.
   Use the same definition in TypeScript and Python. Set the version in `ts/package.json`
   and `HERCULES_DEFINITIONS_VERSION` or both Python workflow defaults, currently
   `def-0.0.38`. Remove the temporary TypeScript FILE override once the generated schema matches.
2. Update `ts/package-lock.json` with `npm install` against published Tucana 1.2.0.
   The current lock uses 1.1.0 and the release job starts with `npm ci`. Verify
   `npm ci && npm run build && npm test` in a fresh checkout. Refresh `py/uv.lock`
   with `uv lock`, run the Python generation and test jobs, and refresh `rust/Cargo.lock`
   against crates.io. Check `cargo test --workspace --locked` in `rust/`.
3. Install the packed SDK into a clean consumer and round-trip a stored FILE through
   upload, rename, copy and download. A successful compile alone will miss a stale schema.

## Test the branches before releases

Use disposable sibling checkouts named after the repositories. Run these commands from
their common parent with each repository's toolchain and protoc available. They only
build local artifacts. Keep generated files, manifest edits and local lock changes out
of release commits.

### Runtime and Rails

Set `version = "1.2.0"` in the disposable `tucana/build/rust/Cargo.toml`. Keep the full
Tucana checkout because generation reads `../../proto`. Use the same patch for Cargo
builds and tests as for this dependency check.

```sh
protocol="$PWD/tucana/build/rust"
for project in sagittarius aquila taurus hercules/rust; do
  (cd "$project" && cargo tree --locked --config "patch.crates-io.tucana.path='$protocol'" -p tucana@1.2.0)
done
(cd tucana/build/ruby && bundle install &&
  bundle exec rake 'release:version[1.2.0]' generate_ruby:all &&
  gem build tucana.gemspec)
```

Install the local gem into the Ruby environment used by Sagittarius, run `bundle install --local`
if the remaining gems are cached, and apply the database migrations. Use a disposable
database and storage bucket. Start Rails web, workers and gRPC with shared storage, then
the gateway, Aquila, Taurus in dynamic mode and Sculptor.

### TypeScript SDK and actions

```sh
set -e
root="$PWD"
(cd tucana/build/ts && npm ci && npm run generate && npm run build &&
  npm version 1.2.0 --git-tag-version=false && npm pack --pack-destination "$root")
(cd hercules/ts &&
  npm install --no-save --package-lock=false "$root/code0-tech-tucana-1.2.0.tgz" &&
  npm run build && npm test)
(cd centaurus && node scripts/prepare-file-sdk.mjs ../hercules/ts)
for action in s3 slack smtp; do
  (cd "centaurus/actions/$action-action" && npm install && npm run build)
done
```

Repacking SDKs can change tarball integrity hashes. Start from fresh action directories
and refresh locks before a Docker build. The current action lint findings still need
review. See the [migration guide](https://github.com/code0-tech/centaurus/blob/feat/file-system/docs/file-migration.md)
for compatibility checks and the remaining actions.

### Python SDK

```sh
(cd tucana/build/python && uv sync && uv version 1.2.0 &&
  uv run scripts/generate.py && uv build)
(cd hercules/py && uv add ../../tucana/build/python/dist/tucana-1.2.0-*.whl &&
  npm ci --prefix hercules/_tsgen &&
  uv run python scripts/build_definitions.py --version def-0.0.38 &&
  uv run pytest -q)
```

The preview command uses the branch's current definitions. Repeat with the new archive
before releasing and inspect the generated FILE type.

## Deployment gate

Back up the database, object store and saved flows together. Run migrations before
starting the new services. Pin the verified images in Reticulum, exercise both local
shared storage and an isolated S3 bucket, and follow the
[Taurus walkthrough](https://github.com/code0-tech/taurus/blob/feat/file-system/docs/files.md).
Check the result in [Sculptor](https://github.com/code0-tech/sculptor/blob/feat/file-system/docs/project-files.mdx)
and compare downloaded bytes after a second run. Migrate saved base64 literals before
enabling production flows. If verification fails, pause affected flows and restore the
last compatible service versions and flow definitions together. Preserve new file data.
