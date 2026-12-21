# CLAUDE.md

Guidance for working in this repository: a minimal Go project template with a
devcontainer. It has one command, `cmd/myapp`, which prints build and system
information, and a `just new-project` recipe that copies the template into a new repo.

## Layout

- `cmd/myapp/main.go`: the program. `Version`, `BuildTime` and `Commit` are set at
  build time with `-ldflags -X` (see below); `getHostname` uses the swappable
  `hostnameFunc` so tests can force the error path.
- `cmd/myapp/main_test.go`: standard-library tests (no testify). `TestMainOutput`
  captures stdout from `main()`; do not name a test `TestMain(t *testing.T)`,
  since `TestMain(m *testing.M)` is special in Go.
- `justfile`: all build, test and lint commands.
- `Dockerfile` + `.devcontainer/devcontainer.json`: the dev environment (Go 1.27,
  tools pinned by version). CI builds and runs inside it.
- `.github/workflows/build.yml`: runs `just build-all` and tests in the
  devcontainer, uploads `bin/` and coverage (Codecov v5).

There are no third-party dependencies, no `internal/` packages and no HTTP server.

## Commands

Run these from the repo root (inside the devcontainer, or locally with Go 1.27+):

- Build: `just build` (writes `bin/myapp` with version info)
- Run: `just run`; hot reload: `just dev` (air, builds to `tmp/main`)
- Test: `just test` (`go test -v -race ./...`)
- Single test: `go test -race -run '^TestMainOutput$' ./cmd/myapp`
- Coverage: `just cover` (writes `coverage.txt` and `coverage.html`)
- Format and lint: `just check` (gofumpt, goimports, golangci-lint v2)
- Security audit: `just audit` (nancy and govulncheck)
- Everything CI runs: `just build-all` (check, test, audit, then five
  cross-compiled binaries in `bin/`)

## Build metadata

`just build` and `just build-all` pass
`-X main.Version=$APP_VERSION -X main.BuildTime=$BUILD_TIME -X main.Commit=$GIT_COMMIT`.
`.envrc` (direnv) exports these. Without them, the justfile falls back to `dev`, the
current UTC time and `git rev-parse --short HEAD`. A plain `go run` or `go test` keeps
the defaults `dev` and `unknown`, and `TestBuildVariables` relies on that.

## Conventions

- Format with gofumpt and goimports; `.golangci.yml` is in golangci-lint v2 format.
- Write table-driven tests with `t.Run`, and test error paths, as `getHostname` does.
- Wrap errors with `fmt.Errorf("context: %w", err)`, and document exported identifiers.
- Build output (`bin/`, `tmp/`) and coverage files are git-ignored; never commit them.
- Pin tool versions in the Dockerfile; when bumping Go, update `go.mod`, the
  Dockerfile base image tag and the README together.
- Pre-commit runs gofmt, go vet, go mod tidy, golangci-lint, detect-secrets,
  markdownlint, yamllint, hadolint and shellcheck.
