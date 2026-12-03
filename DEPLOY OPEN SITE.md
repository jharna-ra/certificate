# Open site: shared history + templates, lifetime QR, one PDF per student

## 1. GitHub (commit these 5 files, same folders)
public/index.html   public/v.html   public/revoked.json   src/index.js   wrangler.jsonc
(v.html is the page the QR link opens. revoked.json = cancelled certificates, {} means none.)

## 2. Supabase (once)
SQL Editor > New query > paste SUPABASE_SHARED.sql (change YOUR-ADMIN-EMAIL@example.com first) > Run.
Authentication > Users: make sure your admin user exists (only the admin needs a login).

## 3. Cloudflare (once): Workers & Pages > your Worker > Settings > Variables and Secrets
- ICES_SIGNING_KEY  (type: Secret)  = text of ICES_PRIVATE_KEY_KEEP_SECRET.pem between the BEGIN and END lines, as one line
- STAFF_PIN         (type: Secret, OPTIONAL but recommended) = a PIN your team types once per browser
Then redeploy (Deployments > Retry, or push any commit).

## 4. Check
Open the site: it asks for the PIN (if set), then shows Generate Certificate and History. History lists every batch for everyone.
Admin: click "Admin sign-in" (top right) to manage templates and settings.

## Storage
A history record is about 0.6 KB per certificate. 500 certificates = about 0.3 MB; 100,000 = about 60 MB.
The lifetime QR stores nothing online. PDFs and Word files are made on the user's computer and never stored.
