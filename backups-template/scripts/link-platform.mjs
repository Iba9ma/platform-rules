// يربط منصة بالنسخ الاحتياطي : يقرأ مفاتيحها من .env.local على الجهاز ويحفظها أسراراً مشفّرة في مستودع backups.
// لا يطبع أي قيمة. يشغّله صاحب المنصات بنفسه :
// node link-platform.mjs "C:\المنصات\أجيال" AJYAL
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";

const [dir, prefix] = process.argv.slice(2);
if (!dir || !/^[A-Z][A-Z0-9_]*$/.test(prefix ?? "")) { console.error("الاستعمال : مجلد المنصة ثم اسمها بحروف كبيرة"); process.exit(1); }
const env = {};
for (const line of fs.readFileSync(path.join(dir, ".env.local"), "utf8").split(/\r?\n/)) {
  const m = /^([A-Z0-9_]+)\s*=\s*(.*)$/.exec(line.trim());
  if (m) env[m[1]] = m[2].replace(/^(["'])(.*)\1$/, "$2");
}
if (!env.DATABASE_URL) { console.error("ما لقيت رابط قاعدة البيانات"); process.exit(1); }
// أداة النسخ تحتاج الاتصال المباشر في Neon لا المجمّع
const db = new URL(env.DATABASE_URL);
if (db.hostname.endsWith(".neon.tech")) db.hostname = db.hostname.replace("-pooler.", ".");
const secrets = { DATABASE_URL: db.toString() };
if (env.AWS_SECRET_ACCESS_KEY) Object.assign(secrets, {
  S3_ENDPOINT: env.AWS_ENDPOINT_URL_S3, S3_BUCKET: env.STORAGE_BUCKET || "files",
  S3_KEY_ID: env.AWS_ACCESS_KEY_ID, S3_SECRET: env.AWS_SECRET_ACCESS_KEY, S3_REGION: env.AWS_REGION,
});
for (const [k, v] of Object.entries(secrets)) {
  if (!v) { console.error(`ناقص : ${k}`); process.exit(1); }
  const r = spawnSync("gh", ["secret", "set", `${prefix}_${k}`, "-R", "Iba9ma/backups"], { input: v, encoding: "utf8" });
  if (r.status !== 0) { console.error(`تعثّر ${prefix}_${k}`, r.stderr || r.error?.message); process.exit(1); }
  console.log(`تم : ${prefix}_${k}`);
}
console.log("خلص الربط");
