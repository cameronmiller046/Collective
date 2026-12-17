# Rooted & Crowned Collective — Website

**Grounded Roots. Crown Driven.** The official home of the Rooted & Crowned Collective: story, Root-to-Crown framework, programs, podcast, books, app preview, community branches, shop and contact.

The whole site is one file, `public/index.html`. There are no build steps and no dependencies. `server.js` is a small Node server that serves it.

## Run locally

```bash
npm start
```

Then open http://localhost:3000.

## Deploy on Railway

1. In Railway, choose **New Project → Deploy from GitHub repo** and pick `cameronmiller046/Collective`.
2. Railway detects Node and runs `npm start`. The server listens on Railway's `$PORT` automatically.
3. Under **Settings → Networking**, generate a domain, or attach your own `.com`.
4. Optional: set the health check path to `/health`.

## Before launch: paste the real links

At the top of the `<script>` in `public/index.html`, fill in the `LINKS` object:

| Key | What it should point to |
| --- | --- |
| `stan` | Stan Store home |
| `stanEmail` | Conversations newsletter / email sign-up page |
| `stan7week` | 7-Week Root-to-Crown Experience checkout |
| `stanJournalClub` | Journal Club membership |
| `stanApp` | App subscription / waitlist |
| `stanBooks` | Digital books & journals |
| `shopify` | Shopify storefront |
| `support` | Support the Collective: your general gift or support page |
| `sponsorFamily` | Sponsor a Family |
| `scholarship` | Fund a Scholarship |
| `podcast` | Podcast platform |
| `instagram`, `tiktok`, `youtube`, `facebook` | Social profiles |

While a link is empty, its button shows a "link goes here" notice instead of going anywhere.

## Publishing a monthly magazine issue (A Crowned Perspective)

Every issue is a set of full-size page pictures `page-NN.webp` (or `.jpg` / `.png`), an optional `order.json` and a PDF. They live on the private Railway volume, never in the public repository, and stay hidden until the issue is approved in `/admin/magazine` **and** its release time has arrived.

**Every issue gets the same fast phone experience, automatically, through one routine:**

1. **Make the lightweight versions** (nothing is changed or deleted; the originals are only read):

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\magazine-optimize.ps1 -Source "C:\path\to\the\page-pictures"
   ```

   For each page it makes `thumb-NN.jpg` (about 200 px wide, roughly 10-30 KB, for the preview strip) and `mid-NN.jpg` (about 1280 px wide, for reading on a phone or laptop) in an `optimized` folder, and prints the sizes.
2. **Upload** them next to the originals (uses the one-time `MAGAZINE_UPLOAD_TOKEN`, set in Railway only while uploading, then removed). Add `-Issue issue-3 -Upload -BaseUrl https://www.rootedandcrownedcollective.org`; add `-IncludeOriginals` for a brand-new issue so the originals go up in the same step. Without that flag the originals already on the server are never touched.
3. **Check** `/admin/magazine`: the issue's page now says "Phone-friendly versions: ready for all N pages".

How the reader uses them: the thumbnail strip shows the tiny `thumb` files and loads each only as it scrolls into view; the page on screen shows the `mid` version (a sharp phone-size picture); only the current page and the next one are fetched; Zoom opens the full-size original. A page with no lightweight files simply falls back to its original, so nothing breaks if a step is skipped. Published pictures are cached by the browser for a day and re-checked with an ETag, so a replaced picture is always picked up.

**Order matters when rolling this out the first time:** deploy the site code first, upload lightweight files second. Older site code would count `thumb-` / `mid-` files as extra pages.

(JPEG is used for the lightweight files because the tool needs no extra software. WebP files named `thumb-NN.webp` / `mid-NN.webp` are also understood and preferred, if a WebP encoder is ever added.)

## Logo

`public/assets/logo-emblem.png` (header and browser tab icon) and `public/assets/logo-full.png` (footer) are cut from `logo-source.png`, a 992×667 screenshot of the logo. To make them sharper, replace them with crops from the original high-resolution logo file, keeping the same file names.

## Still to supply

- The original high-resolution logo file (see above)
- Coach Kia's branded portrait (it replaces the arch placeholder on Home and Our Story)
- Coach Kia's origin story, in her own words (Our Story page)
- Final Privacy, Terms, Refund and Shipping policy text
- An email provider (the sign-up and contact forms show a preview notice until one is connected)
- A podcast player embed (Podcast page)

## Pages

Pages use hash routes, for example `/#/root-to-crown`:

`/` · `/about` · `/root-to-crown` · `/programs` · `/root-to-crown-experience` · `/journal-club` · `/conversations` · `/books` · `/app` · `/community` · `/sisterhood` · `/mens-collective` · `/children` · `/infinite-possibilities` · `/events` · `/shop` · `/start-here` · `/contact` · `/speaking` · `/privacy` · `/terms` · `/accessibility`

Note: the 7-Week Root-to-Crown Experience does **not** include a journal. Some older presentation slides say it does; the site follows the current offer.
