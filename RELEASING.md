# Releasing

Versions describe this container project, not the Abiotic Factor game server.
The public contract includes documented environment variables, ports, data
locations, startup behavior, and supported configurations.

- **Major:** incompatible changes to that contract, such as changing the saves
  location or removing a configuration variable.
- **Minor:** backward-compatible functionality, such as an optional setting.
- **Patch:** backward-compatible fixes and maintenance.

Use the highest applicable increment. During `0.x`, incompatible changes may
occur in a minor release. A routine upstream game update does not itself
require a project release.

## Workflow scenarios

Versions are chosen manually; commits and merges do not automatically
increment a version or create a release. The following describes the workflows
after they are available on the relevant branches. Image tags listed for
publishing are applied only after the build and scan succeed.

| Event                                                            | Result                                                                                                                |
| ---------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| Push to a feature branch with no open pull request               | No automatic image workflow runs.                                                                                     |
| Open a pull request or push a commit to its branch               | Validate Compose and shell scripts, test version validation, then build and scan an image. No image is published.     |
| Merge a pull request into `main`, or push directly to `main`     | Build and scan an image, then publish `latest` and `sha-<short-commit>`. No version tag or GitHub release is created. |
| Run **Create version release** on the default branch             | Validate the supplied version, create a Git tag and GitHub release, then dispatch a separate image build.             |
| Push a matching version tag outside Actions                      | Build and scan an image, then publish version and SHA tags. No GitHub release is created.                             |
| Run **Build and publish server image** manually on a branch      | Build and scan an image, then publish a SHA tag. The default branch also publishes `latest`.                          |
| Run **Build and publish server image** manually on a version tag | Validate the tag, then build and scan an image and publish version and SHA tags. No GitHub release is created.        |

For example, a successful `v1.2.3` tag build publishes `v1.2.3`, `1.2.3`,
and `sha-<short-commit>`. A prerelease such as `v1.2.3-rc.1` publishes the
corresponding version tags; the release workflow marks its GitHub release as a
prerelease. Neither tag build updates `latest`.

The automatic branch push trigger is configured for `main`, while `latest` and
the release workflow use the repository's default branch. Keep these aligned.
Publish runs push a candidate image before scanning; a failed scan leaves the
candidate but does not apply the listed tags. Rebuilding the same commit can
also overwrite its SHA tag with a different image.

## Publish a version

1. Merge the changes to the default branch and confirm its image build passed.
2. In GitHub Actions, run **Create version release** on the default branch with
   a new tag such as `v1.2.3` or `v1.2.3-rc.1`. Tags must follow SemVer,
   be valid Git tags, fit in 128 characters, and omit build metadata because
   Docker tags cannot represent it without ambiguity.
3. Check that the tag and GitHub release exist, then monitor the separately
   dispatched **Build and publish server image** workflow. Confirm Docker Hub
   has both `v1.2.3` and `1.2.3` (or the corresponding prerelease tags).
   Release creation does not wait for the image build or guarantee its success.

The workflow uses `GITHUB_TOKEN` to create the tag, which does not trigger a
tag-push workflow. It explicitly dispatches the image workflow instead; this
requires `actions: write` as well as `contents: write`. A tag pushed outside
Actions triggers the image workflow directly but does not create a release.
The image workflow uses Docker Hub credentials and needs no GitHub packages
write permission.

## Docker Hub tag protection for version tags

The repository's Docker Hub settings has tag protection enabled for version tags. This means that any tag matching the version pattern cannot be modified once pushed (i.e., immutable) using the following RegEx pattern:

```text
^v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$
```

This protects both version aliases, including prereleases, while leaving
`latest`, `sha-*`, and `candidate-*` mutable.

Do not select **All tags are
immutable**: it would prevent `latest` from updating. See the
[Docker Hub documentation](https://docs.docker.com/docker-hub/repos/manage/hub-images/immutable-tags/).
Also protect Git release tags with a repository ruleset.

## Recovery

Never move or reuse a released tag. If release creation fails after tag creation,
inspect the tag and finish the release manually with `gh release create
<tag> --verify-tag --generate-notes` (add `--prerelease` for a prerelease), then
run the image workflow manually on that tag. If dispatch fails, run the image
workflow manually on the existing tag.

Before retrying an image build, inspect both Docker version aliases. If neither
exists, the build can be rerun. If one already exists, do not rebuild: inspect
its digest and create only the missing alias from that exact digest with
`docker buildx imagetools create --tag <image>:<missing-alias>
<image>@<existing-digest>`. If both exist, verify they reference the same image.
Immutable tags prevent overwrites, so correcting an already published image
requires a new version.

`latest` continues to track builds from the default `main` branch. Version-tag builds
do not update it. Pinning an image version does not pin the game server: SteamCMD
still updates game files when the container starts.
