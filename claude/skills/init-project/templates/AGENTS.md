# AGENTS.md

<One paragraph: what this project is, who uses it, what it runs on, and how it ships.> These are the project's requirements for every contributor and coding agent.

## Commands

```
<set up from a clean clone, with locked dependencies>
<lint>
<unit tests>
<build>
<run, or self-test: exit 0 = pass>
```

- <Notes: what needs a desktop session, real hardware, network, secrets, ...>

## Contributing

- Branch from `main`; changes reach it through a pull request with the `ci` check passing.
- <Review expectations, and anything a contributor must run or update before a PR.>

## Design decisions to preserve

- **<Decision>.** <Why.>

## Upstream

<Only for projects built on an open-source upstream; delete otherwise.>

- Upstream: <repository>, tracking <release or branch>.
- Extension points used: <APIs, plugins, hooks>. Prefer these to changing upstream code.
- Divergence: <where patched upstream code lives, why each patch exists, which were offered upstream>.
- Updating: <how to move to a new upstream release>.

## Production

<Only for deployed projects; delete otherwise.>

- Environments: <names, and how they differ>.
- Deployment and configuration: <tooling>, run by <who>. Coding agents don't deploy or change production on their own.
- Health checks and rollback: <how>.
- Configuration: required settings are listed in `.env.example`; secrets come from <environment or secret store>.

## Versioning and releases

- The version lives only in `<file>` (`<symbol>`).
- Releases: <direct stable releases, or release candidates with an acceptance checklist, and why>.

## Current state

- **Releases:** <latest release, current RC and acceptance issue if any>.
- **Feature freeze:** <none, or what is frozen until when>.
- **In progress:** <issues or PRs>.
