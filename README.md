# NHS Notify Repository Template

[![CI/CD Pull Request](https://github.com/nhs-england-tools/repository-template/actions/workflows/cicd-1-pull-request.yaml/badge.svg)](https://github.com/nhs-england-tools/repository-template/actions/workflows/cicd-1-pull-request.yaml)
[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=NHSDigital_nhs-notify-repository-template&metric=alert_status)](https://sonarcloud.io/summary/new_code?id=NHSDigital_nhs-notify-repository-template)

Start with an overview or a brief description of what the project is about and what it does. For example -

Welcome to our repository template designed to streamline your project setup! This robust template provides a reliable starting point for your new projects, covering an essential tech stack and encouraging best practices in documenting.

This repository template aims to foster a user-friendly development environment by ensuring that every included file is concise and adequately self-documented. By adhering to this standard, we can promote increased clarity and maintainability throughout your project's lifecycle. Bundled within this template are resources that pave the way for seamless repository creation. Currently supported technologies are:

- Terraform
- Docker

Make use of this repository template to expedite your project setup and enhance your productivity right from the get-go. Enjoy the advantage of having a well-structured, self-documented project that reduces overhead and increases focus on what truly matters - coding!

Any code files or example documentation that is not used in the new repository should be removed to prevent the proliferation of duplicate copies of redundant code that if not maintained could introduce vulnerabilities (e.g. via un-patched Dependabot issues).

> [!IMPORTANT]<br>
> **Just created a repository from this template?** Follow [NEW-BOUNDED-CONTEXT-GUIDANCE.md](./NEW-BOUNDED-CONTEXT-GUIDANCE.md) first. It explains what to configure, what is a placeholder and what to delete. Delete that file when you are done.

## Table of Contents

- [NHS Notify Repository Template](#nhs-notify-repository-template)
  - [Table of Contents](#table-of-contents)
  - [Setup](#setup)
    - [Prerequisites](#prerequisites)
      - [macOS](#macos)
      - [Ubuntu or Debian on WSL](#ubuntu-or-debian-on-wsl)
    - [Configuration](#configuration)
  - [Usage](#usage)
    - [Testing](#testing)
  - [Lambda artefact starter](#lambda-artefact-starter)
  - [Design](#design)
    - [Diagrams](#diagrams)
    - [Modularity](#modularity)
  - [Contributing](#contributing)
  - [Contacts](#contacts)
  - [Licence](#licence)

## Setup

For the standard mise and prek setup procedure, see [PLAT-KOP-027 - Local Setup for Mise Prek](https://nhsd-confluence.digital.nhs.uk/spaces/RIS/pages/1559872281/PLAT-KOP-027+-+Local+Setup+for+Mise+Prek).

By including preferably a one-liner or if necessary a set of clear CLI instructions we improve user experience. This should be a frictionless installation process that works on various operating systems (macOS, Linux, Windows WSL) and handles all the dependencies.

Clone the repository

```shell
git clone https://github.com/nhs-england-tools/repository-template.git
cd nhs-england-tools/repository-template
```

### Prerequisites

The following software packages, or their equivalents, are expected to be installed and configured:

- [Docker](https://www.docker.com/) container runtime or a compatible tool, e.g. [Podman](https://podman.io/),
- [GNU make](https://www.gnu.org/software/make/) 3.82 or later,

> [!NOTE]<br>
> The version of GNU make available by default on macOS is earlier than 3.82. You will need to upgrade it or certain `make` tasks will fail. On macOS, you will need [Homebrew](https://brew.sh/) installed, then to install `make`, like so:
>
> ```shell
> brew install make
> ```
>
> You will then see instructions to fix your [`$PATH`](https://github.com/nhs-england-tools/dotfiles/blob/main/dot_path.tmpl) variable to make the newly installed version available. If you are using [dotfiles](https://github.com/nhs-england-tools/dotfiles), this is all done for you.

- [GNU `sed`](https://www.gnu.org/software/sed/) and [GNU grep](https://www.gnu.org/software/grep/) are required for the scripted command-line output processing,
- GNU `coreutils` and GNU `binutils` may be required to build dependencies like Python, which may need to be compiled during installation,

> [!NOTE]<br>
> For macOS users, installation of the GNU toolchain has been scripted and automated as part of the `dotfiles` project. Please see this [script](https://github.com/nhs-england-tools/dotfiles/blob/main/assets/20-install-base-packages.macos.sh) for details.

- [`jq`](https://jqlang.github.io/jq/) a lightweight and flexible command-line JSON processor.

#### macOS

Install the host tools with [Homebrew](https://brew.sh/):

```shell
brew install make gnu-sed grep coreutils binutils jq
```

Follow Homebrew's instructions to add GNU make and the GNU utilities to your `PATH`.

#### Ubuntu or Debian on WSL

Run these commands inside your Linux distribution, not in PowerShell:

```shell
sudo apt update
sudo apt install -y build-essential make gawk sed grep coreutils binutils jq curl
```

For Docker, use Docker Desktop with WSL integration or install a compatible runtime in the distribution.

### Configuration

From the repository root, run `make config` to install the pinned tools and configure the repository's Git hooks with prek:

```shell
make config
```

Run `make githooks-run` to run the repository hooks manually.

## Usage

After a successful installation, provide an informative example of how this project can be used. Additional code snippets, screenshots and demos work well in this space.

### Testing

There are `make` tasks for you to configure to run your tests.  Run `make test` to see how they work.  You should be able to use the same entry points for local development as in your CI pipeline.

## Lambda artefact starter

Use this starter for a bounded context that publishes Lambda ZIPs to GHCR. A repo
can replace the packaging script with its own command. The shared action takes a
flat directory of finished ZIPs through `zipDirectory`.

1. Use `pnpm run package:lambdas` for both CI and local builds. The starter skips
   image packages and discovers ZIP packages by their `build:archive`,
   `build-lambda` or `lambda-build` script. It excludes directories named
   `test`, `tests` or `__tests__` from ZIPs and writes
   `lambdas/<name>/dist/<name>.zip`; passing a directory also exports flat copies
   for the shared action. Copy the starter scripts into a repo-owned location
   before removing the examples. The ZIP and image examples are separate Lambda
   packages: `example-lambda` and `example-container-lambda`.
2. Use [Stage 3](.github/workflows/stage-3-build.yaml) for the Lambda build.
   Its ZIP packaging runs in CI. Enable the Shared Modules build, scan and upload
   steps, grant the publishing permissions listed
   in the workflow and regenerate `actions.lock`.
   Put Lambda Dockerfiles in `lambdas/<name>/docker/Dockerfile` and enable the
   package's `build:container` script. The package builds and loads the image
   named by `LAMBDA_IMAGE_URI`, applying the `LAMBDA_IMAGE_REVISION` and
   `LAMBDA_IMAGE_SOURCE` labels via the provided Docker Make target. The build
   context is `lambdas/<name>/`, so `COPY` paths are relative to the workspace.
3. Enable [cleanup](.github/workflows/cleanup-pr-lambda-artefacts.disabled)
   for PR-close retention. For static dev, configure and enable the deployment
   job in [CI](.github/workflows/cicd-1-pull-request.yaml). This deploys the
   published commit after successful main CI and skips it if main has advanced
   when checked. Main CI runs can overlap.
   Configure the target Internal workflow and account group, components and GitHub App secrets.
   Pass `--sourceLabel main` only if the Internal workflow supports that input.
   The dispatch helper monitors the exact Internal workflow run returned by GitHub.
   Enable and configure [the release workflow](.github/workflows/release_created.disabled)
   to retag the existing image and ZIP bundle before deploying it.
4. Use the [disabled Terraform pre-hook](infrastructure/terraform/components/examplecomponent/pre.sh.disabled)
   and the adjacent Lambda examples for the component. Internal stages the ZIPs
   and the matching `lambdas/deployment-manifest.json` for Terraform. Locally
   the same ZIP command runs against the checkout. Set
   `TF_VAR_lambda_ecr_repository_name` for local image builds. Plan calculates
   the image reference and apply pushes it to the existing ECR repository. Set
   `lambda_kms_key_arn` when enabling the example Terraform modules.

The Shared Modules publisher expects at least one ZIP. Image-only repos can
continue using their existing container workflow. Stage 3 is owned by the
bounded context and is excluded from scheduled template sync.

## Design

### Diagrams

The [C4 model](https://c4model.com/) is a simple and intuitive way to create software architecture diagrams that are clear, consistent, scalable and most importantly collaborative. This should result in documenting all the system interfaces, external dependencies and integration points.

The source for diagrams should be in Git for change control and review purposes. Recommendations are [draw.io](https://app.diagrams.net/) and [Mermaids](https://github.com/mermaid-js/mermaid). Here is an example Mermaids sequence diagram:

```mermaid
sequenceDiagram
    User->>+Service: GET /users?params=...
    Service->>Service: auth request
    Service->>Database: get all users
    Database-->>Service: list of users
    Service->>Service: filter users
    Service-->>-User: list[User]
```

### Modularity

Most of the projects are built with customisability and extendability in mind. At a minimum, this can be achieved by implementing service level configuration options and settings. The intention of this section is to show how this can be used. If the system processes data, you could mention here for example how the input is prepared for testing - anonymised, synthetic or live data.

## Contributing

Describe or link templates on how to raise an issue, feature request or make a contribution to the codebase. Reference the other documentation files, like

- [Contribution guide](./CONTRIBUTING.md)
- Coding standards, branching, linting, practices for development and testing
- Release process, versioning, changelog
- Backlog, board, roadmap, ways of working
- High-level requirements, guiding principles, decision records, etc.

## Contacts

Provide a way to contact the owners of this project. It can be a team, an individual or information on the means of getting in touch via active communication channels, e.g. opening a GitHub discussion, raising an issue, etc.

## Licence

> The [LICENCE.md](./LICENCE.md) file will need to be updated with the correct year and owner

Unless stated otherwise, the codebase is released under the MIT License. This covers both the codebase and any sample code in the documentation.

Any HTML or Markdown documentation is [© Crown Copyright](https://www.nationalarchives.gov.uk/information-management/re-using-public-sector-information/uk-government-licensing-framework/crown-copyright/) and available under the terms of the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
