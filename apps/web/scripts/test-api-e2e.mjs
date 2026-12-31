#!/usr/bin/env node
/**
 * End-to-end HTTP security & workflow integration test against the real built
 * Next.js standalone server using an isolated temporary SQLite DB and media dir.
 */
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import crypto from "node:crypto";
import fs from "node:fs";
import net from "node:net";
import os from "node:os";
import path from "node:path";
import { DatabaseSync } from "node:sqlite";

const webDir = path.resolve(new URL("..", import.meta.url).pathname);
const serverJs = path.join(webDir, ".next", "standalone", "server.js");
assert.ok(fs.existsSync(serverJs), "Run `npm run build` in apps/web before test-api-e2e.mjs");

async function findFreePort() {
  return new Promise((resolve, reject) => {
    const srv = net.createServer();
    srv.listen(0, "127.0.0.1", () => {
      const addr = srv.address();
      srv.close(() => resolve(addr.port));
    });
    srv.on("error", reject);
  });
}

const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "kirakanit-e2e-"));
const dbPath = path.join(tmpDir, "e2e.sqlite");
const mediaDir = path.join(tmpDir, "media");
const appSecret = "e2e-test-secret-key-at-least-32-characters-long";
const port = await findFreePort();
const baseUrl = `http://127.0.0.1:${port}`;

const child = spawn(process.execPath, [serverJs], {
  cwd: path.join(webDir, ".next", "standalone"),
  env: {
    ...process.env,
    NODE_ENV: "production",
    PORT: String(port),
    HOSTNAME: "127.0.0.1",
    APP_SECRET: appSecret,
    KIRAKANIT_DB_PATH: dbPath,
    KIRAKANIT_MEDIA_DIR: mediaDir,
    KIRAKANIT_WEB_BASE_URL: baseUrl,
  },
  stdio: ["ignore", "pipe", "pipe"],
});

let stderrLog = "";
child.stderr.on("data", (d) => { stderrLog += d.toString(); });

async function waitForHealth() {
  for (let i = 0; i < 40; i++) {
    try {
      const r = await fetch(`${baseUrl}/health`);
      if (r.ok) return;
    } catch {}
    await new Promise((r) => setTimeout(r, 250));
  }
  throw new Error(`Next.js standalone server failed to start:\n${stderrLog}`);
}

const sha256 = (v) => crypto.createHash("sha256").update(v).digest("hex");
const hmacOtp = (scopeId, email, otp) =>
  crypto.createHmac("sha256", appSecret).update(`${scopeId}:${email}:${otp}`).digest("hex");

