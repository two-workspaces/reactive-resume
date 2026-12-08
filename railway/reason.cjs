// node /railway/reason.cjs LOGFILE: one line saying why the server stopped, for the notice page.
// Prefers the variable checks' own messages over the stack trace that follows them.
const log = require('node:fs').readFileSync(process.argv[2], 'utf8').replace(/postgres(ql)?:\/\/\S+/g, '[DATABASE_URL]');
const vars = [...log.matchAll(/message: '([^']+)'/g)].map((m) => m[1]);
let reason;
if (/Invalid environment variables/.test(log) && vars.length) reason = `A variable is invalid: ${[...new Set(vars)].join('; ')}.`;
else {
  const lines = log.split('\n').map((l) => l.trim()).filter((l) => l && !l.startsWith('at ') && !l.startsWith('Node.js v'));
  const err = lines.filter((l) => /error|failed|refused|not writable|ENOTFOUND|ECONN/i.test(l));
  reason = (err.length ? err.slice(0, 3) : lines.slice(-3)).join(' ');
}
console.log(reason.slice(0, 600));
