import { createSign } from "node:crypto";

const required = ["APPLE_API_KEY_P8", "APPLE_API_KEY_ID", "APPLE_API_ISSUER_ID", "APP_STORE_VERSION"];
for (const name of required) {
  if (!process.env[name]) throw new Error(`Missing environment variable: ${name}`);
}

const bundleId = "br.com.CATECISMO.DAIGREJACAToLICA";
const base64url = (value) => Buffer.from(value).toString("base64url");
const now = Math.floor(Date.now() / 1000);
const header = base64url(JSON.stringify({ alg: "ES256", kid: process.env.APPLE_API_KEY_ID, typ: "JWT" }));
const payload = base64url(JSON.stringify({
  iss: process.env.APPLE_API_ISSUER_ID,
  iat: now,
  exp: now + 600,
  aud: "appstoreconnect-v1",
}));
const unsignedToken = `${header}.${payload}`;
const signer = createSign("SHA256");
signer.update(unsignedToken);
signer.end();
const privateKey = process.env.APPLE_API_KEY_P8.replace(/\\n/g, "\n");
const signature = signer.sign({ key: privateKey, dsaEncoding: "ieee-p1363" });
const token = `${unsignedToken}.${base64url(signature)}`;

async function request(path, { method = "GET", body } = {}) {
  const response = await fetch(`https://api.appstoreconnect.apple.com${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  const raw = await response.text();
  const result = raw ? JSON.parse(raw) : {};
  if (!response.ok) {
    throw new Error(`App Store Connect ${method} failed (${response.status}): ${JSON.stringify(result.errors ?? result)}`);
  }
  return result;
}

const appFilter = new URLSearchParams({ "filter[bundleId]": bundleId, limit: "200" });
const apps = await request(`/v1/apps?${appFilter}`);
const app = (apps.data ?? []).find(({ attributes }) => attributes?.bundleId === bundleId);
if (!app) throw new Error(`App Store Connect app not found for bundle ID ${bundleId}`);

const version = process.env.APP_STORE_VERSION;
const versions = await request(`/v1/apps/${encodeURIComponent(app.id)}/appStoreVersions?limit=200`);
const existing = (versions.data ?? []).find(({ attributes }) =>
  attributes?.platform === "IOS" && attributes?.versionString === version,
);

if (existing) {
  console.log(`App Store version ${version} already exists (${existing.attributes.appStoreState}).`);
} else {
  const created = await request("/v1/appStoreVersions", {
    method: "POST",
    body: {
      data: {
        type: "appStoreVersions",
        attributes: { platform: "IOS", versionString: version, releaseType: "MANUAL" },
        relationships: { app: { data: { type: "apps", id: app.id } } },
      },
    },
  });
  console.log(`Created App Store version ${version} (${created.data?.attributes?.appStoreState ?? "draft"}).`);
}
