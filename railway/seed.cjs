// Waits for the loopback-only server, then signs up the owner's account through the app's own
// sign-up endpoint (so the password is hashed and the profile set up exactly as in the UI).
const port = process.env.SEED_PORT;
const origin = process.env.APP_URL.replace(/\/+$/, '');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
(async () => {
  let up = false;
  for (let i = 0; i < 180; i++) {
    try { const r = await fetch(`http://127.0.0.1:${port}/api/health`); if (r.status < 500) { up = true; break; } } catch {}
    await sleep(2000);
  }
  if (!up) { console.log('DOWN'); process.exit(3); }
  const r = await fetch(`http://127.0.0.1:${port}/api/auth/sign-up/email`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', origin },
    body: JSON.stringify({
      name: process.env.REACTIVE_RESUME_ADMIN_NAME || 'Owner',
      email: process.env.REACTIVE_RESUME_ADMIN_EMAIL,
      password: process.env.REACTIVE_RESUME_ADMIN_PASSWORD,
    }),
  });
  const text = (await r.text()).slice(0, 300);
  console.log(`${r.status} ${text}`);
  process.exit(r.ok ? 0 : 4);
})();
