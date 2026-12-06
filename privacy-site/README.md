# Jot & Shop privacy page

A standalone, responsive privacy policy and support page for GitHub Pages. No build step, packages, scripts, custom domain, or third-party fonts are needed.

## Publish from the existing shoplist repository

The included workflow at `.github/workflows/privacy-pages.yml` publishes just `index.html` and `.nojekyll` from this folder. The app's source code and internal documentation are excluded from the website artifact. No separate repository or custom domain is needed.

1. Review the policy and support address `jotandshop@gmail.com`.
2. In [shoplist Pages settings](https://github.com/haftevaniarin/shoplist/settings/pages), change **Build and deployment → Source** to **GitHub Actions**. Leave **Custom domain** empty and keep HTTPS enabled.
3. Commit this folder and `.github/workflows/privacy-pages.yml`, then push or merge them into the repository's **main** branch. The workflow runs automatically when the page or workflow changes on `main`.
4. Open [Actions](https://github.com/haftevaniarin/shoplist/actions), select **Deploy privacy page**, and wait for the deployment to succeed. If the changes were already on `main` before you enabled Pages, select **Run workflow**, choose **main**, and run it manually.
5. Open the deployed URL and check that the page and support email link work.

The expected URL is:

```text
https://haftevaniarin.github.io/shoplist/
```

Use the URL shown by the successful deployment if it differs. Keeping the source repository private requires a GitHub plan that supports Pages for private repositories. The privacy website itself must be publicly accessible.

Once live, enter the URL as the **Privacy Policy URL** in App Store Connect. The page also has a support contact, so it can serve as your **Support URL**. Add an accessible Privacy Policy link in the iOS app pointing to the live URL before submission.

To update the policy, edit `privacy-site/index.html` and push or merge to `main`. GitHub Pages will redeploy automatically. Keep the last-updated date accurate. Changes on other branches do not publish.

GitHub instructions: [Configure a publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site).

## Preview locally

From this folder, run `python3 -m http.server 8765 --bind 127.0.0.1` and visit `http://127.0.0.1:8765/`. Stop the server with Control-C when finished.
