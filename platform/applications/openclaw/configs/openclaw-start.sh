#!/bin/sh

set -eu
umask 077

# Git owns settings; Doctor gets a writable copy. Credentials stay in persistent state.
node --input-type=commonjs <<'JS'
const fs = require("node:fs");
const root = "/home/node/.openclaw";
fs.mkdirSync(root, { recursive: true, mode: 0o700 });
const path = `${root}/openclaw.json`;
if (fs.existsSync(path) && !fs.existsSync(`${path}.before-git-managed`)) {
  fs.copyFileSync(path, `${path}.before-git-managed`, fs.constants.COPYFILE_EXCL);
}
const config = JSON.parse(fs.readFileSync("/etc/openclaw/openclaw.json", "utf8"));
for (const [key, value] of Object.entries(config)) {
  if (typeof value?.$include === "string") {
    const { $include, ...overrides } = value;
    config[key] = { ...JSON.parse(fs.readFileSync($include, "utf8")), ...overrides };
  }
}
fs.writeFileSync(`${path}.tmp`, `${JSON.stringify(config, null, 2)}\n`, { mode: 0o600 });
fs.renameSync(`${path}.tmp`, path);
JS

# Keep the image's pre-start migration checks after our bootstrap.
exec node /app/docker-entrypoint.mjs node openclaw.mjs gateway
