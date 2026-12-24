# How articles get published

## The rhythm
One article every one to two weeks. Every article must have one of these before it gets a date:
- numbers counted for the article, with the method written down
- something from a real build, linked to its case study
- a primary source for every outside fact

## How it works
1. Write the article in `src/blog/`. Copy an existing file for the layout.
2. `date` is the day it goes public. With a future date the build skips it, and it is not in the blog, the sitemap, the feed or `llms.txt`.
3. On its day, the GitHub workflow *Publish due articles* builds the site and commits. Cloudflare then publishes. It looks once a day, Monday to Friday, at about 08:17 Lagos time.
4. To hold an article, move its date and push. To stop everything: GitHub > Actions > Publish due articles > Disable workflow.

This repository is public, so a waiting article can be read by anyone who opens the code. Keep client names out of drafts.

## Fields
`sources` (name, url, note) and `method` print as *Sources and method* at the end, and go into the structured data. `updated` is only for a real change to the text.

## The query loop, 20 minutes every Monday
1. Search Console > Performance > last 28 days > Queries. Note new queries.
2. For each one, ask which page should answer it.
   - A page exists and sits between position 5 and 20: improve that page.
   - No page answers it, and a buyer would ask it: add it to the topic list.
   - It is not about a service: leave it.
3. Pick the next topic from the list and give it a date.

## AI answers, first Monday of the month
Ask the same questions, word for word, in Google (AI Overview), ChatGPT, Perplexity and Gemini, signed out. Record whether Laolu Logic is named, whether laolulogic.com is cited and what is wrong. Visits that start from an AI assistant are counted in Google Analytics as the event `ai_referral`, for visitors who accept analytics.

The topic list, the query record and the AI answer record are kept outside this public repository.
