# Simplifier pages sync: demo

This repository shows how a team can keep its FHIR resources in GitHub while writing its implementation guide in Simplifier's IG editor, and still have the guide in GitHub.

| Branch | What's on it | Who writes it |
|---|---|---|
| `main` | FHIR resources (`input/`) and the workflow | People, in GitHub. Simplifier imports the resources through its GitHub link |
| `simplifier` | The guide: pages, images, style and settings (`guides/`) | Only the workflow, copied from Simplifier |

The guide itself is edited in Simplifier (a demo project on simplifier.net). Nobody works on the `simplifier` branch: it's a copy with history.

## Try it

1. Edit a page of the guide in Simplifier.
2. In this repository, go to **Actions → Sync Simplifier pages → Run workflow**.
3. Open the `simplifier` branch and look at its latest commit: only your change is in it.

Deleting a page in Simplifier deletes it on the branch at the next run; the old version stays in the branch's history.

## How it's built

The workflow ([`.github/workflows/sync-simplifier-pages.yml`](.github/workflows/sync-simplifier-pages.yml)) runs the Simplifier pages sync action in branch mode. The action downloads the Simplifier project with Firely Terminal (read only) and commits the guide folder to the `simplifier` branch. The action isn't published yet, so this repository holds a copy in `.github/actions/simplifier-pages-sync/`.
