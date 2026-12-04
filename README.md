# ICES certificate generator — complete project

## Changes
- Keeps the original certificate generator and template system.
- Online QR now retains the configured QR detail text and appends `Verification link: https://.../c/ICESXXXXXXXXXX` as its final line.
- New online tokens use `ICES` + 10 random characters. Old 10-character tokens remain valid in the Worker.
- Online Records has a button to download **all online records** (not only the current page or selected rows) as one multi-page PDF. The current search filter is respected. Each candidate is a separate page inside the same PDF file.
- The public verification page uses ICES branding and retrieves the saved record using Supabase `get_certificate` RPC.

## Deploy
1. Replace the repository contents with this folder's contents.
2. Run the Supabase SQL setup already supplied, ensuring `public.get_certificate(text)` exists and is executable by `anon, authenticated`.
3. Verify `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` in `wrangler.jsonc` match your project. Never add a Supabase secret/service-role key to browser code or this file.
4. Deploy from the project root: `npx wrangler deploy`.
5. Open the deployed Worker homepage, then QR & Settings. Enter the exact deployed Worker URL as Verification site address, confirm Online verification is ON, and sign in.
6. Generate new certificates. Previously printed QR codes and existing tokens are not changed; old token links continue to be accepted.

## Combined PDF
In Online Records, click **Download ALL online records as ONE combined PDF**. It downloads one PDF file with one certificate per page. If a search is active, only matching records are included. To export everything, clear the search box and click Search before exporting.

## Domain
The default workers.dev hostname includes the Cloudflare account subdomain. To avoid a personal account name in the URL, attach a domain controlled by ICES under Cloudflare Workers > Settings > Domains & Routes, then use that domain in QR & Settings.

## Latest verification fixes
- Supabase request now sends the new publishable key only in the `apikey` header. It no longer incorrectly sends that non-JWT key as a Bearer JWT, which can cause HTTP 401.
- Verification page now renders **every field present in the saved `data` JSON**, including nested objects and arrays, instead of a fixed shortlist of field names. The certificate number is also shown from the database record if it is not duplicated inside `data`.
- The public page continues to retrieve one certificate by its unique token only; it does not expose the certificates table or allow listing records.
- If needed, run `SUPABASE_FIX.sql` in Supabase SQL Editor. Do not expose or use a Supabase secret/service-role key in the browser or Worker source.

## PDF changes (latest)
- Generate Certificate → **Generate PDFs** now also offers **Download ONE combined PDF** (one page per student, one file). The ZIP of separate PDFs is still available.
- **History** has a **PDF** button on every batch. PDFs are never stored: each history entry keeps only a small text record (about 0.5 KB per student, in this browser) and the PDF is rebuilt on demand. Batches made before this update have no saved details; use Online Records for those.
- Combined export (here and in Online Records) now converts each page to a compressed image immediately, so large batches do not run out of memory.
- Supabase still receives only the small text record per certificate. No PDFs or files are uploaded.
- Verification page: ICES logo, field order Certificate No, Name, Aadhar No, Son / Daughter of, DOB, Enrollment, Job Role, Duration, Training Centre, District, State, Assessment Partner, Grade, Place of Issue, Date of Issue.

## Verification address and audit log
- The generator now defaults to the verification site `https://ices-verify.pages.dev`. On first load it switches an empty or old `workers.dev` address to it (one time). It can still be edited in QR & Settings.
- The audit log was removed: nothing is written to it, its card is hidden and old entries are deleted on load.

## Select all
- History: a checkbox in the table header selects every batch, then press Delete selected.
- Online Records: the header checkbox selects the whole page; "Select ALL records (every page)" selects every record (or every search match); "Clear selection" resets. Then press Delete selected (deletes in chunks of 50).

