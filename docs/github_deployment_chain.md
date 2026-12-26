# GitHub Deployment Chain

This repository uses GitHub Actions as the visible hosted deployment signal for
the `add-router` branch while the GitHub deployment chain is being hardened.
This page records the current repository controls and the evidence that should
exist before treating a release path as production-ready.
Legacy Travis CI configuration has been removed so the public repository only
advertises the GitHub Actions chain that is actually maintained.

## Repeatable Audit

Run:

```sh
bin/audit-github-deployment-chain --branch master
bin/audit-github-deployment-chain --branch add-router
```

The audit is read-only. It uses the GitHub CLI and prints repository metadata,
branch protection, repository rulesets, active workflows, checked-in workflow
visibility, router container package visibility, and recent branch runs. If
`gh` is not on `PATH`, set `GH_BIN` to the executable path.

Use the clean-CI gate before treating a pushed branch head as verified:

```sh
bin/audit-github-deployment-chain \
  --branch add-router \
  --require-clean-latest-ci \
  --require-clean-latest-ci-logs
```

Those modes exit non-zero when the latest `CI` run is missing `Fast Checks` or
`Full Verify`, has unexpected jobs, has skipped jobs, has pending/failed jobs,
or when the hosted logs contain high-signal warning, deprecation, skipped-test,
rawsocket reset, or connection-noise patterns.

To check the separate **under two minutes** objective on an exact pushed
checkout, use:

```sh
bin/audit-github-deployment-chain --branch "$(git branch --show-current)" \
  --require-ci-under-two-minutes --require-clean-latest-ci-logs
```

The timing option requires a clean CI job inventory and a first attempt.
It measures GitHub's `createdAt` to `updatedAt` for the completed run, including
queueing, uploads and final aggregation. Later metadata updates can overstate
the interval. A rerun, a nonpositive interval or a duration of 120 seconds or
more cannot certify the objective. This is an audit, not a workflow timeout.
Compare coverage summaries and mutation artifacts with the baseline separately;
passing an unchanged floor does not by itself establish equal coverage.

For CI-only changes, use fresh directories and the full checkout SHAs of two
independently verified green CI runs with identical tested sources. Do not mix
attempts or use an unrelated branch as a baseline:

```sh
gh run download "$BEFORE_RUN" -D "$BEFORE_DIR"
gh run download "$AFTER_RUN" -D "$AFTER_DIR"
python3 tool/compare_ci_evidence.py \
  --before "$BEFORE_DIR" --before-sha "$BEFORE_SHA" \
  --after "$AFTER_DIR" --after-sha "$AFTER_SHA"
```

The comparison requires the same measured source lines in five LCOV reports
and checks previously covered lines individually. It compares all 34 scored
mutation targets by ID and rejects changes to test/source fingerprints, viable
denominators or equivalences, including a lost assertion kill masked by a new
kill elsewhere. It compares reports, not the authenticity of downloads or
the benchmark results; it does not replace the per-run raw evidence checks.

When optimizing the runner itself, append `--verify-runner-change` to that
comparison. Both full commits must be present locally. The comparator pins
each runner digest to its commit, rejects changes to tested inputs and
rechecks the per-mutant raw log digests, classifications, completed test
names (including duplicates) and assertion failures. Keep both artifact
trees intact, including per-shard control logs. A failed or partial reference
cannot certify no loss.

For workspace-only non-native Dart groups, `--precompile-test-cli` creates
a private JIT snapshot of the resolved package:test command once per job.
It does not snapshot the tests, mutated sources or results. Every mutant
still runs in a new process with the same test arguments and deadline.
Normal `dart test` runs before and after each target. An additional clean
control must match the canonical case inventory, platform, reporter version
and outcomes before any mutant runs. A failed control aborts the job.
Native, standalone and Flutter targets use the original launcher.

