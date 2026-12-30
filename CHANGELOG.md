# Changelog

## 30 December 2026: full site check

- **Fixed:** pages no longer jump while loading on a slow connection (case studies, service pages, FAQ and blog). Pictures now have their size reserved, the three main fonts load early, and headline widths no longer change when the font arrives.
- **Fixed:** five case studies had no link from any other page. The related cards now rotate, so each is linked.
- **Fixed:** the blog list has its own heading for screen readers.
- **Added:** two security headers (HTTPS only, and a limited content policy that does not restrict scripts or styles).
- To undo after publishing: `git revert` the commit and push.

## 29 December 2026, fourth update: where the newsletter shows

- **Added:** one line on the homepage under the latest articles, at the top of the blog, between the case studies and the workflow library, at the end of every case study, and in the checklist thank-you message.
- **Moved:** on articles the sign-up block now comes right after the text, and the checklist comes after the author box.
- **Left alone on purpose:** the menu, the homepage opening, services, contact and the specialist pages. Booking a call stays the main action there. No pop-ups.
- **Statistics:** `click_newsletter` now says which placement was clicked, after consent.
- To undo after publishing: `git revert` the commit and push.

## 29 December 2026, third update: CRM list

- Sierra Interactive, CINC and BoomTown are no longer listed as platforms Laolu works in (Real Estate, FAQ and the moving strip). Real Geeks, Wise Agent, LionDesk and Propertybase are gone from the FAQ too.
- To undo after publishing: `git revert` the commit and push.

## 29 December 2026, second update: BoldTrail wording and January articles

- **BoldTrail (kvCORE):** no longer listed as a platform Laolu works in, on any page, in the structured data or in `llms.txt`. It stays where visitors name their current CRM and in general guides. The BoldTrail article says it is general advice.
- **Articles:** three more are waiting for 12, 15 and 19 January. Product facts were checked against the vendors' help pages.
- To undo after publishing: `git revert` the commit and push.

## 29 December 2026: newsletter, Tuesday and Friday, exact dates

Started from `ad64935`. Approved by Laolu and published the same day.

- **Newsletter:** The Follow-Up Leak has a sign-up block on the blog and under every article, next to a link to the case studies, and a link in every footer. It opens the Kit page, so nothing from Kit loads here. The contact form and the checklist are unchanged. The privacy page names Kit.
- **Articles:** go out on Tuesday and Friday. The build stops on another weekday, or when two waiting articles share a date. The voice agent article moves from 14 to 8 January.
- **Identity:** one role everywhere, "CRM and AI automation specialist". Facebook belongs to the business record. New titles for About and the Nigeria page.
- **Dates:** case studies now carry `dateModified`, and About no longer has a hand-typed one. Articles, structured data and sitemap agree. A new footer link or sign-up block does not count as a change to a page.
- **Statistics:** newsletter clicks are counted as `click_newsletter`, after consent.
- To undo after publishing: `git revert` the commit and push.

## 24 December 2026: entity, honesty and publishing pass

Started from commit `f0cf1d5`. Asked for by Laolu the same day.

### Who is who
- The business and the person are now two separate entities in the structured data. Before, "Laolu Logic" was listed as another name of the person and "Laolu" as another name of the business, which mixed the brand up with the musicians and artists called Laolu.
- Profile links: LinkedIn, Upwork, Facebook and X on the person, the GitHub organisation on the brand. `x.com/laolulogic` does not exist, so the real profile, `x.com/IbrahimAwosanya`, is used.
- About has a new section, *Same name, different person*, and FAQ has *About Laolu Logic*. `llms.txt` says the same.
- The old github.io address sends visitors to the same page on laolulogic.com.
- The sitemap shows the date a page's own text last changed (`src/build/lastmod.json`), not the date of the last build.
- Follow-up the same day: stand-in fonts sized to match the real ones, so the page no longer jumps while the fonts load (About shifted by 0.13 on slow phones, now 0).

### Claims that could not be backed up
- "80+ projects delivered" is now "50+ paid client jobs in 2026". The earnings log supports 58.
- "5.0 across 20+ reviews" is now "13 five-star reviews, shown word for word", which is what the page shows.
- "31 case studies" are now labelled one by one: 18 client projects and 13 system builds. All 31 used to say "Real client project".
- Drawn dashboards say that they are illustrations. "Running" and "Live" badges on them are gone.
- Two reviewers were shown by company name, and one brokerage was named. No permission is on file, so these are now described, not named. The review texts are unchanged.
- Three certificates now carry their exact names.

