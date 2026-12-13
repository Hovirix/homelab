import { spawnWithForwardedSignals } from "/app/build/runtime-env.mjs";

const {
  INITIAL_PASSWORD: password,
  OMNIROUTE_CLIENT_ID,
  OMNIROUTE_CLIENT_SECRET,
} = process.env;
const baseURL = `http://127.0.0.1:${process.env.PORT || "20128"}`;
const command = [process.execPath, "/app/dev/run-standalone.mjs"];
const loginSettings = "/api/settings/require-login";

async function request(path, { method = "GET", headers = {}, body } = {}) {
  const response = await fetch(baseURL + path, {
    method,
    headers: { "content-type": "application/json", ...headers },
    body: JSON.stringify(body),
    redirect: "error",
    signal: AbortSignal.timeout(5000),
  });
  if (!response.ok)
    throw new Error(`${method} ${path}: HTTP ${response.status}`);
  return response;
}

async function configureOIDC() {
  if (!password || !OMNIROUTE_CLIENT_ID || !OMNIROUTE_CLIENT_SECRET) {
    throw new Error("Missing OmniRoute OIDC bootstrap credentials");
  }

  const child = Bun.spawn(command, {
    env: { ...process.env, HOSTNAME: "127.0.0.1" },
    stdout: "inherit",
    stderr: "inherit",
  });
  let stopping = false;
  const stop = () => {
    stopping = true;
    child.kill();
  };
  process.once("SIGINT", stop);
  process.once("SIGTERM", stop);
  try {
    let settings;
    let startupError;
    for (let attempt = 0; attempt < 60 && child.exitCode === null; attempt++) {
      try {
        settings = await request(loginSettings).then((response) =>
          response.json(),
        );
        if (!settings.settingsUnavailable) break;
      } catch (error) {
        startupError = error;
      }
      await Bun.sleep(1000);
    }
    if (!settings || settings.settingsUnavailable) {
      throw new Error(
        startupError?.message ?? "OmniRoute settings did not become ready",
      );
    }

    if (!settings.oidcEnabled) {
      const session = await request("/api/auth/login", {
        method: "POST",
        body: { password },
      });
      const cookie = session.headers
        .getSetCookie()
        .map((entry) => entry.split(";")[0])
        .join("; ");
      const { token } = await request("/api/auth/csrf", {
        headers: { cookie },
      }).then((response) => response.json());
      await request("/api/settings", {
        method: "PATCH",
        headers: { cookie, "x-omniroute-csrf": token, origin: baseURL },
        body: {
          currentPassword: password,
          oidcEnabled: true,
          oidcDisablePasswordLogin: true,
          oidcIssuer: "https://authentik.hovirix.dev/application/o/omniroute/",
          oidcClientId: OMNIROUTE_CLIENT_ID,
          oidcClientSecret: OMNIROUTE_CLIENT_SECRET,
          oidcScopes: ["openid", "profile", "email", "omniroute_groups"],
          oidcAdmissionClaim: { path: "groups", values: ["omniroute-admins"] },
        },
      });
      settings = await request(loginSettings).then((response) =>
        response.json(),
      );
    }
    if (
      !settings.requireLogin ||
      !settings.oidcEnabled ||
      !settings.oidcDisablePasswordLogin
    ) {
      throw new Error(
        "OmniRoute dashboard is not configured for OIDC-only sign-in",
      );
    }
  } finally {
    child.kill();
    await child.exited;
    process.removeListener("SIGINT", stop);
    process.removeListener("SIGTERM", stop);
    if (stopping) process.exit(0);
  }
}

try {
  await configureOIDC();
} catch (error) {
  console.error(`OmniRoute OIDC setup failed: ${error.message}`);
  process.exit(1);
}
spawnWithForwardedSignals(command[0], command.slice(1), {
  stdio: "inherit",
  env: process.env,
});