The protected `Full Verify` joins Rust/native tooling, VM coverage and package
consumers on separate runners. All three validate the same-run ffi-test artifact.
The benchmark suite and its child coverage stay inside the VM job; library
and packaging coverage still come from the same raw results. Only the native
mutation group needs that binary. Router binding and MCP use separate complete
inventory merges (three and ten partitions respectively). An absent shard,
failed job, mismatched source or corrupt outcome prevents success. No test
result is cached. The standalone benchmark and release workflows are unchanged.

Use log-scan mode without failing the audit when manually triaging a run:

```sh
bin/audit-github-deployment-chain --branch add-router --scan-latest-ci-logs
```

The log scan intentionally avoids broad `error` and `failed` matching because
passing test names and Rust summaries currently include benign strings such as
`BCRYPT check password failed` and `0 failed`. Job status is the authoritative
source for real failed work.

Use the dedicated Dart package evidence gate before treating package metadata
or package release inputs as validated:

```sh
bin/audit-github-deployment-chain \
  --branch add-router \
  --require-clean-dart-package-publish-dry-run
```

That gate checks the latest `Dart Package Publish Dry Run` workflow, verifies
the expected `Publish Dry Run` job completed successfully, and confirms the
checked-out head has not changed any package-publish-sensitive inputs since
that workflow run. Docs-only checkpoints can therefore stay valid without
rerunning package archive validation, while package metadata or pubspec changes
must be covered by a fresh dedicated dry-run.

Use the dedicated native release evidence gate before treating native FFI
artifacts or release-preview inputs as validated:

```sh
bin/audit-github-deployment-chain \
  --branch add-router \
  --require-clean-native-release-dry-run
```

That gate checks the latest manual `Native Artifacts` dry-run, verifies the
Linux, macOS, and Windows matrix plus `Publish GitHub Release` preview job,
confirms the `native-release-preview` artifact was uploaded, confirms the
dry-run tag did not create a GitHub Release, and fails when checked-out native
release-sensitive inputs changed after that run.

Use the release-candidate readiness view when deciding whether the current
branch head is feature-wise ready to tag as an RC:

```sh
bin/audit-github-deployment-chain --branch add-router --show-rc-readiness
```

Use the strict RC gate only when the remaining operator-owned blockers are
expected to be resolved:

```sh
bin/audit-github-deployment-chain --branch add-router --require-rc-ready
```

The RC view is read-only. It combines candidate-branch clean CI, clean hosted
logs, workflow visibility, router package visibility, hosted Dart package
publish dry-run evidence, hosted native release dry-run evidence, default-branch
protection readiness, RC tag/prerelease evidence, and strict Dart package
readiness. When Dart package readiness is the blocker, the audit prints the
package release-order plan so the current `connectanum_core` ->
`connectanum_client` dependency decision is visible in the same output. For
each not-ready gate, the RC view also prints a concrete next action so the
remaining operator/release choices can be followed without re-reading the full
deployment plan. When no local or GitHub RC tag points at the checked-out head,
the same view also inventories existing local and GitHub RC tags and reports
whether each one is stale for the current candidate.

Use the router package gate before treating the router image release path as
ready:

```sh
bin/audit-github-deployment-chain --branch add-router --require-router-package
```

That mode is also read-only. It intentionally exits non-zero until
`ghcr.io/konsultaner/connectanum-router` is visible through public GHCR
registry metadata or, as a compatibility fallback, through GitHub Packages
metadata after the router image workflow is promoted and validated.

Use the workflow visibility gate before treating checked-in workflows as
available on GitHub Actions:

```sh
bin/audit-github-deployment-chain --branch add-router --require-workflows-visible
```

That mode exits non-zero while checked-in workflows, currently
`.github/workflows/router-image.yml`, are not discoverable through the GitHub
Actions API. It is read-only and does not promote workflows to the default
branch.

Use strict mode when the repository is ready for the branch-protection gap to
be enforced by automation:

```sh
bin/audit-github-deployment-chain --branch master --strict
```

Use the operator plan mode to print the exact required-status-check payload
without changing repository policy:

```sh
bin/audit-github-deployment-chain --branch master --show-required-checks-plan
```