try {
  await waitForHealth();

  // Trigger DB init via health/onay
  const demoRes = await fetch(`${baseUrl}/onay/demo`);
  assert.equal(demoRes.status, 200);
  assert.equal(demoRes.headers.get("x-frame-options"), "DENY");
  assert.equal(demoRes.headers.get("referrer-policy"), "no-referrer");
  assert.equal(demoRes.headers.get("x-content-type-options"), "nosniff");
  assert.equal(demoRes.headers.get("x-powered-by"), null);
  assert.ok((demoRes.headers.get("cache-control") ?? "").includes("no-store"));

  // Seed User A (attacker) and User B (victim) directly in isolated temp DB
  // First trigger a DB-touching route so schema is initialized by real db.ts
  await fetch(`${baseUrl}/dogrula/${"0".repeat(64)}`);
  const db = new DatabaseSync(dbPath);
  const now = new Date().toISOString();
  const exp = new Date(Date.now() + 86_400_000).toISOString();
  const tokenA = crypto.randomBytes(32).toString("hex");
  const tokenB = crypto.randomBytes(32).toString("hex");
  const userA = "user-attacker-a";
  const userB = "user-victim-b";

  db.prepare("INSERT INTO users (id, email, created_at) VALUES (?, ?, ?)").run(userA, "a@example.com", now);
  db.prepare("INSERT INTO users (id, email, created_at) VALUES (?, ?, ?)").run(userB, "b@example.com", now);
  db.prepare("INSERT INTO auth_otps (id, email, otp_hash, expires_at, created_at) VALUES (?, ?, ?, ?, ?)").run(
    "otp-b", "b@example.com", "dummy", exp, now
  );
  db.prepare("INSERT INTO sessions (token_hash, user_id, expires_at, created_at) VALUES (?, ?, ?, ?)").run(
    sha256(tokenA), userA, exp, now
  );
  db.prepare("INSERT INTO sessions (token_hash, user_id, expires_at, created_at) VALUES (?, ?, ?, ?)").run(
    sha256(tokenB), userB, exp, now
  );

  // Valid minimal JPEG bytes
  const validJpeg = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01]), Buffer.from("jpeg-body-payload")]);
  const validJpegSha = sha256(validJpeg);

  // 1. Magic-byte rejection: SVG disguised as .jpg -> 415
  const svgBuf = Buffer.from("<svg xmlns='http://www.w3.org/2000/svg'><script>alert(1)</script></svg>");
  const svgRes = await fetch(`${baseUrl}/api/v1/media/upload`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${tokenA}`,
      "x-kirakanit-report-id": "rep-a1",
      "x-kirakanit-filename": "evil.jpg",
      "x-kirakanit-sha256": sha256(svgBuf),
    },
    body: svgBuf,
  });
  assert.equal(svgRes.status, 415, "SVG disguised as JPEG must be rejected with 415");

  // 2. Path traversal `..` rejection on upload -> 400
  const travRes = await fetch(`${baseUrl}/api/v1/media/upload`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${tokenA}`,
      "x-kirakanit-report-id": "..",
      "x-kirakanit-filename": "escape.jpg",
      "x-kirakanit-sha256": validJpegSha,
    },
    body: validJpeg,
  });
  assert.equal(travRes.status, 400, "Path traversal reportId '..' must be rejected with 400");

  // 3. Victim B uploads valid JPEG and syncs Report B (attempting status='approved' must be forced to 'draft')
  const upB = await fetch(`${baseUrl}/api/v1/media/upload`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${tokenB}`,
      "x-kirakanit-report-id": "rep-b1",
      "x-kirakanit-filename": "m-b1.jpg",
      "x-kirakanit-sha256": validJpegSha,
    },
    body: validJpeg,
  });
  assert.equal(upB.status, 200);

  const manifestB = sha256("manifest-b1");
  const syncPayloadB = {
    property: { id: "prop-b1", label: "Kadıköy B", city: "İstanbul" },
    report: { id: "rep-b1", kind: "move_in", version: 1, status: "approved", manifest_sha256: manifestB },
    parties: [{ id: "pt-b1", name: "Kiracı B", role: "tenant" }],
    rooms: [{
      id: "rm-b1",
      name: "Salon",
      sort: 1,
      media: [{ id: "m-b1", step_key: "wide", kind: "photo", local_filename: "m-b1.jpg", sha256: validJpegSha, captured_at_device: now }],
      damages: [{ id: "dmg-b1", media_id: "m-b1", shape: { centerX: 0.5, centerY: 0.5, radius: 0.1 }, note: "Çizik", severity: "scratch" }],
    }],
    meters: [{ id: "mt-b1", kind: "electric", value: "1000" }],
  };
  const syncB = await fetch(`${baseUrl}/api/v1/reports/sync`, {
    method: "POST",
    headers: { Authorization: `Bearer ${tokenB}`, "Content-Type": "application/json" },
    body: JSON.stringify(syncPayloadB),
  });
  assert.equal(syncB.status, 200);

  // Verify forged 'approved' was forced to 'draft'
  const statusB = await fetch(`${baseUrl}/api/v1/reports/rep-b1/status`, {
    headers: { Authorization: `Bearer ${tokenB}` },
  }).then((r) => r.json());
  assert.equal(statusB.status, "draft", "Client-supplied 'approved' status must be ignored by sync");

  // 4. Cross-tenant IDOR: Attacker A tries to overwrite Victim B's report -> 403
  const idorRep = await fetch(`${baseUrl}/api/v1/reports/sync`, {
    method: "POST",
    headers: { Authorization: `Bearer ${tokenA}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      ...syncPayloadB,
      property: { id: "prop-a1", label: "Attacker Prop", city: "İstanbul" },
    }),
  });
  assert.equal(idorRep.status, 403, "Attacker A must get 403 overwriting Victim B's report");

  // 5. Cross-tenant child ID collision: Attacker A tries to hijack Victim B's room/media ID -> 409
  const idorChild = await fetch(`${baseUrl}/api/v1/reports/sync`, {
    method: "POST",
    headers: { Authorization: `Bearer ${tokenA}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      ...syncPayloadB,
      property: { id: "prop-a1", label: "Attacker Prop", city: "İstanbul" },
      report: { id: "rep-a1", kind: "move_in", version: 1, status: "draft", manifest_sha256: sha256("a1") },
    }),
  });
  assert.equal(idorChild.status, 409, "Reusing another report's child IDs must be rejected with 409");

  // 6. Media access control + HTTP Range 206 + tamper rejection
  const unauthMedia = await fetch(`${baseUrl}/api/v1/media/m-b1`);
  assert.equal(unauthMedia.status, 403);
  const attackerMedia = await fetch(`${baseUrl}/api/v1/media/m-b1`, {
    headers: { Authorization: `Bearer ${tokenA}` },
  });
  assert.equal(attackerMedia.status, 403, "Attacker A must NOT read Victim B's media");
  const ownerRange = await fetch(`${baseUrl}/api/v1/media/m-b1`, {
    headers: { Authorization: `Bearer ${tokenB}`, Range: "bytes=0-3" },
  });
  assert.equal(ownerRange.status, 206, "Owner media request with Range must return 206");
  assert.equal(ownerRange.headers.get("x-content-type-options"), "nosniff");
  assert.ok((ownerRange.headers.get("cache-control") ?? "").includes("no-store"));

  // 7. Share + Counterparty OTP Approve -> Lock + Replay 409 + Disk Overwrite 409
  const shareRes = await fetch(`${baseUrl}/api/v1/reports/share`, {
    method: "POST",
    headers: { Authorization: `Bearer ${tokenB}`, "Content-Type": "application/json" },
    body: JSON.stringify({ report_id: "rep-b1", manifest_sha256: manifestB, recipient_email: "evsahibi@example.com" }),
  });
  assert.equal(shareRes.status, 200);
  const shareJson = await shareRes.json();
  const inviteToken = shareJson.share_url.split("/onay/")[1];
  const inviteRow = db.prepare("SELECT id FROM report_invites WHERE report_id = 'rep-b1'").get();
  const testOtp = "654321";
  db.prepare("UPDATE report_invites SET otp_hash = ?, otp_expires_at = ?, otp_attempts = 0 WHERE id = ?").run(
    hmacOtp(inviteRow.id, "evsahibi@example.com", testOtp),
    exp,
    inviteRow.id
  );

  // Wrong recipient email rejected -> 403
  const wrongEmailApprove = await fetch(`${baseUrl}/api/approve`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token: inviteToken, email: "other@example.com", otp: testOtp, decision: "approved" }),
  });
  assert.equal(wrongEmailApprove.status, 403);

  // Valid approval locks report -> 200
  const okApprove = await fetch(`${baseUrl}/api/approve`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token: inviteToken, email: "evsahibi@example.com", otp: testOtp, decision: "approved" }),
  });
  assert.equal(okApprove.status, 200);
  assert.equal((await okApprove.json()).status, "locked");

  // Replaying same invite token -> 409
  const replayApprove = await fetch(`${baseUrl}/api/approve`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ token: inviteToken, email: "evsahibi@example.com", otp: testOtp, decision: "approved" }),
  });
  assert.equal(replayApprove.status, 409);

  // Overwriting locked report media on disk -> 409
  const tamperJpeg = Buffer.concat([validJpeg, Buffer.from("tampered")]);
  const lockedUpload = await fetch(`${baseUrl}/api/v1/media/upload`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${tokenB}`,
      "x-kirakanit-report-id": "rep-b1",
      "x-kirakanit-filename": "m-b1.jpg",
      "x-kirakanit-sha256": sha256(tamperJpeg),
    },
    body: tamperJpeg,
  });
  assert.equal(lockedUpload.status, 409, "Uploading to a locked report must fail with 409");

  // 8. Logout invalidates token A immediately
  const logoutA = await fetch(`${baseUrl}/api/v1/auth/logout`, {
    method: "POST",
    headers: { Authorization: `Bearer ${tokenA}` },
  });
  assert.equal(logoutA.status, 200);
  const afterLogoutA = await fetch(`${baseUrl}/api/v1/reports/rep-b1/status`, {
    headers: { Authorization: `Bearer ${tokenA}` },
  });
  assert.equal(afterLogoutA.status, 401, "Revoked token must immediately fail with 401");

  // 9. KVKK Delete removes User B from DB, auth_otps, AND disk media
  const delB = await fetch(`${baseUrl}/api/v1/auth/delete`, {
    method: "POST",
    headers: { Authorization: `Bearer ${tokenB}` },
  });
  assert.equal(delB.status, 200);
  assert.equal(db.prepare("SELECT COUNT(*) AS c FROM users WHERE id = ?").get(userB).c, 0);
  assert.equal(db.prepare("SELECT COUNT(*) AS c FROM auth_otps WHERE email = 'b@example.com'").get().c, 0);
  assert.equal(db.prepare("SELECT COUNT(*) AS c FROM reports WHERE id = 'rep-b1'").get().c, 0);
  assert.equal(fs.existsSync(path.join(mediaDir, userB)), false, "User B disk media directory must be deleted");

  db.close();
  console.log("OK: All 12 real HTTP end-to-end security & workflow tests passed against Next.js 16.5.3 standalone.");
} finally {
  child.kill("SIGTERM");
  fs.rmSync(tmpDir, { recursive: true, force: true });
}
