# Session Handover — Whose Feet Are The-Zheees?!

_Last updated 2026-12-11 by Claude, before the Claude app was reinstalled. Everything a fresh session needs is in this file and this folder._

**Resume prompt for the next session:**

> Read `HANDOVER.md` in `/Users/josh.melville/whose-feet` and continue from "Next actions". Start by checking whether the Supabase database is back online.

---

## Status in one line

The game is built and deployed, and it worked end to end on 2026-10-22. **On 2026-12-11 the database stopped answering** (see the blocker below), so the live site currently shows "Couldn't reach the feet database". Host setup on the site has not been confirmed.

## Blocker found on 2026-12-11

`xejlcwwpouxigioliuxr.supabase.co` no longer resolves (DNS lookup fails). `supabase.com` itself is fine. The most likely cause is that Supabase paused the free project after 7+ days with no traffic. It could also have been deleted.

**Fix (about 3 min):**
1. Sign in at https://supabase.com/dashboard (Continue with GitHub, account `ninjaMonkey7`).
2. Open the project `whose-feet` (ref `xejlcwwpouxigioliuxr`).
3. If it says **Paused**, press **Restore project** and wait a few minutes.
4. Check it's back: open `https://xejlcwwpouxigioliuxr.supabase.co/rest/v1/people?select=id,name&apikey=sb_publishable_HVKluUz7qu_dARiAR062WQ_22M8ysNA`. It should list 6 people or your renamed friends.
5. If the project is gone, create a new one, run `setup.sql`, then put the new Project URL and publishable key into `config.js` and deploy (see "How to change and deploy").

**To stop it happening again:** free Supabase projects pause after a week idle. Open the site or the dashboard at least weekly while the game is in use, or move to a paid plan.

## Links

| What | Where |
|---|---|
| Live game (share this) | https://ninjamonkey7.github.io/whose-feet/ |
| Public code repo (deploys the site) | https://github.com/ninjaMonkey7/whose-feet (git remote `origin`) |
| Private backup with this handover | `whose-feet` on your work GitHub account (git remote `work`) |
| Database dashboard | https://supabase.com/dashboard/project/xejlcwwpouxigioliuxr |
| First prototype (Claude artifact, superseded) | https://claude.ai/artifact/LtzTZ8MqSC8hjpzEkRteVy |
| Local folder | `/Users/josh.melville/whose-feet` |

## What it is

"Whose Feet Are The-Zheees?!" is a 90s GeoCities-style Hot-or-Not party game for feet, shared as one link in a WhatsApp group.

1. A player picks their name (or types one).
2. For each pair of feet they rate heat 1–10 and guess whose feet they are. On their own feet they only rate.
3. A drumroll countdown reveals the owner, with fireworks, stamps and sound effects. It also shows the group's average heat and how many people guessed right.
4. Two shared leaderboards update live: **Foot Detectives** (most owners guessed right) and **Hall of Sole** (hottest feet by group average). Hall of Sole stays locked until you've rated every pair, to avoid spoilers.
5. The host manages everything from **FOOT CONTROL**, reached through "Host login" at the bottom of the page.

## Architecture

- **No build step.** `index.html` is the whole app: HTML, CSS and vanilla JS in one file. Hosted on GitHub Pages from `main`, root folder.
- **Libraries:** `@supabase/supabase-js@2.45.4` (UMD from jsDelivr, global `supabase`) and Google Fonts (Bungee, Bungee Shade, VT323, Comic Neue).
- **`config.js`:** `window.WFATZ_CONFIG = { url, key }`. The Supabase Project URL and **publishable** key, both safe to publish. Never put the secret / service_role key here.
- **`setup.sql`:** the whole database: tables, functions, access rules, storage bucket, realtime and test data. It is safe to run again.
- **`og.jpg`:** the 1200×630 WhatsApp/social preview card (156 KB; keep it under 300 KB or WhatsApp drops it).
- **`.nojekyll`:** stops GitHub Pages processing the site.

### Database (Supabase Postgres)

| Table | Columns | Who can do what |
|---|---|---|
| `people` | `id` text PK, `name` (1–40 chars), `sort`, `created_at` | Everyone reads; only the host writes |
| `feet` | `id` text PK, `owner` → people (set null on delete), `kind` `test`/`photo`, `seed` (drawing seed), `caption` (≤90), `photo_path`, `sort`, `created_at` | Everyone reads; only the host writes |
| `votes` | PK (`player_id` uuid, `foot_id`), `player_name`, `player_person`, `score` 1–10, `guess` (person id or `self`), `created_at` | Everyone reads; anyone inserts; only the host deletes; **no updates**, so a vote can't be changed |
| `hosts` | `user_id` → auth.users | No direct access; used by the functions below |