## RC Promotion Checklist

Before calling a branch head RC-ready, keep the order boring and observable:

1. Confirm the candidate branch head has clean hosted `CI` and clean hosted
   logs with `--require-clean-latest-ci --require-clean-latest-ci-logs`.
2. Confirm dedicated package/release evidence with
   `--require-clean-dart-package-publish-dry-run` and
   `--require-clean-native-release-dry-run`.
3. Apply or confirm branch protection on `master` only after operator approval.
   The minimal required checks are `Fast Checks` and `Full Verify`.
4. Promote `.github/workflows/router-image.yml` through the default branch,
   run a manual dry-run, then publish and validate
   `ghcr.io/konsultaner/connectanum-router` only after the image tag and
   publish approval are explicit.
5. Choose the RC tag and prerelease naming, then create the GitHub prerelease
   only after the native release dry-run and package release-order evidence are
   still current. Project SemVer prerelease tags such as `v0.1.0-rc.2` are
   treated as GitHub prereleases by the Native Artifacts workflow even when the
   workflow is triggered by a tag push; stable manual release dispatches still
   require explicit approval.
6. Decide the Dart package release order and ownership before any pub.dev
   publish. The current dependency order is `connectanum_core` before
   `connectanum_client`.

## Current GitHub Controls

Snapshot date: 2026-05-19.

- Repository: `konsultaner/connectanum-dart`
- Visibility: public
- Default branch: `master`
- Active development branch: `add-router`
- Repository rulesets: none
- Auto-merge: disabled
- Delete branch on merge: disabled

`master` is protected. The current protection requires one approving review
from a code owner and disallows force pushes and branch deletion.

`master` now has the release-critical required status checks configured. A
clean release branch should continue to require at least:

- `Fast Checks`
- `Full Verify`

GitHub Actions now exposes the checked-in router image workflow, and
`ghcr.io/konsultaner/connectanum-router` is reachable through the public GHCR
registry metadata endpoint. The remaining router image release decision is the
candidate tag/publish policy for the current promoted head: existing registry
metadata currently proves package visibility, not that the current branch head
has been published as the selected RC image. Manual router image workflow
dispatches are kept dry-run by default until that promotion path is explicitly
approved. Router image publish builds request max-level provenance and SBOM
attestations; dry-run cache-only builds keep image attestations disabled
because there is no registry image to attach them to.
Manual dry-runs upload `router-image-preview/router-image-metadata.md` so the
resolved tags, labels, publish mode, and attestation settings are available as
a downloadable artifact as well as an Actions step summary.

`add-router` is not protected. That is acceptable for the active development
branch only while every pushed slice is watched manually and recorded in
`docs/project_state.md`.

Do not change branch protection silently from an autonomous continuation. Adding
or changing required checks affects merge policy and should be treated as an
operator decision. Once approved, keep the required checks minimal and stable;
path-filtered benchmark workflows should stay release evidence unless GitHub
rules are adjusted to avoid blocking unrelated changes.

## Release Evidence Policy

A deployment-chain slice is considered clean only when all relevant evidence is
available:

- Local `bin/test-fast` before substantial changes.
- Local `bin/verify` before handoff for code, workflow, or release behavior
  changes.
- Hosted GitHub `CI` success for the pushed head.
- Read-only clean-CI audit for the pushed head:
  `bin/audit-github-deployment-chain --branch add-router --require-clean-latest-ci --require-clean-latest-ci-logs`
  should report no skipped, pending, failed, missing, or unexpected `CI` jobs,
  and no high-signal warning/deprecation/skipped-test/reset/connection-noise
  log matches.
- Dedicated Dart package publish dry-run evidence for package-release inputs:
  `bin/audit-github-deployment-chain --branch add-router --require-clean-dart-package-publish-dry-run`
  should report a successful `Publish Dry Run` job that covers the checked-out
  package-publishing inputs.
