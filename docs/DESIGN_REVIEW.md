# Design and usability review, before Chorus

2026-12-29, at `2ba0023`. Covers the code, the member-facing pages (desktop, two at phone width) and `CONTENT_PLAN.md`. No application code was changed.

**Status, 2026-12-29:** everything below is implemented (Linear CLE-79 to CLE-91). Still open: production needs a mail provider and its `SMTP_*` variables (CLE-89). The problems are described as they were found.

## Fix before building on it

| # | Problem | How it was confirmed | Fix | Size |
|---|---|---|---|---|
| 1 | **"Delete Account" deletes on one click.** The button uses `data-confirm`, which Turbo ignores (`registrations/edit.html.erb`). | Inspected the button in the browser | `turbo_confirm`; better, type your username to confirm | S |
| 2 | **Someone can set a trap for another person's email.** Anyone can register with any email, unverified. When the real owner later signs in with Google (or GitHub, Twitch, Discord), they land in that account, and the first registrant still knows the password. With Chorus, the owner would connect their social profiles to it. | Reproduced on a disposable database | Record whether an email is verified (a provider supplied it). Link a provider sign-in by email only to a verified one; otherwise ask them to sign in and connect. Changing the email clears the mark. | M |
| 3 | **Password login accepts requests from any site** (login CSRF). `SessionsController` skips the token check for all of `create`, which serves both provider callbacks and the password form. | Reproduced with a tokenless request | Give provider callbacks their own action and skip the check only there | S |
| 4 | **Text boxes on the member forms are invisible**: log in, sign up, profile, password have no border or background. Headings look like body text. The forms still use Bootstrap class names. | Seen in the browser | One shared form style (DaisyUI `input`, `btn`), applied to all of them. The composer needs it too. | M |
| 5 | **Tweets and Twitter Accounts are dead pages** in the Community menu. Their buttons go to addresses that do not exist (one posts to the literal text `twitter_accounts_path`) or to the paused provider, and nothing sends a scheduled tweet. | Browser and code | Remove pages, models and tables now instead of at increment 6 | S |

## Smaller usability fixes

- Signing in lands on **About Us**. It should return to the page that asked for login, otherwise go to the Chorus feed (home until that exists).
- A failed profile update shows the **sign-up** form (`render :new` in `RegistrationsController#update`).
- Every member's avatar is the same **stock photo of a stranger**, loaded from daisyui.com. Use initials.
- The footer's Discord link has no `https://`, so it points inside Mutter.
- Profile, password and connected accounts are spread over two pages with buttons stacked down the left.
- No rate limit on log in or password reset (Rails 7.2 has `rate_limit`).

## Before any deploy

Production has no mail server or link host configured and the sender is `from@example.com`, so password sign-up and reset would likely fail there (not tried). `config/cable.yml` expects Redis, which `render.yaml` does not provide.

## Changes made to the content plan

| Change | Why |
|---|---|
| **Drafts move from increment 6 to 2** | "Draft a post" is one of the three features asked for |
| **Images move ahead of the second platform, on local disk** | Bluesky and Mastodon take the file directly, so object storage is only needed to deploy |
| **One Connections page** for sign-in, chat and publishing | Otherwise "Connect" lives on the profile page, the Streaming page and Chorus, and members must guess which |
| **Chorus gets its own navbar entry** with a Compose button, and is where members land | It is the main thing a member does, so it should not sit inside Community |
| **The record key is chosen before sending** (Bluesky record key, Mastodon `Idempotency-Key`; confirm when building) | A retry then cannot post twice |
| **Solid Queue runs inside Puma** at first; status updates by polling | No extra worker service and no Redis |
| **Check Mastodon server addresses** (public HTTPS only) | Mutter would otherwise request whatever address a member types |
| **Do not keep the Bluesky app password**, only the session token | Less to lose; the cost is an occasional reconnect |

## What works well

The home page and live chat read well on a phone, and the provider list (`AuthProviders`) is the right pattern to copy for platform adapters. Build Chorus in that style.

## Not checked

Admin screens, keyboard and screen-reader use, a full password sign-up, and the MacBook setup.
