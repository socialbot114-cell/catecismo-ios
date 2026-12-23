// Read-only App Store Connect status report for the Catecismo iOS app.
// Only GET requests are sent. Requires APPLE_API_KEY_P8, APPLE_API_KEY_ID and APPLE_API_ISSUER_ID.
// Prints text tables to stdout and, when GITHUB_STEP_SUMMARY is set, appends a Markdown summary.
import { createSign } from "node:crypto";
import { appendFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";

const BUNDLE_ID = "br.com.CATECISMO.DAIGREJACAToLICA";
const API_BASE = "https://api.appstoreconnect.apple.com";
const VERSION_LIMIT = 5;
const BUILD_LIMIT = 5;
const REQUIRED = ["APPLE_API_KEY_P8", "APPLE_API_KEY_ID", "APPLE_API_ISSUER_ID"];

const base64url = (value) => Buffer.from(value).toString("base64url");
const timeOf = (value) => Date.parse(value) || 0;

export function makeToken(env = process.env, now = Math.floor(Date.now() / 1000)) {
  for (const name of REQUIRED) {
    if (!env[name]) throw new Error(`Missing environment variable: ${name}`);
  }
  const header = base64url(JSON.stringify({ alg: "ES256", kid: env.APPLE_API_KEY_ID, typ: "JWT" }));
  const payload = base64url(JSON.stringify({
    iss: env.APPLE_API_ISSUER_ID,
    iat: now,
    exp: now + 600,
    aud: "appstoreconnect-v1",
  }));
  const unsignedToken = `${header}.${payload}`;
  const signer = createSign("SHA256");
  signer.update(unsignedToken);
  signer.end();
  const privateKey = env.APPLE_API_KEY_P8.replace(/\\n/g, "\n");
  const signature = signer.sign({ key: privateKey, dsaEncoding: "ieee-p1363" });
  return `${unsignedToken}.${base64url(signature)}`;
}

export function createGet(token, fetchImpl = fetch) {
  return async function get(path) {
    let response;
    try {
      response = await fetchImpl(`${API_BASE}${path}`, {
        method: "GET",
        headers: { Authorization: `Bearer ${token}`, Accept: "application/json" },
        signal: AbortSignal.timeout(30_000),
      });
    } catch (error) {
      throw new Error(`App Store Connect GET ${path} failed: ${error.message}`);
    }
    const raw = await response.text();
    let result;
    try {
      result = raw ? JSON.parse(raw) : {};
    } catch {
      throw new Error(`App Store Connect GET ${path} returned a non-JSON body (${response.status})`);
    }
    if (!response.ok) {
      throw new Error(`App Store Connect GET ${path} failed (${response.status}): ${JSON.stringify(result.errors ?? result)}`);
    }
    return result;
  };
}

export function formatDate(value) {
  if (!value) return "-";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return String(value);
  return `${date.toISOString().slice(0, 16).replace("T", " ")} UTC`;
}

export function formatTable(headers, rows) {
  const widths = headers.map((header, column) =>
    Math.max(header.length, ...rows.map((row) => String(row[column]).length)),
  );
  const line = (cells) => cells.map((cell, column) => String(cell).padEnd(widths[column])).join("  ").trimEnd();
  return [line(headers), widths.map((width) => "-".repeat(width)).join("  "), ...rows.map(line)].join("\n");
}

export function markdownTable(headers, rows) {
  const cell = (value) => String(value).replace(/\|/g, "\\|");
  return [
    `| ${headers.map(cell).join(" | ")} |`,
    `| ${headers.map(() => "---").join(" | ")} |`,
    ...rows.map((row) => `| ${row.map(cell).join(" | ")} |`),
  ].join("\n");
}

const withPlaceholder = (rows, columns) =>
  rows.length ? rows : [["none", ...Array(columns - 1).fill("-")]];

const buildLabel = (build) => {
  if (!build) return "-";
  return build.attributes?.version ?? (build.id ? `id ${build.id}` : "-");
};

const expiredLabel = (expired) => (expired === undefined ? "-" : expired ? "yes" : "no");

export function renderReport({ app, entries, builds, generatedAt }) {
  const name = app.attributes?.name ?? "Catecismo";
  const generated = formatDate(generatedAt.toISOString());

  const versionHeaders = ["Version", "State", "Created", "Build"];
  const versionRows = withPlaceholder(
    entries.map(({ version, build }) => [
      version.attributes?.versionString ?? "-",
      version.attributes?.appStoreState ?? "-",
      formatDate(version.attributes?.createdDate),
      buildLabel(build),
    ]),
    versionHeaders.length,
  );

  const buildHeaders = ["Build", "Uploaded", "Processing", "Expired"];
  const buildRows = withPlaceholder(
    builds.map((build) => [
      build.attributes?.version ?? "-",
      formatDate(build.attributes?.uploadedDate),
      build.attributes?.processingState ?? "-",
      expiredLabel(build.attributes?.expired),
    ]),
    buildHeaders.length,
  );

  const text = [
    "Catecismo iOS: App Store Connect status (read-only)",
    `${name} (${BUNDLE_ID}), app ID ${app.id}. Generated ${generated}.`,
    "",
    "App Store versions (iOS, newest first)",
    formatTable(versionHeaders, versionRows),
    "",
    "Latest builds (newest upload first)",
    formatTable(buildHeaders, buildRows),
  ].join("\n");

  const markdown = [
    "## Catecismo iOS: App Store Connect status (read-only)",
    "",
    `${name} (\`${BUNDLE_ID}\`), app ID \`${app.id}\`. Generated ${generated}.`,
    "",
    "### App Store versions (iOS, newest first)",
    "",
    markdownTable(versionHeaders, versionRows),
    "",
    "### Latest builds (newest upload first)",
    "",
    markdownTable(buildHeaders, buildRows),
  ].join("\n");

  return { text, markdown };
}

export async function run({ env = process.env, fetchImpl = fetch } = {}) {
  const get = createGet(makeToken(env), fetchImpl);

  const appFilter = new URLSearchParams({ "filter[bundleId]": BUNDLE_ID, limit: "200" });
  const apps = await get(`/v1/apps?${appFilter}`);
  const app = (apps.data ?? []).find(({ attributes }) => attributes?.bundleId === BUNDLE_ID);
  if (!app) throw new Error(`App Store Connect app not found for bundle ID ${BUNDLE_ID}`);

  const versionsResponse = await get(`/v1/apps/${encodeURIComponent(app.id)}/appStoreVersions?limit=200`);
  const versions = (versionsResponse.data ?? [])
    .filter(({ attributes }) => attributes?.platform === "IOS")
    .sort((a, b) => timeOf(b.attributes?.createdDate) - timeOf(a.attributes?.createdDate))
    .slice(0, VERSION_LIMIT);

  const buildsParams = new URLSearchParams({
    "filter[app]": app.id,
    sort: "-uploadedDate",
    limit: String(BUILD_LIMIT),
  });
  const [buildsResponse, ...attached] = await Promise.all([
    get(`/v1/builds?${buildsParams}`),
    ...versions.map(({ id }) => get(`/v1/appStoreVersions/${encodeURIComponent(id)}/build`)),
  ]);

  const entries = versions.map((version, index) => ({ version, build: attached[index].data ?? null }));
  return renderReport({ app, entries, builds: buildsResponse.data ?? [], generatedAt: new Date() });
}

async function main() {
  const report = await run();
  process.stdout.write(`${report.text}\n`);
  if (process.env.GITHUB_STEP_SUMMARY) {
    appendFileSync(process.env.GITHUB_STEP_SUMMARY, `${report.markdown}\n`);
  }
}

const isEntrypoint = Boolean(process.argv[1]) && resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isEntrypoint) {
  main().catch((error) => {
    console.error(`App Store status failed: ${error.message}`);
    process.exitCode = 1;
  });
}
