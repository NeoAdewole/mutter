# Design and usability review, before Chorus

2026-12-29, at `2ba0023`. Covers the code, the member-facing pages (desktop, two at phone width) and `CONTENT_PLAN.md`. The review itself changed no application code.

## Status

**All 13 items are implemented**, committed one per issue and pushed to `dev` (`93079a6` to `d5f821b`). The problems below are described as they were found at `2ba0023`.

- **Open:** production needs a mail provider and its `SMTP_*` variables (CLE-89, still "In Progress" in Linear; the other twelve are "In Review").
- **After pulling on another machine:** `bundle install`, `bin/rails db:migrate`, restart the server.
- **For members:** someone who registered with a password and has not linked a provider must log in and connect it under Connected accounts before that provider can sign them in.

## Fix before building on it

| # | Problem | How it was confirmed | Fix | Size | Done in |
|---|---|---|---|---|---|
| 1 | **"Delete Account" deletes on one click.** The button uses `data-confirm`, which Turbo ignores (`registrations/edit.html.erb`). | Inspected the button in the browser | The username must be typed (checked on the server), plus `turbo_confirm` | S | CLE-79, `0b33e0d` |
| 2 | **Someone can set a trap for another person's email.** Anyone can register with any email, unverified. When the real owner later signs in with Google (or GitHub, Twitch, Discord), they land in that account, and the first registrant still knows the password. With Chorus, the owner would connect their social profiles to it. | Reproduced on a disposable database | `users.email_verified_at`: a provider sign-in joins an account by email only if a provider has verified that address. Otherwise the member signs in as before and connects. Changing the email clears the mark; a password reset does not set it. | M | CLE-88, `6664788` |
| 3 | **Password login accepts requests from any site** (login CSRF). `SessionsController` skips the token check for all of `create`, which serves both provider callbacks and the password form. | Reproduced with a tokenless request | Provider callbacks have their own action (`#omniauth`), the only one that skips the check | S | CLE-80, `d81e8c6` |
| 4 | **Text boxes on the member forms are invisible**: log in, sign up, profile, password have no border or background. Headings look like body text. The forms still use Bootstrap class names. | Seen in the browser | Shared form styles with DaisyUI `input` and `btn` on all of them. The composer can reuse them. | M | CLE-90, `4a74941` |
| 5 | **Tweets and Twitter Accounts are dead pages** in the Community menu. Their buttons go to addresses that do not exist (one posts to the literal text `twitter_accounts_path`) or to the paused provider, and nothing sends a scheduled tweet. | Browser and code | Pages, models, both empty tables and the `omniauth-twitter` gem removed | S | CLE-81, `f712c4f` |

## Smaller usability fixes

| Problem | Fix | Done in |
|---|---|---|
| Signing in lands on **About Us** | Returns to the page that asked for login, otherwise home (the Chorus feed once it exists) | CLE-82, `3cae451` |
| A failed profile update shows the **sign-up** form | Shows the profile form with its errors | CLE-83, `dc3f323` |
| Every member's avatar is the same **stock photo of a stranger**, loaded from daisyui.com | The member's initials | CLE-84, `319e94b` |
| The footer's Discord link has no `https://`, so it points inside Mutter | Full address | CLE-85, `276b09c` |
| No rate limit on log in or password reset | 10 log ins per 3 minutes, 5 reset requests per 10 minutes, per address | CLE-86, `6d94957` |
| Profile, password and connected accounts are spread over two pages with buttons stacked down the left | One account area with three tabs; connections are at `/connections` | CLE-91, `7471c87` |

## Before any deploy

| Problem | Fix | Done in |
|---|---|---|
| Production has no mail server or link host and the sender is `from@example.com`, so password sign-up and reset would likely fail there (not tried) | Read from the environment (`config/mail_settings.rb`); a delivery failure is logged and no longer breaks sign-up or reset. **A provider still has to be chosen.** | CLE-89, `9e12e41` |
| `config/cable.yml` expects Redis, which `render.yaml` does not provide | Redis only when `REDIS_URL` is set | CLE-87, `f3f00a0` |

## Found while fixing

- DaisyUI's `alert` lays its children side by side, which split form errors and the add-a-password banner into columns. Fixed (part of CLE-90); noted in `ARCHITECTURE.md`.
- A password change or reset does not sign out other sessions. **Not fixed**; it is in `ROADMAP.md`.

## Changes made to the content plan

| Change | Why |
|---|---|
| **Drafts move from increment 6 to 2** | "Draft a post" is one of the three features asked for |
| **Images move ahead of the second platform, on local disk** | Bluesky and Mastodon take the file directly, so object storage is only needed to deploy |
| **One Connections page** for sign-in, chat and publishing (started: `/connections` holds sign-in connections) | Otherwise "Connect" lives on the profile page, the Streaming page and Chorus, and members must guess which |
| **Chorus gets its own navbar entry** with a Compose button, and is where members land | It is the main thing a member does, so it should not sit inside Community |
| **The record key is chosen before sending** (Bluesky record key, Mastodon `Idempotency-Key`; confirm when building) | A retry then cannot post twice |
| **Solid Queue runs inside Puma** at first; status updates by polling | No extra worker service and no Redis |
| **Check Mastodon server addresses** (public HTTPS only) | Mutter would otherwise request whatever address a member types |
| **Do not keep the Bluesky app password**, only the session token | Less to lose; the cost is an occasional reconnect |

## What works well

The home page and live chat read well on a phone, and the provider list (`AuthProviders`) is the right pattern to copy for platform adapters. Build Chorus in that style.

## Not checked

- In the review: admin screens, keyboard and screen-reader use, a full password sign-up in the browser, and the MacBook setup.
- In the fixes: real mail delivery, a real Google, GitHub, Twitch or Discord sign-in under the new email rule, account deletion by hand, rate limits on a running server, and a deploy.