- **`is_host()`** returns true if the logged-in user is in `hosts`.
- **`claim_host()`** is for logged-in users only. The **first** account to log in on the site becomes the host; everyone after that is refused. That's why sign-ups must stay **off** in Supabase Auth.
- **Storage bucket `feet`** is public to view; only the host can upload, replace or delete. Photos are cropped square, shrunk to 720 px JPEG in the browser, then uploaded as `<footId>-<time>.jpg`.
- **Realtime** is on for `votes`, so leaderboards update live (the "LIVE" badge).

### How the app works

- **Player identity:** a random device ID in `localStorage` (`wfatz:me:v2`). "Someone else wants a go" makes a fresh ID. Players who pick the same name are merged on the leaderboard.
- **Offline votes:** a vote is saved locally first (`wfatz:pending:v2`) and retried on the next visit if the upload failed.
- **Test feet** are drawn on a canvas from `seed` (skin tone, polish, sandals, tattoos, trousers, backgrounds, disposable-camera date stamp). The background is `seed % 6`. "Re-roll drawing" in FOOT CONTROL picks a new seed.
- **Answers are readable through the public API.** The reveal happens on the player's phone, so a tech-savvy friend could peek. We accepted that for a party game.
- **The brag link** uses the page's own address, so it works on any host.

## Verified

On 2026-10-22, with the database online:
- Live site loaded the 12 test feet and 6 test people, the leaderboard showed **LIVE**, and there were no console errors and no sideways scrolling at phone width.
- Permission probes with the publishable key: players can insert votes; players **cannot** change answers (`owner` stayed unchanged); players **cannot** call `claim_host`.

**Never verified:** host login and claim through the UI, photo upload, a full vote through the UI, and how the WhatsApp preview looks on a real phone.

## Next actions (in order)

1. **Restore the database** (see the blocker above).
2. In Supabase, if not already done: **Authentication → Users → Add user** (your email + a password, tick **Auto Confirm User**). Then **Authentication → Sign In / Providers → turn off "Allow new users to sign up"**.
3. On the live site, tap **Host login** at the bottom and log in. The first login claims the host role, and the **FOOT CONTROL** button appears.
4. In FOOT CONTROL: rename the test people to real friends, upload real feet photos (feet only, no faces, with each owner's OK) and pick each pair's owner.
5. In **FOOT CONTROL → Settings**: remove the test feet and test people, then **Reset all votes**.
6. Do a quick test vote on your phone, reset votes again, then post the link in the WhatsApp group.

## How to change and deploy

1. Edit files in `/Users/josh.melville/whose-feet`.
2. Test locally: run `python3 -m http.server 8000` in the folder and open http://localhost:8000. This uses the **live** database, so test votes land on the real leaderboard; reset votes afterwards.
3. Commit, then push to both remotes. `gh` has several accounts: the public repo needs **ninjaMonkey7**, and the `work` remote needs the work account (its name is in the URL shown by `git remote -v`).
   ```bash
   gh auth switch -u ninjaMonkey7
   git push origin main
   gh auth switch -u <work-account-from-git-remote-v>
   git push work main
   ```
4. GitHub Pages rebuilds in about a minute. Phones may cache the old page, so add `?v=2` to the link when checking.
5. If you change the database, update `setup.sql` and run the new part in the Supabase SQL Editor.

## Decisions and why

- **The prototype was a Claude artifact.** Claude-hosted pages can't save data from friends without Claude accounts, so a shared leaderboard needed outside hosting.
- **Supabase + GitHub Pages over Firebase:** Supabase's free plan includes photo storage, and `gh` was already signed in for Pages.
- **Votes are insert-only.** No re-voting; the host can wipe all votes.
- **The host role is claimed by first login**, so the setup script needs no email edited into it.
- **Feet drawings are generated, not stock photos**, so no real person's feet appear without consent.

## Gotchas

- The Claude app's "move to folder" copy skips `.git`. This folder was re-linked to the repos on 2026-12-11.
- Never commit the Supabase **secret** key. The publishable key in `config.js` is meant to be public.
- WhatsApp caches link previews. After changing `og.jpg`, rename the file and update the `og:image` tag in `index.html`.
- Free Supabase projects pause after a week idle (see the blocker).
- `HANDOVER.md` is in both the public and the private repo, so keep secrets and personal details out of it.

## Files

| File | Purpose |
|---|---|
| `index.html` | The entire app: views, game logic, host panel, foot drawings, sounds, effects |
| `config.js` | Supabase URL + publishable key |
| `setup.sql` | Database setup, safe to re-run |
| `og.jpg` | Link preview card |
| `README.md` | Short public readme |
| `HANDOVER.md` | This file |
| `.nojekyll` | GitHub Pages setting |
