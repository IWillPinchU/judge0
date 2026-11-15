# Judge0 fork

This repository is the Judge0 service used by the OA backend. The four-language Docker image runs a Rails API and Resque workers backed by PostgreSQL and Redis. The compiler base provides the toolchains and the isolate sandbox.

## Working with the maintainer

- Treat review and design questions as read-only. Edit, rebuild, or publish when the maintainer explicitly asks for that action.
- Keep each edit to the agreed issue. If a fix would also change an API contract, deployment policy, or worker architecture, explain that choice before implementing it.
- Compare against the `newton` remote when asked. Identify the revision and distinguish repository code, documented deployment choices, and observed runtime behavior. Newton's production setup and this fork's local Compose stack have different constraints.
- Give evidence for findings. Prefer normal API requests in a disposable stack. Label fault injection as such and explain what it demonstrates. Separate a reproduced behavior from its relevance to the OA backend.
- Respect existing working-tree changes. Keep local image builds, Docker Hub pushes, and Git pushes as distinct operations.

## Branches and current OA contract

- `master` is the base for submissions-only v1. It uses one execution queue named by `JUDGE0_VERSION`. The priority-queue experiments live on `feat/intelligent-priority-queuing`. The `refactor/performance-and-security-hardening` branch contains the hardening experiments and inherits the priority-queue work. Keep that routing out of v1 unless requested.
- The OA backend submits one legacy submission per test case and stores the returned Judge0 tokens. It submits asynchronously and omits `number_of_runs`, which defaults to one.
- The OA backend constructs requests and is the only caller and callback destination in the intended deployment. Use `base64_encoded=true` for submission requests and result lookups. Output fields can contain arbitrary bytes. Status fields remain plain JSON.
- The execution worker saves the result and sends the callback inline. The OA backend queues received callbacks for processing. Its reaper checks test-case tokens when an OA submission is still processing past the candidate SLA and applies available terminal verdicts. A token still waiting in Judge0 has no verdict to apply.
- The suite API exists for possible v2 use. Keep its endpoints, data, and tests available when working on v1. Judge0-side automatic replay and a separate callback queue are outside the agreed v1 design.

## Repository map

| Path | Responsibilities |
| --- | --- |
| `app/controllers/submissions_controller.rb`, `app/helpers/isolate_runner.rb` | Single and batch submission requests, queue admission, enqueueing and result lookup |
| `app/jobs/isolate_job.rb`, `app/jobs/concerns/sandbox_executable.rb` | Legacy sandbox initialization, compile, run, verdict, cleanup and callback |
| `app/controllers/suites_controller.rb`, `app/jobs/suite_job.rb` | Compile once and run multiple cases. Overall results in `suites`, case results in `suite_test_cases` |
| `db/languages/active_four_languages.rb`, `db/seeds.rb` | Active toolchain commands and IDs for the lean image. C `50`, C++ `54`, Java `62`, Python `71` |
| `db/migrate/`, `db/schema.rb` | Existing database upgrades and fresh database loads |
| `docker-entrypoint.sh`, `scripts/{load-config,server,workers}` | Sandbox setup, config loading, API and worker startup |
| `docker-compose.yml`, `judge0.conf` | Default local stack and its mounted config |
| `deploy/docker-compose.yml`, `deploy/judge0.conf` | Standalone deployment stack and its mounted config |
| `Dockerfile`, `scripts/build.sh`, `scripts/build.ps1` | Application image and local build helpers |
| `judge0-tests/test.js`, `judge0-tests/tests/` | HTTP integration tests, mostly focused on suites |

Rails, Rack, Resque and scheduler versions are locked in `Gemfile.lock`. Compose selects the PostgreSQL and Redis images. The lean compiler base supplies C and C++ with GCC 12, Java 21, Python 3.11, and isolate v2. Verify the actual compiler image and reseed the database when changing language commands.

## Runtime details

- `scripts/load-config` sources the mounted file. Assignments there can override values supplied through Compose. ZIP uploads are disabled in both checked-in runtime configs.
- Cgroup setup reads `/proc/self/cgroup` and works under the corresponding `/sys/fs/cgroup` directory. Successful setup enables aggregate sandbox limits. If it fails, the entrypoint logs the fallback to per-process limits. That changes memory accounting and can affect JVM submissions.
- Redis uses AOF with the named `redis-data` volume. The worker launcher waits 60 seconds after signaling workers to drain. Compose allows 70 seconds for shutdown. AOF preserves queued entries according to Redis persistence settings. Jobs already removed from the queue are outside that protection.
- `MAX_QUEUE_SIZE` checks queue length before enqueuing. Concurrent requests can pass the check together, so it is not a strict capacity reservation.
- `scripts/server` and `scripts/workers` write `/api/environment` for cron with stdout redirected. Avoid printing configuration or environment values while diagnosing startup.
- Keep existing migrations intact. An index can already exist through a migration even if it is missing from an old schema snapshot. Check both migration and schema-load paths for database changes.

## Build and verify

The root Dockerfile's `production` stage is the normal build target. For a local build using the configured compiler base:

```bash
docker build --target production -t iwillpinchu/judge0-four:master-local .
JUDGE0_IMAGE=iwillpinchu/judge0-four:master-local docker compose up -d
```

The Bash and PowerShell build helpers use the sibling `../compilers` checkout to build a local compiler image before starting the root stack. Plain Compose uses the image reference in its YAML. Editing source does not update an existing image or its registry tag.

Validate Compose with `docker compose config --quiet`. For a v1 change, smoke-test `/healthz` and an asynchronous `POST /submissions`, then fetch its terminal verdict by token. Exercise `/submissions/batch` when the change affects batching or the reaper. Run `node judge0-tests/test.js` against a running stack for the broader API and sandbox suite. Set `JUDGE0_URL` if testing away from `http://localhost:2358`.

Use a separate Compose project for destructive, fault, or load tests and clean up only that project's resources. For a requested release, build and test the exact application revision, verify that runtime configs containing credentials are excluded from the image, and report the published tag or digest.