### Fixes
- The platform row on Real Estate had lost its styles and ran together as one line of text. It works again, there and on the home page, with a pause button. It stands still for visitors who prefer less motion.
- Contact: WhatsApp has its own row and the other four fill the space, so there is no empty cell. The email address no longer breaks in two.
- About: nothing sits on the photo any more.
- Real Estate on phones: the tabs for agents, teams, brokerages and investors no longer hide one another.
- Articles have space between paragraphs again, and drawn dashboards in the related cards can be read.

### Blog
- Articles show dates in the lists, newest first, and can show *Sources and method*.
- An article with a future date waits for its day. See `docs/PUBLISHING.md`.
- New: *What businesses ask for when they hire CRM help*, with an original count. Two more are waiting: 5 and 14 January 2027.
- *Speed to lead* now names the study it relies on, and a claim without a source is gone.

### Email
- The contact address is one line in `build.ps1`. Steps for a domain address are in `docs/DOMAIN-EMAIL.md`.

### Undo
The state before this pass is the branch `backup/pre-entity-pass-20261224` (commit `f0cf1d5`).
```
git restore --source=f0cf1d5 --staged --worktree .
git clean -n        # lists files that only this pass added; remove them with git rm if you want them gone
git commit -m "Roll back to f0cf1d5"
git push
```
Also disable the workflow *Publish due articles* under GitHub > Actions.

## 23 December 2026: visitor statistics

- Google Analytics and Microsoft Clarity are switched on. Both load only after a visitor clicks Accept, and advertising features stay off.
- The cookie card waits until the visitor scrolls past the first screen, or 12 seconds, so it does not cover the offer. Declining removes any analytics cookies.
- The privacy page now says that Clarity can replay visits with form entries hidden.
- Nothing else on the website changed.
- To undo: `git revert` this commit and push. The state before it is commit `279028e`.

## 22 December 2026: agency pass

Started from commit `fc550b3`. Approved by Laolu and published the same day.

### Domain
- Every address on the site, in the sitemap, share previews, structured data, `llms.txt`, the checklist PDF and the share images now says `laolulogic.com`. The old `github.io` address is gone from all of them.
- Privacy, Terms and the ten new pages are in the sitemap. About has a high priority.

### Fiverr
- Removed: every Fiverr link, the Level 2 badge beside your photo, the Fiverr entries in structured data and the client photos loaded from Fiverr's servers (initials now).
- Kept: all 13 reviews, word for word, with the same names. A script compared them with the old page and they are identical.
- "Level 2" appears twice on About, in the past tense ("Reached Level 2"), because it is part of your history.

### Prices
- Removed "$1K+ earned on Upwork" and every mention of about 11 cents a minute, including two pictures with the figure inside them. There is now no currency amount anywhere on the site.
- The example in "What does it cost to leave it as it is?" uses plain numbers without a currency. It describes the visitor's own business, not your fee.

### Homepage
- Nothing sits on your photo any more. The three pop-up cards are gone and the WhatsApp button waits until the visitor scrolls past the first screen.
- Nine sections became eight, with new shapes instead of one repeated template: hero, how the system works, cost of doing nothing, real estate, work, reviews, guides, closing invitation.
- **How the system works:** your services beside a small map. The service being read lights up its place in the map.
- **Cost of doing nothing:** a sentence with four numbers the visitor can change. It starts with an example clearly marked hypothetical. Nothing is sent or stored. This is not the speed-to-lead calculator you rejected earlier; to remove it, delete the block marked `COST OF INACTION` in `src/pages/index.html`.
- Reviews are a still, readable layout. The moving carousel is gone.
- Title and description now cover CRM architecture, revenue operations, AI automation and voice agents for service businesses, with real estate as a strong section of its own.

### New search pages
`/crm-consultant`, `/real-estate-crm`, `/follow-up-boss-setup`, `/lofty-crm-consultant`, `/gohighlevel-automation`, `/ai-voice-agent-real-estate`, `/database-reactivation`, `/revops-consultant`, `/n8n-automation-consultant`, `/crm-automation-nigeria`.

Each opens with a direct answer, then the problem, what you build, a real case study, the process, its own questions and an invitation to book. Where the proof is not an exact match, the page says so: the voice agent case was for service businesses, not a brokerage, and most client work so far has been abroad.

### About and identity
- Added a facts block: name, brand, tools, remote work worldwide, LASUSTECH, CGPA and profiles. `llms.txt` and the structured data say the same things, so search engines and AI assistants see one person and one brand.
- The layout, certifications and LinkedIn button are unchanged. On phones the small "11 certifications" card is hidden because it touched your head; the number is still shown just above the photo. Small labels above some headings were removed.

