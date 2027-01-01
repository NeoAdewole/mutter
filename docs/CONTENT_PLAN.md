# Plan: connected profiles, cross-posting and a unified feed ("Chorus")

Drafted 2026-12-27. **No Chorus feature is built yet**; the preparatory fix-ups (increment 0) are done. "Chorus" is taken to be the name of this whole area: a member's connected profiles, composer and feed.

## What a member gets

1. **Connect** several social profiles, including more than one on the same platform.
2. **Compose** once (caption plus images, video or audio), pick the profiles, adjust the caption per platform, post now or later.
3. **Read** one feed of their posts across those profiles, including posts made outside Mutter.

## What the platforms allow

This drives the order of work. Checked by web search on 2026-12-27, mostly third-party write-ups; **re-check the official docs when each platform is built**. Rows marked * are from general knowledge and were not checked.

| Platform | Publish | Read their posts | What stands in the way |
|---|---|---|---|
| Bluesky | Text, images, one video | Yes | No app review. Limits vary between sources. |
| Mastodon * | Text, images, video, audio | Yes | No central review; each server is registered separately. |
| Discord * | Message and files to a channel (webhook) | Not planned | A server owner has to create the webhook. |
| YouTube | Video only | Own uploads | Google verification for the upload permission. Sources disagree on whether uploads from unverified apps are forced to private. |
| Threads | Yes | Yes | Meta App Review. |
| Instagram | Business and Creator accounts only | Yes | App Review and Business Verification. |
| Facebook | Pages only, not personal profiles | Page posts | App Review and Business Verification. |
| LinkedIn | Yes, self-serve | **No** (permission is restricted) | Only posts sent from Mutter can appear in the feed. |
| TikTok | **Private only until audited** | Unchecked | TikTok audit. |
| X (Twitter) | Paid | Paid | About $0.015 a post, $0.20 with a link, $0.001 to read your own. No free tier for new developers. |
| Twitch * | No post publishing | No | Leave it as sign-in and live chat. |

Two consequences:
- **Audio-only posts** are native on very few platforms. Elsewhere the audio would have to be turned into a video with a still image (needs `ffmpeg` on the server), or those platforms are greyed out in the composer.
- **Instagram and Threads fetch media from a public web address** *, so media posting cannot be fully tried from `localhost`.

## What the app lacks today

| Gap | Today | Needed |
|---|---|---|
| Access tokens | `identities` stores none | Encrypted storage (Active Record Encryption) and token refresh |
| Background jobs | No queue backend | Solid Queue (uses Postgres, no Redis), run inside Puma at first |
| Uploads | Active Storage not installed; production is set to local disk | Active Storage on object storage (S3, R2 or similar). Render's disk is wiped on deploy. |
| Hosting | `render.yaml` has a free database; the CI deploy job has a placeholder service id | A public HTTPS domain, a database that persists, an always-on worker |

## Design

Sign-in and publishing stay **separate**. Signing in with Google should not ask to upload to someone's YouTube.

| Table | Holds |
|---|---|
| `social_accounts` | user, platform, remote id, handle, avatar, server address (Mastodon), encrypted tokens, scopes, expiry, status (`connected` / `needs_reconnect`) |
| `posts` | user, caption, status, scheduled time |
| `post_media` | post, attached file, position, alt text |
| `post_targets` | post, account, caption override, status, remote id, link, error. One per destination, so one can fail while others succeed. |
| `feed_items` | account, remote id (unique per account), text, media preview, link, time, matching `post_target` if sent from Mutter |

One adapter per platform (`app/services/social/bluesky.rb` and so on) behind a single list, like `AuthProviders`. Each adapter declares what it can do (caption length, media types and sizes, can publish, can read) and implements `connect`, `publish`, `fetch_posts`, `refresh`, `disconnect`. The composer and feed read those declarations, so adding a platform does not mean changing screens.

A post's overall status is worked out from its targets, not stored. There is one **Connections** page for every outside account, showing what each does (sign in, chat, publish), with separate consent for each use. It starts from `/connections` (the account area's "Connected accounts" tab), which today lists sign-in connections.

