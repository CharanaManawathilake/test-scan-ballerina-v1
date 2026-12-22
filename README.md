# scan-ballerina v1 test workflows

Workflows that try [`ballerina-platform/scan-ballerina`](https://github.com/ballerina-platform/scan-ballerina) `v1.0.0-beta.1`
against its [release checklist](https://github.com/ballerina-platform/scan-ballerina/issues/42). The workflows of the
`v1.0.0-alpha.1` test ([#29](https://github.com/ballerina-platform/scan-ballerina/issues/29)) are at the tag `checklist-v1.0.0-alpha.1`. Each job is named after the
checklist item it covers, such as `05.03`, and ends with a step that checks the outputs, the SARIF file and the files left behind.

The packages have findings, hard-coded credentials and broken settings on purpose. The credentials are not real.

## Running

Start a workflow from the **Actions** tab, or with `gh workflow run 05-scan-options.yml`. Nothing runs on a push to `main`,
apart from commits that change `scenarios/`. A job that is meant to fail says so in a comment.

| Workflow | Starts on |
| --- | --- |
| `01` to `07`, `08-code-scanning`, `09`, `10`, `11-suppressions`, `12`, `14` to `16` | dispatch |
| `08-pull-request`, `11-suppression-alerts` | dispatch, and changes to `scenarios/pull-request` or `scenarios/suppressions` |
| `13-forks`, `13-pull-request-target`, `13-dependabot` | pull requests that change `scenarios/fork` or `scenarios/target`, and Dependabot |

The scenarios are commits and pull requests that a script of the test playground makes and takes back. They delete this
repository's code scanning analyses, so don't keep anything else here.

## Layout

```
packages/   good/ scans cleanly; severity/ has a high and a medium finding; config/, ruled-*, gated and
            suppressed* are for Scan.toml settings; sonar/ for SonarQube settings; broken and unlocked fail
remote/     Scan.toml files that packages read over https from the main branch
scenarios/  empty between runs
.github/scripts/checks.sh       helpers of the check steps
.github/actions/spy-bal         a bal that records its calls
.github/actions/sonarqube       a disposable SonarQube with the Ballerina plugin, behind an https proxy
```

The workflows set `BALLERINA_STAGE_CENTRAL: true`, since `bal scan` 1.x is only on Ballerina staging Central until GA. The SonarQube server
runs inside the job with its default password, on the loopback interface, and no workflow uses a secret. `12-sonarqube-server`
runs all its tests in one job, so that they share one server. `14-runners` starts one per operating system.

## Gap workflows

These were written for the alpha and still pin `v1.0.0-alpha.1`. `20` to `22` cover the checklist items that the workflows above left untested or partly tested. Their jobs are named
after the item with a letter, such as `12.07b`.

| Workflow | Starts on |
| --- | --- |
| `20-gaps-versions`, `21-gaps-sonarqube` | dispatch |
| `22-gaps-suppressions` | dispatch on main, pushes to `gaps-*` branches, and pull requests, which change `scenarios/gaps` |

`22` follows these steps, with an empty `scenarios/gaps` at the start and the end:

1. Commit `scenarios/gaps/app` to main, with `first()` suppressed and `second()` and `third()` open. A push to main starts nothing.
2. Dispatch with `expect: {"dismissed":1}`, then with `pending: true` and `expect: {"pending":true}`.
3. Suppress `second()` on main and add a `schedule` to the workflow. The scheduled run must dismiss its alert. Take the schedule out again.
4. Push branch `gaps-branch` with the suppression of `first()` removed.
5. Open a pull request that adds two suppressions and removes one. It also starts the `pull_request_target` job.

`.github/scripts/inject` holds `BASH_ENV` files that make one step see a slow code scanning or a damaged download.
