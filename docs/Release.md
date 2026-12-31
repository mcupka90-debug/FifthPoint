# Fifth Point release and documentation workflow

## CurseForge 1.0.0

Use the existing project **Fifth Point** (project 1895574). The last uploaded file was 0.10.3 Beta; CurseForge confirmed the project was approved and published by email on December 31, 2026. Version 1.0.0 is a local release prepared for upload, not yet published. Do not create a duplicate project or re-upload the same file.

1. Before public upload, complete the live-client checks in `Public-Release-Checklist.md` and check current moderation status. The release filename and version are already prepared for **Release**, but the simulations are not a live game test.
2. Project icon: `FifthPoint-400.png`; optional promotional banner: `FifthPoint-Release-Banner.png` (illustration, not screenshot). Copy `CurseForge-1.0.0-Summary.txt` and `CurseForge.txt` into the appropriate project summary and description fields.
3. Select exact **WoW Forever 1.60.1**, Release file type and `Fifth Point 1.0.0` as display name. Upload `FifthPoint-1.0.0.zip`, NOT the source ZIP. Paste `CurseForge-1.0.0-Changelog.txt` into the file changelog. Do not tag untested clients. Wait for moderation and confirm the public file is downloadable.
4. Preserve LICENSE and font notices. Add the wiki URL once hosting is verified; do not use a placeholder link.

## Wiki hosting (GitHub Pages)

This `docs/` folder is a ready-to-host static documentation site. It has no login, backend, tracking or dependencies. Open `docs/index.html` locally for a preview. After pushing the extracted source tree to a public GitHub repository, open Settings → Pages, choose Deploy from a branch, select `main` and `/docs`, save. GitHub displays the published URL after deployment. Add that exact URL to CurseForge's description or project links. Public repositories on GitHub Free support this workflow.

Official guide: https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site

## GitHub Actions

Push to main or open a pull request to build and test. In Settings → Secrets and variables → Actions set `CF_PROJECT_ID` to the numeric project ID and `CF_API_TOKEN` to a dedicated upload token. Never expose the token. To publish *one* reviewed build, use Actions > Fifth Point > Run workflow on main, enter the public changelog, and explicitly select Upload. Versions ending in `-beta` upload as Beta; ordinary x.y.z versions upload as Release. The workflow never uploads from a push or pull request. Confirm the returned file ID in the author dashboard. Do not enable a separate automated packager simultaneously.

Build locally: `python3 tools/package.py` (Python 3, FontTools, Lua 5.1 or texlua). Keep packaged ZIPs and player credentials out of Git.
