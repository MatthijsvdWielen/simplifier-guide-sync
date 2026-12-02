# {{page-title}}

![How the files move between GitHub and Simplifier](images/sync-flow.svg)

| Files | Edited in | How they move |
|---|---|---|
| FHIR resources | GitHub (`main`) | GitHub → Simplifier, through Simplifier's GitHub link |
| This guide: pages, images, style, settings | Simplifier | Simplifier → GitHub (`simplifier` branch), through the workflow |

Each run of the workflow:

1. Downloads this project with Firely Terminal (read only).
2. Copies the guide folder to the `simplifier` branch as one commit: added, changed and deleted files.
3. Adds nothing when nothing changed.

The `simplifier` branch is a backup with history. Nothing reads from it, and nobody needs to work on it.