## PDF that follows your Word template (new)
- Saved Templates now has a **PDF layout** button for each template. Do this once per template (and again after you change the Word design): download the prepared Word file, open it in Word, Save as PDF, and upload that PDF back. The app reads where each field sits.
- After generating, **Download PDF of my Word template** gives one PDF (one page per student) with your exact Word design, logos and borders. The History PDF button uses it too when the template has a PDF layout.
- The PDF is small (about 60 KB per page). Values print in a standard font, so names with Hindi characters are skipped with a clear reason; use the Word output for those.
- The older "built-in ICES layout" PDF button is still there.

## Lifetime QR (no website)
- QR & Settings has **Lifetime QR: no website needed**. It turns Online verification off, sets a compact pattern (Cert, Name, DOB, Job, Grade, Date) and error correction M. The QR then holds the details itself, so it scans for as long as the print is readable, with no website, database or account behind it.
- Tested on all 32 sample rows: worst case QR version 7, squares of about 0.50 mm at 1.05 inch. The full 14-field pattern is version 12 to 13 (about 0.36 mm), which is hard to scan on paper.

## One-click PDF of the Word certificates
- **Generate PDF certificates (from your Word template)** makes the Word certificates from the Excel file and then one PDF (one page per student) with exactly the Word layout.
- The first time you use a template, a small window asks you to save that template's PDF from Word once (download prepared file, Save as PDF, upload). It then continues automatically. After that it is one click.

## Values always fully visible and centred
- Every value is centred in its box and never wraps or gets cut off (for example long enrollment numbers or states like Himachal Pradesh). If a value is longer than its line, its font shrinks just enough to fit (down to 55%). Works in both the Word and PDF output.
- Position of each box on the page comes from your Word template; to move a value left or right, drag its text box in Word.

## Clean values and font size
- Hidden characters in Excel cells (extra spaces, line breaks, zero-width characters) are removed before printing.
- A value is only shrunk when it is longer than its line, and never below 80% of the normal size, so the font stays close to the other fields.

## Shared Certificates page (visible to everyone)
- New **Certificates** tab: anyone with the website link can search by name or certificate number and press View PDF. The certificate is drawn on the spot from a saved text record, so no certificate files are stored.
- One-time setup: run `SUPABASE_SHARED_LIST.sql` in Supabase (replace REPLACE_WITH_ADMIN_EMAIL twice with your admin e-mail).
- The admin signs in once in QR & Settings. After that, generating certificates saves the small text records, and pressing **PDF layout** on a template shares its design so every browser draws the same Word design.
- Only the newest 25 are listed without a search; a search needs 3+ letters. Aadhaar is always saved masked. Turn the sharing off in QR & Settings, Public Certificates page.
- The QR is independent of this: with Lifetime QR it holds the details itself.

## Shared data with NO login (latest)
- Templates, PDF layouts, history and certificates are shared automatically with everyone who opens the website. No login, and nobody needs Supabase access: the connection is built into the page.
- One-time setup (admin, once): run `SUPABASE_SHARED_NO_LOGIN.sql` in Supabase > SQL Editor.
- Anyone can add. Nobody can edit or delete through the website; to delete rows use Supabase > Table Editor.
- Aadhaar is always saved masked. Only small text/design data is stored. Turn sharing off in QR & Settings > Shared data.
- The older admin-only `SUPABASE_SHARED_LIST.sql` is no longer needed.

## Values centred on their line, whatever the template is built from
- A value that stands alone in its box, table cell or frame (modern text boxes, older VML boxes, tables) is centred on its line in both the Word and PDF output.
- After updating, press PDF layout on each template once more and upload a fresh PDF so the PDF positions are centred too.

## Separate PDFs in ZIPs, one QR option
- Every PDF download is a **ZIP with one PDF per student** (Generate, History, Shared history and the Certificates tab). Large batches are split into ZIPs of 250.
- **Only one QR option:** the Lifetime QR with all details (no website, no database). QR options and the online-verification card are hidden; error correction is L for the easiest scanning.
- The Online Records tab is hidden (its code is still in the file).

## Padding before placeholders
- Spaces and tabs a template uses to push a placeholder sideways are removed, so the value is centred on its line instead of being shifted, wrapped or cut off (for example "JPR3/CSE-"). Applies to Word and PDF output.
