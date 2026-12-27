# VON Network V2 — red / black neon

Responsive GitHub Pages frontend + Supabase shared backend. The public HTML preview deliberately does not impersonate a functioning database. It contains the homepage, 15 supplier categories, shipping guide, product research interface, year-selectable seasonal calendar, 33 website resources, and listing optimization guide. Product and admin writes, reviews, watchlists and supplier unlocks use the connected Supabase project. Community posts require a signed-in account plus a separate contributor access code.

## Files
- `index.html`, `styles.css`, `data.js`, `app.js`: public website.
- `config.js`: public database project URL + publishable key, optional approved public contact link. **Never** add a service-role key, supplier password, payment details, or private supplier information.
- `schema.sql`: one-time schema, row-level security, account permissions, supplier verification, image storage policies and public starter content.
- `tests.js`: frontend logic smoke tests (`node tests.js`).
- `media/`: five original silent 15-second MP4 tutorials, their WebP posters, and five labeled illustrated reference images. Keep this folder alongside the source files.

## 1. Set up the database
1. Create a new Supabase project; note possible plan limits and costs.
2. Open SQL Editor and run `schema.sql` once in that fresh project. Review the results; if it fails, investigate before retrying. The migration expects pgcrypto installed in Supabase's extensions schema.
3. Keep email confirmation enabled in Auth. Configure production email delivery/rate limits and CAPTCHA before opening public signups. In Auth URL Configuration set your eventual GitHub Pages site as Site URL and allowed redirect URL. Set an appropriate email confirmation link expiration.
4. With your own authorized account, sign up through the app, confirm your email, and find its UUID in Supabase Authentication > Users. In the SQL Editor, run this sample after replacing the placeholder with the actual UUID:
   ```sql
   insert into private.von_admins(user_id) values ('YOUR_ACTUAL_USER_UUID'::uuid);
   ```
   Do not assign admin privileges by email address or in frontend JS.
5. Set the public project URL and **publishable** key in `config.js`. If your project's older key is marked anon, that public key is also appropriate. Never use the service-role or secret key in a browser.
6. Sign in as Affan, navigate to Administrator, and set each supplier's independently generated random password (minimum 16 characters) and private information. No supplier record is pre-populated. Private information is stored as text in a non-exposed schema, and passwords as bcrypt hashes. The server verifies unlock requests for signed-in users, with an eight-attempt/15-minute per-account limit. Code rotation is possible via the same admin form. Do not distribute codes publicly; anyone with a valid purchased code can read or copy that supplier's content. Auth CAPTCHA and rate limits are still recommended to limit automated signups. Add a scheduled cleanup of old attempts if traffic warrants it.

### Google sign-in
The live site is at https://red-winged-king.github.io/von-network/. Configure the Supabase Auth Site URL and redirect allowlist with that exact URL. The frontend uses Supabase OAuth with PKCE, strips query strings and fragments from the return URL, and checks whether Google is enabled before showing an active sign-in button.

1. Create a web-app OAuth client in the Google Cloud Console. Complete Google Auth Platform branding and audience settings as appropriate for VON Network. Use only basic profile/email identity scopes.
2. The authorized JavaScript origin is `https://red-winged-king.github.io`. The authorized redirect URI is the **callback URL shown by the Supabase Google provider settings**, typically `https://<project-ref>.supabase.co/auth/v1/callback`.
3. Enter the generated client ID and secret directly in Supabase Authentication → Sign In / Providers → Google; enable the provider. Never put the Google client secret in this repository or the browser.
4. Reload VON Network and test the Google account chooser, callback, session, and sign-out. PKCE email confirmation and Google redirects should complete in the same browser where the flow began. The UI keeps the Google button disabled until the provider is enabled.
5. Follow Google's publishing requirements for external users; testing mode restricts access to authorized test users. Review privacy, moderation and abuse controls before sharing widely.

### Community product ratings
Anyone can browse products and reviews. A signed-in user can enter the current shared code once to unlock posting; code checking, hashing, per-account and global rate limits, access grants, product/review write policies, and image upload permissions are handled in the database. A grant is attached to the account and current code revision. Never commit the code or its hash into the public repository. Configure the current code hash separately as the project owner in the non-exposed `private.von_community_config` table; rotate the revision when changing the code. Short shared codes should only gate low-risk community contributions, not sensitive supplier information. All product content is public. Users may modify/delete their own content, while the administrator can remove inappropriate content.

