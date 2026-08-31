#!/usr/bin/env node
/**
 * Reports APNs env shape without printing secrets.
 * Run from backend/: node scripts/check-apns-config.mjs
 */
import { readFileSync, existsSync } from "node:fs";
import { resolve } from "node:path";
import jwt from "jsonwebtoken";
import dotenv from "dotenv";

const envPath = resolve(process.cwd(), ".env");
if (!existsSync(envPath)) {
  console.error("Missing backend/.env");
  process.exit(1);
}

const rawFile = readFileSync(envPath, "utf8");
dotenv.config({ path: envPath });

function present(name) {
  const value = process.env[name];
  return Boolean(value && String(value).trim());
}

function looksLikePath(value) {
  const trimmed = value.trim().replace(/^["']|["']$/g, "");
  return (
    trimmed.endsWith(".p8") ||
    trimmed.startsWith("/") ||
    trimmed.startsWith("./") ||
    trimmed.startsWith("../")
  );
}

const p8 = process.env.APNS_KEY_P8 || "";
const keyId = (process.env.APNS_KEY_ID || "").trim();
const teamId = (process.env.APNS_TEAM_ID || "").trim();
const bundleId = (process.env.APNS_BUNDLE_ID || "").trim();
const production = process.env.APNS_PRODUCTION === "true";

const rawHasKeyLine = /^APNS_KEY_P8=/m.test(rawFile);
const quoted = /^APNS_KEY_P8\s*=\s*["']/m.test(rawFile);
const escapedNewlines = p8.includes("\\n");
const realNewlines = p8.includes("\n");
const hasBegin = p8.includes("BEGIN PRIVATE KEY");
const hasEnd = p8.includes("END PRIVATE KEY");
const asPath = looksLikePath(p8);
const pathExists = asPath && existsSync(p8.trim().replace(/^["']|["']$/g, ""));

let jwtOk = false;
let jwtError = "";
try {
  const pem = p8.replace(/\\n/g, "\n");
  if (pem) {
    jwt.sign({}, pem, {
      algorithm: "ES256",
      keyid: keyId || "TESTKEYID1",
      issuer: teamId || "TEAMID1234",
      expiresIn: "1m",
    });
    jwtOk = true;
  }
} catch (error) {
  jwtError = error instanceof Error ? error.name : "Error";
}

console.log(
  JSON.stringify(
    {
      envFileFound: true,
      APNS_KEY_ID: {
        set: present("APNS_KEY_ID"),
        length: keyId.length,
        looksLikeKeyId: /^[A-Z0-9]{10}$/.test(keyId),
      },
      APNS_TEAM_ID: {
        set: present("APNS_TEAM_ID"),
        length: teamId.length,
        looksLikeTeamId: /^[A-Z0-9]{10}$/.test(teamId),
      },
      APNS_BUNDLE_ID: {
        set: present("APNS_BUNDLE_ID"),
        value: bundleId || "(default in code: com.kooshin.drXaadle)",
      },
      APNS_PRODUCTION: {
        rawSet: present("APNS_PRODUCTION"),
        parsedAsProduction: production,
      },
      APNS_KEY_P8: {
        linePresentInFile: rawHasKeyLine,
        set: present("APNS_KEY_P8"),
        quotedInFile: quoted,
        length: p8.length,
        hasBeginPrivateKey: hasBegin,
        hasEndPrivateKey: hasEnd,
        usesEscapedNewlines: escapedNewlines,
        hasRealNewlines: realNewlines,
        looksLikeFilesystemPath: asPath,
        pathExistsOnDisk: pathExists,
        es256JwtSign: jwtOk ? "ok" : jwtError || "not attempted",
      },
    },
    null,
    2,
  ),
);
