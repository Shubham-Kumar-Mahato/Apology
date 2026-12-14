

A responsive React + Vite apology experience with a six-step questionnaire, Supabase persistence, WhatsApp sharing, and a protected admin dashboard.

## 1. Run locally

```bash
npm install
cp .env.example .env
npm run dev
```

Open the local URL printed by Vite. On Android, the easiest way to test on the same Wi-Fi is to open the network URL printed by Vite (or use `npm run dev -- --host 0.0.0.0`).

## 2. Configure Supabase (real database)

1. Create a project at https://supabase.com.
2. Open **SQL Editor** and run the complete `supabase/schema.sql` file.
3. In **Project Settings → API**, copy the Project URL and `anon`/publishable key into `.env`:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
4. Never put a `service_role` key in this app. The anon key is intended for browser use; RLS is the security boundary.
5. In **Authentication → Users**, create your admin account with your email and a strong password.
6. Copy that user's UUID. In SQL Editor, run:
   ```sql
   insert into public.admin_users (user_id)
   values ('PASTE-AUTH-USER-UUID-HERE');
   ```
   Only IDs explicitly inserted into `admin_users` can read response rows. Keep the admin email/password private.
7. Restart Vite after changing `.env`.

Without valid Supabase configuration, the public questionnaire still works locally and the WhatsApp/copy fallback remains available, but it clearly does **not** claim that a response was saved. The admin dashboard requires Supabase.

## 3. WhatsApp

Set `VITE_WHATSAPP_NUMBER` to your number in international digits-only format, for example `91XXXXXXXXXX`. Do not include `+`, spaces, or dashes. If blank, the site offers native share/copy instead and does not guess a number.

## 4. Deploy

- Push this folder to GitHub.
- Import the repository into Vercel or Netlify.
- Build command: `npm run build`
- Output directory: `dist`
- Add the three `VITE_...` variables in the hosting provider's environment settings.
- Redeploy after adding/changing environment variables.
- Share the deployed public URL with your friend. Keep `/admin` private; access is enforced by Supabase authentication and RLS, not by hiding the route.

## 5. Security notes

- Public users can insert questionnaire responses only. They cannot select response rows.
- Only signed-in users whose UUID is in `admin_users` can read/delete responses.
- Never expose the Supabase service-role key.
- The browser disables repeat clicks during submission. Each accepted database insert receives a server-generated UUID and timestamp.
- Public form submissions are intentionally open to anyone holding the link. For a high-traffic/public campaign, add CAPTCHA and server-side rate limiting (e.g. Supabase Edge Function) to reduce spam.
- A database insert is the source of truth. A WhatsApp share is a separate user-initiated fallback and is not represented as a database save.
Vercel deployment fix - December 14