- Additional hosted workflow evidence when the slice changes release behavior:
  native artifact matrix, release dry-run, validation prerelease, WAMP profile
  benchmark gate, kTLS validation, or diagnostics as appropriate.
- Run IDs and any remaining blockers recorded in `docs/project_state.md` and
  the active execution plan.

Expected benign log matches outside the audit pattern must be called out
explicitly. Current known benign strings include passing test names such as
`BCRYPT check password failed` and Rust result summaries containing `0 failed`.

## Current Evidence

For the latest branch-head status, run the clean-CI audit command above. The
items below are pinned deployment-chain checkpoints, not a replacement for the
live audit:

- `add-router` RC tag evidence checkpoint `e25c0c7` passed GitHub `CI` run
  `26111109838`: `Fast Checks` and `Full Verify` completed successfully.
- The strict deployment-chain audit passed for `e25c0c7` on 2026-05-19 with
  `--require-clean-latest-ci`, `--require-clean-latest-ci-logs`,
  `--require-clean-dart-package-publish-dry-run`,
  `--require-clean-native-release-dry-run`,
  `--require-clean-router-image-dry-run`, and `--require-router-package`.
  The router package visibility gate reported public registry tag
  `v0.1.0-rc.1` with manifest digest
  `sha256:45d168f29a2b4c1c187ed21ff18c0f0539703b66c2709422cc414b360966b737`.
  The RC-readiness view now reports the existing local and GitHub tag
  `v0.1.0-rc.1` as stale because both point at `47bbf9c`, not the checked-out
  head `e25c0c7`.
  RC readiness remains blocked on current-head RC tag/prerelease selection;
  pub.dev publishing remains deferred for package ownership, version, and
  release-order decisions.
- `add-router` router package visibility checkpoint `65caf71` passed GitHub
  `CI` run `26105461957`: `Fast Checks` and `Full Verify` completed
  successfully.
- The strict deployment-chain audit passed for `65caf71` on 2026-05-19 with
  `--require-clean-latest-ci`, `--require-clean-latest-ci-logs`,
  `--require-clean-dart-package-publish-dry-run`,
  `--require-clean-native-release-dry-run`,
  `--require-clean-router-image-dry-run`, and `--require-router-package`.
  The router package visibility gate reported public registry tag
  `v0.1.0-rc.1` with manifest digest
  `sha256:45d168f29a2b4c1c187ed21ff18c0f0539703b66c2709422cc414b360966b737`.
  The RC-readiness view now reports the existing local tag `v0.1.0-rc.1` as
  stale because it points at `47bbf9c`, not the checked-out head. Local
  `bin/verify` passed after the audit change.
  RC readiness remains blocked on current-head RC tag/prerelease selection;
  pub.dev publishing remains deferred for package ownership, version, and
  release-order decisions.
- `add-router` release-readiness checkpoint `a523dab` passed GitHub `CI` run
  `25258282648`: `Fast Checks` completed in 5m51s and `Full Verify` completed
  in 8m03s.
- Hosted log scanning for `25258282648` found no warning, deprecation,
  skipped-test, reset, connection-noise, panic, or failure patterns.
- GitHub `Dart Package Publish Dry Run` run `25258282651` passed on
  `a523dab` in 22s and covers the checked-out package-publishing inputs. The
  strict package-release gate still intentionally blocks on
  `connectanum_client` depending on private workspace package
  `connectanum_core`, so a real publish still needs package ownership, public
  version, and release-order decisions.
- The clean deployment-chain audit passed for `a523dab` on 2026-05-02 with
  `--require-clean-latest-ci`, `--require-clean-latest-ci-logs`,
  `--require-clean-dart-package-publish-dry-run`, and
  `--require-clean-native-release-dry-run`. Manual `Native Artifacts` dry-run
  `25192553399` remains relevant because no native-release-sensitive inputs
  changed after its covered commit.
