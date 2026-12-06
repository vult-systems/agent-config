"""Builds the per-shot render report shown to supervisors."""


def latest_versions(renders):
    """Return the newest render of each shot, ordered by shot name.

    renders is a list of dicts with "shot", "version" and "path" keys.
    """
    result = []
    for r in renders:
        newer = [o for o in renders if o["shot"] == r["shot"] and o["version"] > r["version"]]
        if not newer and all(x["shot"] != r["shot"] for x in result):
            result.append(r)
    return sorted(result, key=lambda r: r["shot"])


def build_report(renders):
    lines = []
    for r in latest_versions(renders):
        lines.append(f'{r["shot"]}  v{r["version"]:03d}  {r["path"]}')
    return "\n".join(lines)
