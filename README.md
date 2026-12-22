# Laolu Logic website

Live site: **https://laolulogic.com**. Static HTML, CSS and plain JavaScript, no framework and no external libraries.

## Edit, then build
```
powershell -ExecutionPolicy Bypass -File build.ps1
```
Never edit the finished `.html` files in the root, `blog/` or `case-studies/`. They are overwritten by the build.

| Edit this | To change |
|---|---|
| `src/pages/*.html` | Main pages. Case studies are the pop-ups inside `work.html` |
| `src/landing/*.html` | The ten search pages (`/crm-consultant` and so on) |
| `src/blog/*.html` | Articles. `date` is the real publish date. Add `updated` only when the text really changed |
| `css/style.css` | Design. The build puts only the rules a page needs inside that page |
| `js/main.js`, `js/fx.js` | Booking, forms and interactions |
| `js/config.js` | Contact details, **working days, days off**, booking hours, analytics IDs |
| `build.ps1` | Header, footer, structured data, sitemap, search engine codes |
| `llms.txt` | Plain-text summary for AI assistants. Keep it in line with the About page |

`backend/` (booking and forms script) is private and is never uploaded.

## Domain and redirects
`https://laolulogic.com` is the only official address. The domain is on Cloudflare.

1. **www to the plain domain:** already working (301).
2. **http to https:** not switched on when checked on 22 December 2026. In Cloudflare: *laolulogic.com > SSL/TLS > Edge Certificates > Always Use HTTPS > On*.
3. **The old github.io address** still shows a second copy of the site. Every page now names laolulogic.com as the original (canonical), so search engines know which one counts. To redirect visitors as well, choose one:
   - If Cloudflare builds from the GitHub repository (check *Workers & Pages > your project > Settings > Build*), GitHub Pages is no longer needed: *GitHub > repository > Settings > Pages > Unpublish site*. The old address then stops showing a copy.
   - Or, on the same GitHub page, set *Custom domain* to `laolulogic.com`. GitHub then redirects the old address. **Do not change any DNS record if GitHub asks for it.** Cloudflare must keep serving the domain. GitHub will add a `CNAME` file to the repository, which is harmless.
4. **Custom 404 page:** `404.html` is ready, but the live site returned a blank page for unknown addresses when checked. If the project is a Worker with static assets, its Wrangler configuration needs `"assets": { "directory": ".", "not_found_handling": "404-page" }`. Cloudflare Pages does this by itself. No configuration file was added here, because a wrong project name in it could break deployment.

`.assetsignore` tells Cloudflare Workers not to publish source files such as `build.ps1`, `src/` and this README.

## Search engines
**Google Search Console**
1. Open https://search.google.com/search-console and choose *Add property > Domain*, then type `laolulogic.com`.
2. Copy the TXT record Google shows. In Cloudflare: *laolulogic.com > DNS > Records > Add record > TXT*, name `@`, paste, save. Go back and press *Verify*.
3. Open *Sitemaps*, type `https://laolulogic.com/sitemap.xml`, press *Submit*.
4. Open *URL inspection*, paste the home page address, press *Request indexing*. Repeat for `/about`, `/services`, `/real-estate` and the ten search pages, a few each day.

**Bing** (also feeds ChatGPT search and Copilot): open https://www.bing.com/webmasters, choose *Import from Google Search Console*.

If you prefer the meta tag method, paste the code into `$GOOGLE_VERIFY` or `$BING_VERIFY` at the top of `build.ps1` and rebuild.

## Visitor statistics (both free)
- **Google Analytics 4:** https://analytics.google.com > *Admin > Create property > Data stream > Web*. Copy the ID that starts with `G-` into `ga4` in `js/config.js`.
- **Microsoft Clarity:** https://clarity.microsoft.com > *New project*. Copy the project ID into `clarity` in `js/config.js`.

Rebuild and publish. The cookie banner appears by itself once an ID is present, and nothing loads until a visitor accepts.

## Go back to an earlier version
See the rollback section at the end of `CHANGELOG.md`.