- The release-candidate readiness view for `a523dab` reports the hosted CI,
  hosted CI log, Dart package dry-run, and native release dry-run gates as
  ready. Remaining not-ready gates are operator/deployment decisions: configure
  required status checks on `master`, promote `.github/workflows/router-image.yml`
  through `master`, validate/publish the GHCR router package, choose and push
  an RC tag, create the GitHub prerelease, and approve the Dart package release
  order.
- `add-router` deployment-diagnostic checkpoint `379775a` passed GitHub `CI`
  run `25206934156`; `Fast Checks` and `Full Verify` completed successfully.
- Hosted log scanning for `25206934156` found no warning, deprecation,
  skipped-test, reset, connection-noise, panic, or failure patterns.
- GitHub `Dart Package Publish Dry Run` run `25206934146` passed on
  `379775a`, and `WAMP Profile Benchmarks` run `25206934162` passed on the
  same head.
- The clean deployment-chain audit passed for `379775a` on 2026-05-02 with
  `--require-clean-latest-ci`, `--require-clean-latest-ci-logs`,
  `--require-clean-dart-package-publish-dry-run`, and
  `--require-clean-native-release-dry-run`. Manual `Native Artifacts` dry-run
  `25192553399` remains relevant because no native-release-sensitive inputs
  changed after its covered commit.
- The workflow-visibility gate still intentionally fails until
  `.github/workflows/router-image.yml` is visible through GitHub Actions; the
  audit now reports whether each hidden checked-in workflow is missing from the
  default branch, needs deeper workflow-state/settings triage, or needs a retry
  because GitHub content lookup was inconclusive.
- `add-router` public CI surface cleanup checkpoint `0b765fd` passed GitHub
  `CI` run `25200862348`: `Fast Checks` completed in 5m33s and `Full Verify`
  completed in 8m01s.
- Hosted log scanning for `25200862348` found no warning, deprecation,
  skipped-test, reset, connection-noise, panic, or failure patterns.
- The clean deployment-chain audit passed for `0b765fd` on 2026-05-01 with
  `--require-clean-latest-ci`, `--require-clean-latest-ci-logs`,
  `--require-clean-dart-package-publish-dry-run`, and
  `--require-clean-native-release-dry-run`. The latest Dart package publish
  dry-run and native release dry-run remain relevant because the Travis cleanup
  changed no package-publish-sensitive or native-release-sensitive inputs.
- `add-router` deployment-audit checkpoint `425385d` passed GitHub `CI` run
  `25195627202`: `Fast Checks` completed in 5m40s and `Full Verify` completed
  in 6m50s.
- `WAMP Profile Benchmarks` run `25195627213` passed on `425385d` in 8m00s,
  covering the WAMP profile gate after the native worker readiness test fix.
- The clean deployment-chain audit passed for `425385d` on 2026-05-01 with
  `--require-clean-latest-ci`, `--require-clean-latest-ci-logs`,
  `--require-clean-dart-package-publish-dry-run`, and
  `--require-clean-native-release-dry-run`.
- Hosted log scanning for `25195627202` found no warning, deprecation,
  skipped-test, reset, connection-noise, panic, or failure patterns.
- GitHub `Dart Package Publish Dry Run` run `25195627219` passed on
  `425385d` and covers the native WAMP worker test change under `packages/**`.
- Manual `Native Artifacts` dry-run `25192553399` passed on `4267e7a`, covered
  Linux x64, Linux arm64, macOS Apple Silicon, macOS Intel, Windows x64, and
  the dry-run `Publish GitHub Release` job, uploaded `native-release-preview`,
  accepted `ct-ffi-v2026.04.30-dry-run.4267e7a`, and did not create or update a
  GitHub Release. It remains relevant for `425385d` because no
  native-release-sensitive inputs changed after that run.

- `add-router` deployment-audit checkpoint `1b5686f` passed GitHub `CI` run
  `25187265086`: `Fast Checks` completed in 5m36s and `Full Verify`
  completed in 8m01s.
- The clean-CI audit passed for `1b5686f` with
  `--require-clean-latest-ci --require-clean-latest-ci-logs`; hosted CI logs
  had no high-signal warning, deprecation, skipped-test, panic, broken-pipe,
  reset, timeout, or connection-noise matches.
