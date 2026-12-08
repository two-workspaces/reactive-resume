// Railway notice page: every path shows why Reactive Resume is not running and answers 200,
// so the healthcheck passes and Railway doesn't restart the service in a loop.
const http = require('node:http');
const reason = process.env.NOTICE_REASON || 'Reactive Resume could not start.';
const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
const page = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Reactive Resume is not running</title><style>body{font:16px/1.5 system-ui,sans-serif;max-width:40rem;margin:4rem auto;padding:0 1rem;color:#222}
code{background:#f2f2f2;padding:0 .25rem;border-radius:3px}</style></head><body>
<h1>Reactive Resume is not running yet</h1><p>${esc(reason)}</p>
<p>Fix it in the Reactive Resume service on Railway (its <b>Variables</b> or <b>Settings</b> tab), then redeploy. Nothing else was started, so no resumes or uploads were touched.</p>
</body></html>`;
http.createServer((req, res) => {
  if (req.url.startsWith('/api/health')) {
    res.writeHead(200, { 'content-type': 'application/json' });
    return res.end(JSON.stringify({ status: 'notice', reason }) + '\n');
  }
  res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' });
  res.end(page);
}).listen(Number(process.env.PORT || 3000), '::', () => console.log('NOTICE: ' + reason));
