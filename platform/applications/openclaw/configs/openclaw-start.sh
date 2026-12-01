#!/bin/sh

set -eu
umask 077

# Keep one writable config: Doctor cannot persist repairs through Swarm includes.
node --input-type=commonjs <<'JS'
const fs = require("node:fs");
const root = "/home/node/.openclaw";
fs.mkdirSync(root, { recursive: true, mode: 0o700 });
const path = `${root}/openclaw.json`;
if (!fs.existsSync(path)) {
  fs.copyFileSync("/etc/openclaw/openclaw.json", path, fs.constants.COPYFILE_EXCL);
}
const config = JSON.parse(fs.readFileSync(path, "utf8"));
let changed = false;
for (const [key, value] of Object.entries(config)) {
  if (typeof value?.$include === "string") {
    const { $include, ...overrides } = value;
    config[key] = { ...JSON.parse(fs.readFileSync($include, "utf8")), ...overrides };
    changed = true;
  }
}
if (changed) {
  if (!fs.existsSync(`${path}.before-inline-config`)) {
    fs.copyFileSync(path, `${path}.before-inline-config`, fs.constants.COPYFILE_EXCL);
  }
  fs.writeFileSync(`${path}.tmp`, `${JSON.stringify(config, null, 2)}\n`, { mode: 0o600 });
  fs.renameSync(`${path}.tmp`, path);
}
JS

# Keep the image's pre-start migration checks after our bootstrap.
exec node /app/docker-entrypoint.mjs node openclaw.mjs gateway