- GitHub `Dart Package Publish Dry Run` run `25187265107` passed on
  `1b5686f`; it covers the checked-out package-publishing inputs and keeps the
  current `connectanum_core` before `connectanum_client` release-order blocker
  visible without publishing to pub.dev.
- The branch-head deployment-chain audit passes the clean main `CI`, clean
  hosted `CI` log, and clean/relevant Dart package dry-run gates for
  `1b5686f`.
- Manual `Native Artifacts` dry-run `25166714340` remains clean and relevant
  for `1b5686f` because no native-release-sensitive paths changed after
  `7098c54`.
- `add-router` deployment-audit checkpoint `c8b6a13` passed GitHub `CI` run
  `25172656687`: `Fast Checks` completed in 5m37s and `Full Verify`
  completed in 8m10s.
- The clean-CI audit passed for `c8b6a13` with
  `--require-clean-latest-ci --require-clean-latest-ci-logs`; hosted CI logs
  had no high-signal warning, deprecation, skipped-test, panic, broken-pipe,
  reset, timeout, or connection-noise matches.
- `out/production` generated output is no longer tracked by Git; `/out/`
  remains ignored and `git ls-files out` returns zero tracked paths.
- GitHub `Dart Package Publish Dry Run` run `25170846455` passed on
  `a4818c8` and remains relevant for `c8b6a13` because no
  package-publish-sensitive inputs changed after that run.
- Manual `Native Artifacts` dry-run `25166714340` passed on `7098c54`,
  uploaded `native-release-preview`, accepted
  `ct-ffi-v2026.04.30-dry-run.7098c54`, and did not create a GitHub Release.
  It remains relevant for `c8b6a13` because no native-release-sensitive inputs
  changed after `7098c54`.
- The current audit gates pass for clean main `CI`, clean hosted `CI` logs,
  clean/relevant Dart package dry-run evidence, and clean/relevant native
  release dry-run evidence on the current branch head.
- `bin/audit-github-deployment-chain` falls back to the unfiltered branch run
  list when GitHub's workflow-filtered run list temporarily lags a freshly
  completed run, avoiding false negatives in deployment-chain evidence checks.
- `add-router` commit `3db2bbe` passed GitHub `CI` run `25089948391`.
  `Fast Checks` and `Full Verify` completed successfully, and the clean-CI
  audit reported no skipped, pending, failed, missing, or unexpected `CI` jobs.
- Hosted log scanning for `25089948391` found no real warnings, deprecations,
  rawsocket reset noise, timeouts, cancellations, or errors. The only matches
  were expected benign strings: a passing bcrypt negative-test name and Rust
  `0 failed` summaries.
- `a3ae4a3` added the branch-protection operator plan. The audit now prints
  the required-status-check payload for `Fast Checks` and `Full Verify`
  without mutating GitHub repository policy.
- `1769982` added the clean-latest-CI audit gate. The main `CI` workflow now
  contains only `Fast Checks` and `Full Verify`.
- `5441730` removed the duplicate manual-only WAMP profile job from main `CI`;
  canonical WAMP profile gates remain in the dedicated
  `WAMP Profile Benchmarks` workflow.
- `ee32ad3` added Dart package release-readiness blocker reporting. GitHub
  run `25084695572` passed and surfaced the current
  `connectanum_client` -> private `connectanum_core` blocker without
  publishing to pub.dev.
- `d9cbd81` added the dedicated non-mutating Dart package publish dry-run
  workflow.
- `be29fe6` added the router image dry-run/manual publish-approval gate before
  default-branch workflow promotion.
- `1b95c9d` passed the dedicated `WAMP Profile Benchmarks` run
  `25071505445`.

The next deployment-chain improvement should either apply the approved branch
protection settings, promote and validate the router image workflow/package, or
continue tightening release evidence around GitHub Releases and Dart package
publishing without publishing stable artifacts.
