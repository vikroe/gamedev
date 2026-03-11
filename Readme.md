### Gamedev Red

Project structure draft:

- [docs/project_structure.md](docs/project_structure.md)

## Pre-commit hook

This repository includes a strict pre-commit hook in `.githooks/pre-commit`.
It runs:

- `gdlint .`
- `gdformat --check .`

Enable it locally:

```powershell
git config core.hooksPath .githooks
```
