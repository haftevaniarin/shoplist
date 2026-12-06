# Jot & Shop privacy page

A standalone, responsive privacy policy and support page for GitHub Pages. No build step, packages, scripts, custom domain, or third-party fonts are needed.

## Publish with GitHub

The app repository is private. For free hosting without publishing the app source, create a separate **public** repository named `jot-and-shop-privacy` under `haftevaniarin`. Upload the files **inside this folder** to that repository's root, so `index.html` is at the top level.

1. Review the policy and confirm that the support address `jotandshop@gmail.com` is correct before publishing.
2. Commit `index.html`, `.nojekyll`, and this README to the new repository's `main` branch.
3. Open the new repository's **Settings → Pages**.
4. Choose **Deploy from a branch**, select **main** and **/(root)**, then **Save**.
5. Wait for GitHub Pages to finish deploying. Open the page and check that the email link works.

The expected URL for that account and repository name is:

```text
https://haftevaniarin.github.io/jot-and-shop-privacy/
```

Use the URL GitHub shows in Pages settings if you choose a different repository name. You do not need a custom domain; leave the custom-domain field blank and keep HTTPS enabled.

Once live, enter that URL as the **Privacy Policy URL** in App Store Connect. The page also has a support contact, so it can serve as your **Support URL**. Add an accessible Privacy Policy link in the iOS app pointing to the live URL before submission.

To update the published policy, edit `index.html` in the public repository and commit to `main`. GitHub Pages will redeploy automatically. Keep the last-updated date accurate.

The page in this folder is not automatically published by changes to the private app repository. Copy any later edits into the public website repository.

GitHub instructions: [Configure a publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site).

## Preview locally

From this folder, run `python3 -m http.server 8765 --bind 127.0.0.1` and visit `http://127.0.0.1:8765/`. Stop the server with Control-C when finished.