### Blog
- Real publish dates. Before, every article claimed to be published on the day of the latest build. They were first published on 17 November 2026. Three articles edited today show an "updated" date.
- Honest reading times, calculated from the full text. Before, nothing could show less than 3 minutes.
- Articles are signed Ibrahim Awosanya, link to About, and link naturally to the new pages.

### Booking
- Weekends, 25 and 26 December and 1 January are closed. Change `workDays` and `daysOff` in `js/config.js`.
- Days appear at once and the box keeps its height while live times load. Times are fetched early when someone hovers over a "Book a call" button.
- The gap between 6:30 PM and 8:00 PM did not appear in the live calendar on 22 December, so there was nothing to fix. Gaps come from calendar events: each one is blocked, plus 15 minutes afterwards. Mondays have one from 7:30 to 9:30 AM for that reason.
- Calls are 30 minutes everywhere.

### Fixes
- Branded 404 page with the normal header and footer. `wrangler.jsonc` tells Cloudflare to use it for unknown addresses.
- The same footer on every page, always drawn.
- Headings are plain text again, so nothing is cut off and screen readers read them properly.
- No more double image when moving between pages.
- FAQ structured data is produced from the visible questions, so the two always match.
- The violet used for small text in dark mode is slightly lighter (`#8b5cf6` to `#9b72f9`) to pass the contrast standard. No other colour changed.

### Speed
Measured with Lighthouse, mobile setting, on this PC, on local copies of the old and new site. The PC is slow and results move by 10 to 15 points between runs, so read them as a direction, not an exact score.

| Page | Score before | Score after | Largest content (goal under 2.5 s) | Data loaded |
|---|---|---|---|---|
| Home | 66 to 84 | 88 to 89 | 2.1 to 2.9 s, now 2.3 s | 184 KB, now 174 KB |
| About | 59 to 79 | 81 to 82 | 2.5 to 2.9 s, now 2.4 s | 193 KB, now 174 KB |
| Services | 85 | 79 to 90 | 2.1 s, now 1.7 to 2.4 s | 146 KB, now 127 KB |
| Case studies | 67 | 79 to 90 | 2.9 s, now 1.8 to 2.5 s | 235 KB, now 221 KB |
| Blog | 84 | 82 to 84 | 2.0 s, now 2.0 to 2.3 s | 247 KB, now 154 KB |
| Contact | 59 to 83 | 75 to 78 | 2.1 to 3.2 s, now 2.4 to 2.7 s | 134 KB, now 118 KB |

- **Met:** nothing jumps while loading (layout shift 0 to 0.001, goal under 0.1). Accessibility is 98 to 100, up from 91 to 95. SEO and best practices are 100.
- **Mostly met:** largest content is under 2.5 s, except one Contact run at 2.7 s and one CRM consultant run at 2.6 s.
- **Not clearly better:** Services, Blog and Contact scored about the same as before, within the normal variation. Most of the remaining delay on slow phones is the browser laying out text.
- **Not proven:** the tap response goal (under 200 ms) can only be confirmed with real visitors. At normal PC speed every tap tested answered within 96 ms. With the processor slowed four times, the theme switch and the Message tab took longer than 200 ms.
- JavaScript on most pages went from 18 KB to 9 KB compressed. Styles are built into each page, so no separate file delays the first paint. The logo marquee is gone, and moving backgrounds and scroll effects no longer run on phones. Cover images have smaller phone versions.

### Waiting for Laolu
1. **Working days and hours:** set to Monday to Friday, 7:00 to 23:00 your time. Only the days were changed.
2. **Private booking script:** `backend/Code.gs` was updated on this PC (new domain, working days). It must be published again in Google Apps Script: *Deploy > Manage deployments > Edit > New version*. Until then the website itself hides weekends, but the checklist email still links to the old address.
3. **Checklist form:** it uses the same script as the contact form. No test entry was sent, to keep your sheet clean, so send one yourself after publishing the script.
4. **Cloudflare:** switch on *Always Use HTTPS* and check the 404 setting. Steps are in `README.md`.
5. **X and GitHub:** send the exact profile addresses if you want them listed.
6. **Analytics, Search Console and Bing codes:** steps are in `README.md`.

## Rollback
The state before this pass is saved twice: the branch `backup/pre-agency-pass-20261222-1429` and the file `backups/laolu-logic-20261222-1429-fc550b3.zip` in the folder above this one.

- **With Git:** on the `main` branch, put every file back as it was at `fc550b3` and publish. Nothing is lost, because this pass stays in the history:
```
git restore --source=fc550b3 --staged --worktree .
git commit -m "Roll back to fc550b3"
git push
```
- **Without Git:** unzip the backup and publish that folder.
