# Deploy and Host Reactive Resume on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/reactive-resume-server?referralCode=sLjDXb&utm_medium=integration&utm_source=button&utm_campaign=reactive-resume)

[Reactive Resume](https://github.com/reactive-resume/reactive-resume) is a free and open-source resume builder: write your resume in a live editor, pick from a dozen templates, export a PDF, share it on a public link, and keep cover letters and job applications next to it, with an optional AI assistant on your own provider key. This template runs Reactive Resume v6 (the official image, pinned to a release) with its own Postgres, keeps your uploads on a Railway volume, and creates your account for you on the first boot, with public sign-up closed.

## About Hosting Reactive Resume

- **Yours from the first second.** A fresh Reactive Resume lets anyone who finds the address create an account. Here your account is created from `REACTIVE_RESUME_ADMIN_EMAIL` and the generated `REACTIVE_RESUME_ADMIN_PASSWORD` on a port only the container itself can reach, before the public one opens, and sign-up stays closed (`FLAG_DISABLE_SIGNUPS=true`).
- **Two services.** Reactive Resume (web app, API and PDF rendering in one Node.js process) and Postgres for accounts, resumes, cover letters and applications. Uploaded pictures are kept on a volume at `/app/data`. No Chromium or printer service is needed: v6 renders PDFs itself.
- **Secrets generated.** The session secret and the key that encrypts saved AI provider keys are generated at deploy.
- **A clear page instead of a crash loop.** If a secret is too short, the address or database is missing, the volume isn't attached or the service has too little memory, the service shows a page that says what to fix.

## Common Use Cases

- A private resume builder for yourself, with your data on your own database instead of a hosted service
- One public link per resume (optionally password-protected) to send to recruiters, with view counts
- Tailoring a resume and cover letter per job application, with the application tracker alongside
- A small instance for a family, a class or a career-coaching group (open sign-up or invite them)

## Dependencies for Reactive Resume Hosting

- Postgres (included)

### Deployment Dependencies

- [Reactive Resume on GitHub](https://github.com/reactive-resume/reactive-resume)
- [Reactive Resume self-hosting documentation](https://docs.rxresu.me/self-hosting/docker)
- [Template source on GitHub](https://github.com/two-workspaces/reactive-resume)

### Implementation Details

**Sign in.** Wait for the first deploy to finish (the first boot creates the tables and your account, about a minute), open the Reactive Resume service's domain, and sign in with `REACTIVE_RESUME_ADMIN_EMAIL` and `REACTIVE_RESUME_ADMIN_PASSWORD` from the service's **Variables** tab. Change the password in **Settings** afterwards: editing the variable later has no effect.

**Let others in.** Set `FLAG_DISABLE_SIGNUPS=false` and redeploy to let anyone with the link create an account; set it back to close sign-up again (existing accounts keep working).

**Email (optional).** Without email, sign-in works but password reset and email verification don't. To turn them on, set `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` and `SMTP_FROM` (upstream's variable names). Railway opens outbound SMTP on the Pro plan only.

**AI assistant (optional).** Each user can save their own OpenAI, Anthropic, Gemini or other provider key in **Settings > AI**; keys are encrypted with `ENCRYPTION_SECRET`. To give everyone one shared provider instead, set `AI_PROVIDER`, `AI_MODEL` and `AI_API_KEY`.

**Custom domain.** Add it to the Reactive Resume service, set `APP_URL` to `https://your.domain`, and redeploy.

**Keep the secrets.** `AUTH_SECRET` signs sessions and `ENCRYPTION_SECRET` encrypts saved AI keys. Keep a copy with your backups; a restore with new values signs everyone out and loses saved keys.

**Resources.** Measured on Railway: Reactive Resume uses about 0.2 GB at rest and 0.4–0.5 GB while many PDF and DOCX exports, uploads and edits run at once; Postgres about 0.1–0.2 GB. Node.js sizes its memory to the service's limit, so it runs within the Free plan's 0.5 GB per service (1,500 requests under load with no restart); for a shared instance with many users, give it 1 GB. Below 400 MB the service shows a page saying so instead of restarting in a loop.

Notes and limits:

- Back up the Postgres volume and the `/app/data` volume before upgrades: Railway volumes aren't a portable backup.
- Each template update pins a newer Reactive Resume release; database migrations run on the next boot.
- Resume fonts are loaded from Google Fonts, in the browser and when the server renders a PDF.
- Reactive Resume is MIT-licensed, like this template's wrapper files. This template is not affiliated with the Reactive Resume project.

## Why Deploy Reactive Resume on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying Reactive Resume on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.
