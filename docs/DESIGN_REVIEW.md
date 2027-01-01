# Design and usability review, before Chorus

2026-12-29, at `2ba0023`. Covers the code, the member-facing pages (desktop, two at phone width) and `CONTENT_PLAN.md`. The review itself changed no application code.

Fixed findings have been removed (last checked against `ef81ba3`, 2027-01-01). They were CLE-79 to CLE-91, one commit each, and are summarized under Done in `ROADMAP.md`.

## Still open

| Problem | What is needed |
|---|---|
| **Production cannot send mail yet**, so password reset does not work there. The app now reads its mail settings from the environment, and a delivery failure no longer breaks sign-up or reset. | Choose a mail provider and set its variables (CLE-89; steps in `ROADMAP.md`) |
| **A password change or reset does not sign out other sessions.** Found while fixing the review items. | See `ROADMAP.md` |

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
