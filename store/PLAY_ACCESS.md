# Google Play API access for the release factory (owner steps, ~10 minutes, free)

Source: developers.google.com/android-publisher/getting_started (fetched 2026-10-25) — "You no longer need to link
your developer account to a Google Cloud Project."

1. **Google Cloud Console** → pick or create a project (no billing account needed) → APIs & Services → Library →
   **Google Play Android Developer API** → **Enable**.
2. IAM & Admin → **Service accounts** → **Create service account** → name `squishy-play-sync` → no Cloud roles → Done.
3. Open it → **Keys** → Add key → Create new key → **JSON**. Save the file as
   `C:\Users\ledaj\.squishy\play-service-account.json` (create the `.squishy` folder; never inside the repo, never
   in chat). This file is a secret — treat it like a password.
4. **Play Console** → Users and permissions → **Invite new users** → paste the service account email
   (`squishy-play-sync@<project>.iam.gserviceaccount.com`) → **App permissions** → add *Squishy Merge* → tick:
   - View app information and download bulk reports (read-only)
   - Manage store presence (listing texts and graphics)
   - Release apps to testing tracks · Manage testing tracks and edit tester lists
   → **Invite user**. (Billing permissions come later, with the billing build.)

Then run `powershell -ExecutionPolicy Bypass -File tools/factory.ps1 play-sync`. It only reads (a temporary edit is
opened and deleted, never committed). Every write still needs `-Apply` + typing APPLY, and AAB uploads / rollouts /
product activation are never automatic.
