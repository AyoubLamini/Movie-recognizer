// Ensures the SQLite DB file exists and has tables matching prisma/schema.prisma.
// Runs automatically before `npm run dev` (see "predev" in package.json).
import { existsSync } from 'node:fs';
import { execSync } from 'node:child_process';
import path from 'node:path';
import { createRequire } from 'node:module';
import 'dotenv/config';

const require = createRequire(import.meta.url);
const dbUrl = process.env.DATABASE_URL ?? 'file:./dev.db';
const dbPath = path.resolve(process.cwd(), dbUrl.replace(/^file:/, ''));

function hasUserTable() {
  if (!existsSync(dbPath)) return false;
  try {
    const Database = require('better-sqlite3');
    const db = new Database(dbPath, { readonly: true });
    const row = db
      .prepare("SELECT name FROM sqlite_master WHERE type='table' AND name='User'")
      .get();
    db.close();
    return !!row;
  } catch {
    return false;
  }
}

if (!hasUserTable()) {
  console.log(
    !existsSync(dbPath)
      ? `[ensure-db] ${dbPath} not found. Creating schema...`
      : `[ensure-db] ${dbPath} exists but is missing tables. Syncing schema...`
  );
  execSync('npx prisma db push', { stdio: 'inherit' });
} else {
  console.log('[ensure-db] Database is up to date.');
}
