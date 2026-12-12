# Creating the GitHub repository

Create an empty GitHub repository without an initial README, licence or .gitignore. The example uses XargonWan/retroxr-mod-christmas. Substitute your own repository name if needed.

Extract the archive and open a terminal in the folder containing mod.json. Keep the hidden .github directory and .gitignore. GitHub Actions must be enabled.

```sh
git init -b main
git add .
git ls-files .github/workflows/release.yml
git commit -m "feat: add Christmas Decorations for RetroXR"
git remote add origin https://github.com/XargonWan/retroxr-mod-christmas.git
git push -u origin main
```

The first push to main publishes the version in mod.json (v0.3.1) after checks pass. To run checks before publication, push a feature branch and open a pull request against main. GitHub supplies the release token. Allow Actions to write repository contents for the release job.

## Optional mod.io upload

Before pushing, open Settings → Secrets and variables → Actions. Add MODIO_PAT as a repository secret with read and write access. If the mod.io name_id differs from the repository name, set MODIO_MOD_SLUG as a repository variable to the last part of the mod URL. A name_id has only letters, digits and hyphens; an underscore is turned into a hyphen. Never commit a token. A new listing starts private. Check the listing and logo before changing visibility.

With no token, GitHub Releases still works. To retry mod.io, run Actions → Release → Run workflow on main at the release commit. The workflow reuses the release ZIP and notes.

## Maintenance

Subsequent versions come from Git tags and commit messages. Use feat for a minor release, fix or perf for a patch. Documentation-only commits prefixed with docs do not trigger another release. See README.md for local tests. The release ZIP includes the runtime files and licensing material. The trailer, rendered with the mod assets and original music, and the room overview stay in docs/media. The trailer contains flashing lights.
