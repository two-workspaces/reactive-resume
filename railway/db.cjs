// node /railway/db.cjs "SQL": prints the first column of the first row, or exits 2 with the
// error message (the image has no psql; pg ships with the server).
const { createRequire } = require('node:module');
const pg = createRequire('/app/apps/server/package.json')('pg');
const client = new pg.Client({ connectionString: process.env.DATABASE_URL, connectionTimeoutMillis: 5000 });
client.connect()
  .then(() => client.query(process.argv[2]))
  .then((r) => { const row = r.rows[0]; console.log(row ? Object.values(row)[0] : ''); return client.end(); })
  .catch((e) => { console.error(String(e.message || e).replace(/postgres(ql)?:\/\/\S+/g, '[DATABASE_URL]')); process.exit(2); });
