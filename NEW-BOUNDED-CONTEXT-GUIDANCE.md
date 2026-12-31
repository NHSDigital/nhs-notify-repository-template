# New Bounded Context Guidance

This guide is for the owner of a new repository that has just been created from `nhs-notify-repository-template`.
Work through it once, then [delete this file](#7-delete-this-file).

The template is a starting point, not a finished project.
Some of it works unchanged, some of it is a placeholder you must fill in, and some of it is an example you should delete.
Anything you keep, you maintain: unused examples still attract Dependabot PRs, vulnerability findings and CI time.

## Contents

- [1. Make the repository yours](#1-make-the-repository-yours)
- [2. Remove the examples](#2-remove-the-examples)
- [3. Configure the build and test entry points](#3-configure-the-build-and-test-entry-points)
- [4. Finish the placeholder workflows](#4-finish-the-placeholder-workflows)
- [5. Understand the tooling you are keeping](#5-understand-the-tooling-you-are-keeping)
- [6. Verify](#6-verify)
- [7. Delete this file](#7-delete-this-file)

## Legend

| Label | Meaning |
| ----- | ------- |
| **Keep** | Works out of the box. Leave it alone; changes here drift from the template. |
| **Configure** | Works once you supply repository-specific values. |
| **Placeholder** | Does nothing useful yet (for example `echo` steps). You must implement it or delete it. |
| **Example** | Illustrates a pattern. Copy what you need, then delete it. |

## 1. Make the repository yours

| File | Action |
| ---- | ------ |
| [README.md](./README.md) | Replace the whole template text: name, badges (CI/CD and Sonar badges still point at the template), purpose, setup, usage, design, contacts. Keep the prerequisites and `make config` instructions if still true. |
| [.github/CODEOWNERS](./.github/CODEOWNERS) | Set your team as owners. |
| [AGENTS.md](./AGENTS.md) | Keep. Update the layout section to match your repository, and add nested `AGENTS.md` files for areas with specific rules. |
| [project.code-workspace](./project.code-workspace) | Rename or adjust the workspace folders. |
| [package.json](./package.json) | Set `name`. Update the `packages` globs in `pnpm-workspace.yaml` to match your real packages (this template uses `pnpm` workspaces, not the `workspaces` field in `package.json`). |
| `.github/ISSUE_TEMPLATE/` | Keep, or replace with your own. |

**Tip**: Search the repository for `repository-template` and `nhs-england-tools` and update remaining references that are not template-sync related.

## 2. Remove the examples

These exist to show a pattern. Delete them and copy the bits you need first.

| Path | What it shows | Action |
| ---- | ------------- | ------ |
| `lambdas/example-lambda/` | A TypeScript ZIP Lambda with Jest configuration and a build script. | **Example.** Copy, rename or delete. |
| `lambdas/example-container-lambda/` | A TypeScript image Lambda with a Dockerfile and `build:container` script. | **Example.** Copy, rename or delete. |
| `containers/example-app/` | A containerised Node app with a `Dockerfile` and Jest. | **Example.** Delete unless you ship a container. If you delete it, also remove `scripts/docker/`, the `docker` entry in `.github/dependabot.yaml`, any `build:container` scripts and the container lambda in `examplecomponent`, if you do not ship any other containers. |
| `infrastructure/terraform/components/examplecomponent/` | A Terraform component wiring a zip lambda and a container lambda, remote state and `tfscaffold` locals. | **Example.** Rename it to your component, remove the lambda modules you do not need. Keep `pre.sh.disabled` and rename it to `pre.sh` if the component deploys lambdas or containers: it is where they are built (see Stage 3 in [section 4](#4-finish-the-placeholder-workflows)). |
| `infrastructure/terraform/modules/` | Empty (`.gitkeep`). | **Keep.** Put reusable modules here. |
| `tests/` | Empty (`.gitkeep`). | **Keep.** Put cross-cutting tests here. |
| `.gitleaksignore` | Historical template findings (docs and sample files that no longer exist). | **Delete the entries** and start empty. Add entries only for genuine false positives, with a comment. |
| `README.md` mermaid example, "Modularity" section | Documentation prompts. | Replace with real content. |

After deleting, regenerate the `lockfile` (`pnpm install`) and check that `pnpm-workspace.yaml` and `package.json` only reference paths that exist.

## 3. Configure the build and test entry points

[`Makefile`](./Makefile) and [scripts/tests/](./scripts/tests) are the single entry point for both local development and CI.
CI calls `make <target>`; do not put logic only in workflow YAML.

### `Makefile` targets

| Target | State | What to do |
| ------ | ----- | ---------- |
| `build` | **Placeholder** (`TODO` only) | Implement if you want a local or CI build entry point, for example by calling the same `pnpm` build commands as your component's `pre.sh`. |
| `publish`, `deploy` | **Placeholder** | Implement, or remove if the pipeline does not use them. |
| `clean` | **Configure** | Add project clean-up. |
| `config` | **Configure** | Keep the `_install-dependencies` and `version` prerequisites. Add any project-specific set-up as a recipe. |

Run `make help` to list every target.
Targets in [scripts/init.mk](./scripts/init.mk) (`githooks-config`, `githooks-run`, `runner-act`, `help`) are **Keep**.

### Test targets (`scripts/tests/test.mk`)

`make test` runs the test targets. Each `make test-<name>` runs `scripts/tests/<name>.sh` if it exists.
A missing script means that test type is skipped locally; the CI job for it will fail if you call it, so only wire up the ones you have.

| Target | Script in template | State |
| ------ | ------------------ | ----- |
| `test-unit` | `unit.sh` | **Works** for `pnpm` workspaces: installs, runs `test:unit:silent` (root `package.json`, which runs `pnpm -r run test:unit`), merges `lcov` into `.reports/lcov.info` (used by Sonar). Needs a `test:unit` script in each package. |
| `test-lint` | `lint.sh` | **Works** if your packages define `lint`. |
| `test-typecheck` | `typecheck.sh` | **Works** if your packages define `typecheck`. |
| `test-coverage` | none | **Placeholder.** Add `scripts/tests/coverage.sh` or drop the CI job. |
| `test-contract`, `test-integration`, `test-security`, `test-ui`, `test-ui-performance`, `test-accessibility` | none | **Placeholder.** Add a script in `scripts/tests/` only when you have that kind of test. |
| `test-load`, `test-capacity`, `test-soak`, `test-response-time` | none | **Placeholder.** Same. |

`scripts/tests/style.sh` is called by pre-commit style checks and is **Keep**.
Do not edit `scripts/tests/test.mk` itself (it is maintained in the template).

## 4. Finish the placeholder workflows

All workflows live in [.github/workflows/](./.github/workflows). Entry point is `cicd-1-pull-request.yaml`, which calls the four stage files.

### Stage 1: commit ([stage-1-commit.yaml](./.github/workflows/stage-1-commit.yaml))

**Keep** all of it. These are quality gates that work with no configuration:

| Job | Purpose |
| --- | ------- |
| Scan secrets | Gitleaks. |
| Validate action SHA pins | Fails if a GitHub Action is not pinned to a commit SHA. |
| Check file format | EditorConfig compliance. |
| Check Markdown format | `markdownlint`. |
| Check TODO usage | Every `TODO` must reference a ticket, for example `TODO: CCM-12345`. |
| Detect/Lint Terraform | Only runs when Terraform files changed. |
| Count lines of code | Report uploaded to the shared reporting bucket. |
| Scan dependencies | Syft SBOM and Grype vulnerability scan. |

### Stage 2: test ([stage-2-test.yaml](./.github/workflows/stage-2-test.yaml))

**Keep** unit, lint, `typecheck` and coverage jobs, which call the `make test-*` targets in [section 3](#3-configure-the-build-and-test-entry-points).
Remove the `test-coverage` job if you do not add a coverage script.
`perform-static-analysis` (Sonar) is **Configure**: needs the Sonar secrets.

### Stage 3: build ([stage-3-build.yaml](./.github/workflows/stage-3-build.yaml))

**Placeholder.** Jobs `Artefact 1` and `Artefact n` only run `echo`.
**Recommended:** build lambdas and containers at deployment time in your Terraform component's `pre.sh`, as `nhs-notify-deep-ping`, `nhs-notify-supplier-api`, `nhs-notify-digital-channels` and `nhs-notify-digital-letters` do.
`pre.sh` runs before every Terraform command, so the artefact that is planned and applied is always built from the checked-out commit, by the same steps locally and in CI.
The template's `pre.sh.disabled` is the reference: it installs dependencies with `pnpm install --frozen-lockfile`, then runs `pnpm -r run --if-present build:archive` for zip lambdas and `build:container` for container lambdas.
Give each lambda package a `build:archive` script (or `lambda-build`, as the other repositories name it) and keep the call in `pre.sh` consistent with it.

If you follow this pattern there is nothing to build in a separate stage, so delete `stage-3-build.yaml`, the `build-stage` job in `cicd-1-pull-request.yaml` and change the `needs` of the acceptance stage from `build-stage` to `test-stage`.
Only keep a build stage if you produce an artefact that Terraform does not consume, and then replace the `echo` jobs with real ones that call `make build` and upload the result.

### Stage 4: acceptance ([stage-4-acceptance.yaml](./.github/workflows/stage-4-acceptance.yaml))

**Placeholder.** `Environment set up` only runs `echo` for "create infrastructure", "update database" and "deploy application".
The contract, security, UI and UI performance jobs call `make test-*` targets that do not exist in the template and will fail if you keep them without a script.
Keep only the jobs you implement. Dynamic environments are normally created by the `pr_*` workflows below, so you may not need the set-up job at all.

#### Contextual tests in a dynamic environment

If this bounded context needs contextual tests against a deployed environment, use the scripted workflow in `nhs-notify-internal` rather than having it load actions from this repository's checkout.
The internal workflow owns the shared GitHub Actions, so they can be covered by its action lockfile.
The repository-specific script and its dependencies still execute from the selected commit and are not covered by that lockfile.

1. Add `.github/actions/test-types.json`: a non-empty JSON array of kebab-case test names, such as `["integration"]`.
2. Add `scripts/contextual-tests.sh` to validate and run the selected `TEST_TYPE`, for example through an existing `make test-*` target.
   The test phase receives `CONTEXTUAL_TEST_PHASE=test`, `TARGET_ENVIRONMENT`, `TARGET_ACCOUNT_GROUP`, `TARGET_COMPONENT`, `PLAYWRIGHT_SHARD`, AWS credentials and `terraform_output.json`.
   If a test produces a report, write `report-path` (relative to the repository root) and `report-name` to `$GITHUB_OUTPUT` before a possible test failure so the workflow can upload it on failure as well as success.
3. Coordinate with the platform team to add a repository-specific dispatcher in `nhs-notify-internal`.
   The dispatcher selects the repository, component and any required shared capabilities, then calls the reusable contextual-test workflow.
   Optional preparation runs the script with `CONTEXTUAL_TEST_PHASE=setup` and requires cache paths configured in the dispatcher.
4. Configure the acceptance stage to dispatch that workflow using the repository name, component, release version, target environment and account group.
   Use the GitHub App credentials and role appropriate for the environment, and wait for the dispatched workflow to finish.
   The selected branch, tag or commit must contain both the script and the test types file.
5. Test the script and verify the dispatched workflow against a deployed environment, including test failures and any reports.
   Merge the internal dispatcher before switching callers to it.

See the [internal scripted contextual tests guidance](https://github.com/NHSDigital/nhs-notify-internal#scripted-contextual-tests) for the full input contract and supported capabilities.
Do not introduce a target-repository acceptance action for the internal workflow to load.

### Other workflows

| Workflow | State | Action |
| -------- | ----- | ------ |
| `cicd-4-pr-title-check.yaml` | **Keep** | Enforces PR title format. |
| `scorecard.yml` | **Keep** | OpenSSF Scorecard. |
| `cicd-3-deploy.yaml` | **Example, remove** | Deploys a `docs/` site to GitHub Pages. Delete it unless you create a docs site. |
| `pr_create_dynamic_env.disabled` | **Placeholder, disabled** | Dispatches `nhs-notify-internal` to create a per-PR environment. |
| `pr_destroy_dynamic_env.disabled` | **Placeholder, disabled** | Tears that environment down. |
| `release_created.disabled` | **Placeholder, disabled** | Dispatches a static environment deployment when a release is published. |

To enable a `.disabled` workflow, rename it to `.yaml` and resolve every `## Replace with ...` comment:

| Value | Meaning |
| ----- | ------- |
| `targetAccountGroup` | The account group in `nhs-notify-internal` your component deploys to (`dev` for PR environments, `nonprod` for releases). |
| `targetComponent` / `component` list | Your Terraform component name(s) under `infrastructure/terraform/components/`. |
| `targetWorkflow` | The `nhs-notify-internal` workflow that deploys your bounded context. |

Ask the platform team for the correct values if unsure. Delete the `.disabled` files you will not use.
Remove the `## Replace` comments after resolving them: they break the line continuation in a shell command if left inline.

## 5. Understand the tooling you are keeping

| Tool | Configuration | Purpose | Keep? |
| ---- | ------ | ------- | ----- |
| pre-commit | [scripts/config/pre-commit.yaml](./scripts/config/pre-commit.yaml) | Runs the same checks as stage 1 before commit. Install with `make config`, run with `make githooks-run`. | Yes |
| Gitleaks | `scripts/config/gitleaks.toml` | Secret scanning. | Yes |
| `markdownlint` | `scripts/config/markdownlint.yaml` | Markdown structure. | Yes |
| EditorConfig | `.editorconfig` | Whitespace and line endings. | Yes |
| Syft and Grype | `scripts/config/syft.yaml`, `grype.yaml` | SBOM generation and dependency vulnerability scan (`make githooks-dependencies`). | Yes |
| `Hadolint` | `scripts/config/hadolint.yaml` | `Dockerfile` linting. | Only if you have `Dockerfiles` |
| SonarCloud | `scripts/config/sonar-scanner.properties` | Static analysis and coverage gate. | Yes |
| Dependabot | `.github/dependabot.yaml` | Automated dependency PRs. Ecosystems are `docker`, `github-actions`, `npm`, `pip`, `terraform` and `bundler`. | Yes, but remove ecosystems you do not use and update the commit-message prefix to your Jira project. |
| `.tool-versions` | asdf | Pins Node, `pnpm`, Terraform, Python and others. CI reads versions from here. Remove tools you do not use; bump versions deliberately. | Yes |
| `.devcontainer/` | VS Code devcontainer | Optional. Delete if the team does not use devcontainers. | Optional |
| `scripts/docker/` | Docker build, lint and `goss` helpers | Delete if you have no containers. | Optional |
| `scripts/terraform/`, `infrastructure/terraform/bin/terraform.sh` | Terraform wrappers (`tfscaffold`) | Keep if you have Terraform. Update `etc/global.tfvars` for your domain, then follow the `tfscaffold` bootstrap docs to create the state bucket. | Optional |

## 6. Verify

From the repository root:

```shell
make config
make githooks-run
make test
```

Then open a draft PR and check that every CI/CD stage is green or intentionally removed.
There should be no job that only runs `echo`.

The required status checks for `main` are not set in this repository. They are managed in Terraform in `nhs-notify-internal`: copy `infrastructure/terraform/components/github/module_nhs_notify_example_repo.tf.template` for a new repository, or see an existing `module_nhs_notify_*.tf` file for its `required_status_checks`.
The names must match the workflow job names exactly, for example `Test stage / Unit tests`.
If you delete or rename a job, update the list there, or merges to `main` will be blocked waiting for a check that never runs.

Checklist:

- [ ] README describes this bounded context, no template text or template badges remain
- [ ] All examples removed or renamed
- [ ] `.gitleaksignore` reset
- [ ] Stage 3 and stage 4 contain real jobs or have been removed
- [ ] `.disabled` workflows enabled with values filled in, or deleted
- [ ] `cicd-3-deploy.yaml` deleted unless publishing docs
- [ ] Dependabot ecosystems trimmed to those in use
- [ ] Sonar secrets set and badge updated
- [ ] Required status checks for `main` match the jobs that still exist (see below)

## 7. Delete this file

Once the checklist above is complete, delete this file and remove any links to it:

```shell
git rm NEW-BOUNDED-CONTEXT-GUIDANCE.md
```
