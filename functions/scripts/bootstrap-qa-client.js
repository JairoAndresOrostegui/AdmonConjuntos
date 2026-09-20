const {DEMO_PASSWORD} = require("../demo-data");

const apiKey = process.env.FIREBASE_WEB_API_KEY;
const projectId = process.env.GCLOUD_PROJECT;
const mode = process.argv[2];
if (!apiKey || !projectId || !["create-system", "bootstrap"].includes(mode)) {
  throw new Error("Usa FIREBASE_WEB_API_KEY, GCLOUD_PROJECT y modo create-system|bootstrap.");
}

async function identity(path, body) {
  const response = await fetch(`https://identitytoolkit.googleapis.com/v1/${path}?key=${apiKey}`, {
    method: "POST", headers: {"content-type": "application/json"}, body: JSON.stringify(body),
  });
  const text = await response.text();
  let result;
  try {
    result = JSON.parse(text);
  } catch (_) {
    throw new Error(`Callable HTTP ${response.status}: ${text.slice(0, 300)}`);
  }
  if (!response.ok) throw new Error(result.error?.message || `Identity HTTP ${response.status}`);
  return result;
}

async function signIn() {
  return identity("accounts:signInWithPassword", {
    email: "sys@demo.co", password: DEMO_PASSWORD, returnSecureToken: true,
  });
}

async function main() {
  if (mode === "create-system") {
    let session;
    try {
      session = await identity("accounts:signUp", {
        email: "sys@demo.co", password: DEMO_PASSWORD, returnSecureToken: true,
      });
    } catch (error) {
      if (!String(error.message).includes("EMAIL_EXISTS")) throw error;
      session = await signIn();
    }
    process.stdout.write(`DEMO_BOOTSTRAP_UID=${session.localId}\n`);
    return;
  }
  const session = await signIn();
  const response = await fetch(
    `https://southamerica-east1-${projectId}.cloudfunctions.net/bootstrapDemo`,
    {
      method: "POST",
      headers: {"content-type": "application/json", authorization: `Bearer ${session.idToken}`},
      body: JSON.stringify({data: {}}),
    },
  );
  const responseText = await response.text();
  let result;
  try {
    result = JSON.parse(responseText);
  } catch (_) {
    throw new Error(`Callable HTTP ${response.status}: ${responseText.slice(0, 300)}`);
  }
  if (!response.ok || result.error) {
    throw new Error(result.error?.message || `Callable HTTP ${response.status}`);
  }
  process.stdout.write(`Demo inicializado: ${result.result.documents} documentos.\n`);
}

main().catch((error) => {
  process.stderr.write(`${error.message}\n`);
  process.exitCode = 1;
});
