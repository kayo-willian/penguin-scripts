# Contributing to Penguin Scripts

[Português (Brasil)](docs/pt-BR/CONTRIBUTING.md)

Keep changes within the roadmap and preserve the shell interface and legacy launchers. Use English Conventional Commits. Describe the results of testing and any distribution or version that was not verified.

## Checks

Install Bash, ShellCheck and Bats from the distribution or their upstream projects. Run the checks as a regular user.

```bash
bash tests/check.sh
```

Compatibility runs on Debian, Ubuntu and Fedora containers. The Service VMs workflow uses disposable virtual machines and runs network-facing daemons only inside the guests. Dispatch Clean Post-install VMs to install the desktop and server profiles in separate fresh guests. Run privileged installation, network and security tests in disposable VMs, never on a workstation or production system. A dry run should validate input and display planned changes without asking for sudo or modifying state. Tests should use a temporary directory and mock privileged commands when possible.

## Automated maintenance

Dependabot proposes GitHub Actions updates weekly. Compatibility and service VM failures from pushes to `main` create or update an issue using a job token limited to issue permissions. The notifier does not run on pull requests. Keep secrets, diagnostics and unredacted command output out of issue bodies and test fixtures.

| Assistant | Suitable use | Review |
| --- | --- | --- |
| GitHub Copilot | Suggest small test and documentation changes during editing | Review every edit for argument handling, shell quoting and side effects. Copilot was evaluated as a workflow option without a product trial. |
| Coding agents | Investigate CI failures and prepare testable patches across modules | Use isolated branches for proposed changes and review the diff and actual test results. Coding-agent-assisted implementation was exercised in this repository. |

An authoring bot or AI agent may propose, explain and test a change. A human maintainer must approve it before merge, and the agent must have no approval, merge or release credential for its own proposed work. Apply the same policy to Dependabot. Never configure automated self-approval or authorize release solely from an agent's report. Record human review in the pull request. Repository-level enforcement depends on GitHub rules configured by the maintainer.

## Release gate

Review the [roadmap](ROADMAP.md) and resolve open stability items. Check the exact release commit with the test suite, the three-distribution compatibility matrix and service VM tests. Use clean supported guests to verify the post-install profiles and representative privileged workflows, including configuration backup and recovery. Document any distribution-specific assumptions in both languages. A human maintainer reviews the evidence and authorizes the stable tag and GitHub release.


## Standalone maintenance

Edit the canonical modules or `tools/generate-standalone.mjs`, not generated copies. With Node.js in the development environment, run `node tools/generate-standalone.mjs` and `node tools/generate-standalone.mjs --check` from the root. Run `bash tests/standalone.sh` for syntax, help and isolated preview checks. End users need neither Node.js nor test tools.

Before submitting a standalone change, inspect `git diff --stat` and `git diff -- standalone/` after regeneration. Include the canonical source and regenerated output in the same change. If regeneration touches unrelated scripts, investigate the cause rather than editing generated files manually. Report which checks actually ran.