## 2. Publish on GitHub Pages
1. Create a new GitHub repository named `von-network` (or use the existing project repository with explicit approval).
2. Upload the frontend files and the entire `media/` folder to the default branch's root. Do NOT put the real supplier content, passwords, secret keys, user exports, or database backups in Git.
3. Open Settings → Pages → Deploy from a branch → default branch → / (root) → Save. The included `.nojekyll` is compatible with static hosting.
4. Wait for deployment, open the exact URL displayed in Pages, and add it to Supabase Auth redirects.
5. Run the production acceptance checks below before sharing widely.

## 3. Production acceptance checks
- Signed-out visitor: public guide routes, calendar, directory and approved public content work; private records cannot be queried.
- Confirm a signed-in account without community access cannot create a product, review or upload a photo directly via the API; a member who enters the code can contribute. Verify another account does not inherit the grant. Public browsing stays open.
- Two test accounts: user A creates/edits/deletes their own product; user B reads it and reviews it but cannot change A's product via frontend or direct API. Both have separate watchlists.
- Upload valid JPEG/PNG/WebP/GIF images under 5 MB and test removal; try invalid MIME/oversize. All community images are publicly accessible; do not upload personal info or private supplier materials.
- Signed-out/signed-in non-admin attempts to change seasonal or directory content must fail at the database level.
- Admin can add/update/delete seasonal products and websites, and reorder within a category. Check calendar placement and year-round products.
- Configure only a disposable test supplier code and nonsensitive content; verify correct/wrong code, attempt limit, and no access to private records through REST. Rotate test password.
- Test mobile layout, keyboard accessibility, email verification, sign-out, empty product optional fields, URL redirects, and pricing math.
- Open the tutorial cards on mobile and desktop. Verify each third-party video still plays and remains relevant before publishing; if its embed is disabled, the dialog includes the original YouTube link. Play the original MP4s and check that each reference image loads.
- Verify each directory URL and its current country-specific plans before publishing. Some destinations require sign-in. Starter pricing labels are deliberately broad; no current costs are asserted except the documented Stamps.com example. The website uses site favicon images with text fallbacks, not a bundled set of official brand artwork.
- Check privacy policy, content moderation/reporting, abuse controls, and database backups before opening registrations to a bigger audience. Public product submissions and reviews are public. Permanence depends on the deployed database, backups and account retention. This first build has no standalone threads, DMs, payment system or automated moderation. Lists are fetched using the default Supabase row limit; add pagination for larger communities.

## Public reference links checked for this build (Dec 2026)
- USPS Label Broker: https://www.usps.com/ship/label-broker.htm
- USPS pickup: https://tools.usps.com/schedule-pickup-steps.htm
- Poshmark supplies: https://blog.poshmark.com/2026/01/30/getting-usps-supplies-just-got-easier/ — Ground Advantage packaging exclusively for Poshmark orders.
- Stamps.com plans: https://www.stamps.com/pricing/ — basic $14.99/mo observed, subject to change.
- Temu thermal printer examples: https://www.temu.com/barcode-label-printer-5030274463844-s.html — roughly $36 examples observed, not a guaranteed current offer.
- eBay Product Research: https://www.ebay.com/sellercenter/growth/ebay-research-tools
- Shippo pricing: https://goshippo.com/pricing
- WatchCount pricing: https://www.watchcount.com/subscription
- Canva pricing: https://www.canva.com/pricing/
- Supabase RLS: https://supabase.com/docs/guides/database/postgres/row-level-security
- Supabase Storage: https://supabase.com/docs/guides/storage/security/access-control

## Tutorial media
The 29 external tutorials were selected from YouTube search metadata and are all listed as three minutes or less. Their complete content and embed availability have not been independently playback-verified. Videos are attributed to their channels and played through YouTube embeds only when opened, with a link to the original video. External thumbnails and video playback require an internet connection; third-party availability and platform interfaces may change.

The five original VON clips use silent, illustrated instructions, rather than recordings of live marketplace interfaces. The associated reference images are also labeled as illustrative examples. They use sample values, not real buyer or transaction data. The standalone HTML embeds these local assets; the GitHub source uses the relative media paths.

## Future updates
All starter content lives in `data.js`; live directory and seasonal items are stored in the database after setup, not browser storage. Keep schema migrations versioned. Calendar uses US holiday rules, Gregorian Easter and estimated Umm al-Qura lunar dates for Eid; local holidays and school calendars vary. Profit is calculated only when purchase price, a resale price, shipping expenses and fees are known (enter explicit zero when appropriate). ROI is net profit / total known expenses. For changes, edit the source files and regenerate the standalone preview.