Rules from the start:
- The record key for a send is chosen before sending, so a retry cannot post twice.
- A Mastodon server address typed by a member must be a public HTTPS host.
- The Bluesky app password is exchanged for a session token and not stored.
- Solid Queue runs inside Puma at first; screens poll for status (no Redis, no separate worker).
- Tokens are encrypted, filtered from logs, never shown (admins included), and deleted on disconnect along with that account's feed items.
- A publish is never retried blindly: if the outcome is unknown, check the platform or ask the member, so nothing is posted twice.
- A suspended member's scheduled posts do not send.
- Each platform can be switched off without a code change elsewhere.
- Specs stub every platform (WebMock). A real test account per platform is needed before calling it done.

## Increments

Each ships something a member can use and ends with `bin/check` green. S = an hour or less, M = a session, L = more than one.

| # | Increment | Done when | Size |
|---|---|---|---|
| 0 | **Fix-ups (done 2026-12-29, CLE-79 to CLE-91)** from `DESIGN_REVIEW.md`: delete confirmation, email linking, login CSRF, form styling, remove the Tweets pages, sign-in destination | Each has a spec, and the forms are usable | M to L |
| 1 | **Connections page and first platform** (Bluesky), extending `/connections`: `social_accounts`, encryption, connect / list / disconnect | A real Bluesky account connects and disconnects | M |
| 2 | **Compose, save draft, send now** (text): `posts`, `post_targets`, Solid Queue, character count, per-target status and retry; Chorus in the navbar | A draft can be reopened and sent; a failure says why; a retry cannot post twice | M |
| 3 | **Feed**: `feed_items` (written on send, so it shows at once), sync job, refresh, paging, filter by account | Posts made in and outside Mutter both show, once each | M |
| 4 | **Images** on local disk: Active Storage, limits per platform, alt text, preview | An image post works on Bluesky | M |
| 5 | **Second platform** (Mastodon): proves the adapter design | One post with an image goes to two networks; one can fail alone | M |
| 6 | **Scheduling and per-platform captions** | A scheduled post sends on time and can be cancelled | M |
| 7 | **Video and audio**: object storage, direct upload, progress, format checks, audio-to-video if chosen | A video post works end to end | L |
| 8 | **YouTube** | Upload and own uploads in the feed | M |
| 9 | **Threads, then Instagram and Facebook Pages** | Works for tester accounts; public after review | L |
| 10 | **LinkedIn, TikTok, X**, in whatever order members need | Per platform | M each |

Increments 1 to 5 need no app review and no payment, and give a working version of all three features, with images, on two platforms. Object storage is needed once the app is deployed.

## Start early, outside the code

Reviews are the slow part and only you can do them.
- A public domain with the app running on it.
- Privacy policy, terms of service and data-deletion instructions (the page builder can host them).
- Developer apps and business verification for Meta, Google and TikTok, then the review submissions, which usually want a screen recording of the working feature.

## Decisions needed

1. **Which platforms do your members use most?** This can reorder increments 4 and 8 to 10.
2. **Build each integration, or pay a unified posting service?** A service shortens the review work but adds a subscription and puts members' access with a third party. Recommended: build Bluesky and Mastodon directly, then decide before increment 8.
3. **Hosting and budget:** domain, object storage, worker process, and whether X is worth paying for.
4. **Audio:** convert to video, or offer only where native.

Decided: the old Tweets pages were removed (CLE-81).

## Sources

- YouTube: [quota and uploads](https://www.outstand.so/blog/youtube-api-pricing-quota), [private-upload rule](https://qpost.dev/guides/youtube-api-uploads-private/)
- TikTok: [posting API access and audit](https://blog.lots.social/tiktok-content-posting-api)
- Instagram: [publishing limits and requirements](https://blog.lots.social/instagram-api-publishing-limits-and-requirements)
- Threads: [get started](https://developers.facebook.com/documentation/threads/get-started)
- Facebook: [Pages API](https://developers.facebook.com/documentation/pages-api)
- LinkedIn: [Posts API](https://learn.microsoft.com/en-us/linkedin/marketing/community-management/shares/posts-api?view=li-lms-2026-11)
- Bluesky: [API limits](https://publishq.com/blog/bluesky-api-post-limits)
- X: [pay-per-use pricing](https://social-api.ai/blog/x-api-pricing-2026-pay-per-use)
