# CLAUDE.md

ShotTrack is a PySide6 desktop tool that artists use to track render output for their shots. It runs from source on lab workstations.

## Commands

```
python -m pytest
python -m shottrack
```

## Design decisions to preserve

- **No new dependencies without approval.** Lab machines install from the locked `requirements.txt`.
- **`vendor/framehooks` is upstream code** (the render farm's client library, tracked at its v3.2 release). Don't modify it; use its extension points.

## Current state

- **Feature freeze** until v2.0: fixes only, no new features.
