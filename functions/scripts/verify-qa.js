const {DEMO_ACCOUNTS, DEMO_COMMUNITY_ID, DEMO_PASSWORD} = require("../demo-data");

const apiKey = process.env.FIREBASE_WEB_API_KEY;
const projectId = process.env.GCLOUD_PROJECT;
const verifyReset = process.argv.includes("--reset");
if (!apiKey || !projectId) {
  throw new Error("Define FIREBASE_WEB_API_KEY y GCLOUD_PROJECT.");
}

async function signIn(email) {
  const response = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${apiKey}`,
    {
      method: "POST",
      headers: {"content-type": "application/json"},
      body: JSON.stringify({email, password: DEMO_PASSWORD, returnSecureToken: true}),
    },
  );
  const body = await response.json();
  if (!response.ok) throw new Error(`${email}: autenticación HTTP ${response.status}.`);
  return {uid: body.localId, token: body.idToken};
}

async function getDocument(session, path) {
  return fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${path}`,
    {headers: {authorization: `Bearer ${session.token}`}},
  );
}

async function requireStatus(label, response, expected) {
  if (response.status !== expected) {
    const detail = (await response.text()).slice(0, 250);
    throw new Error(`${label}: esperaba HTTP ${expected}, recibió ${response.status}: ${detail}`);
  }
  process.stdout.write(`✓ ${label}\n`);
}

async function callReset(session) {
  const response = await fetch(
    `https://southamerica-east1-${projectId}.cloudfunctions.net/resetDemo`,
    {
      method: "POST",
      headers: {
        "content-type": "application/json",
        authorization: `Bearer ${session.token}`,
      },
      body: JSON.stringify({data: {confirmation: "RESTABLECER DEMO"}}),
    },
  );
  const body = await response.json();
  if (!response.ok || body.error) {
    throw new Error(`resetDemo: ${body.error?.message || `HTTP ${response.status}`}`);
  }
  if (body.result.communityId !== DEMO_COMMUNITY_ID || body.result.documents < 50) {
    throw new Error("resetDemo devolvió un resultado incompleto.");
  }
  process.stdout.write(`✓ reset preservó Auth y recreó ${body.result.documents} documentos\n`);
}

async function main() {
  const sessions = Object.fromEntries(await Promise.all(DEMO_ACCOUNTS.map(async (account) =>
    [account.key, await signIn(account.email)])));
  process.stdout.write(`✓ autenticación real: ${DEMO_ACCOUNTS.length}/${DEMO_ACCOUNTS.length} perfiles\n`);

  for (const account of DEMO_ACCOUNTS) {
    await requireStatus(
      `${account.email} lee su membresía`,
      await getDocument(sessions[account.key],
        `users/${sessions[account.key].uid}/memberships/${DEMO_COMMUNITY_ID}`),
      200,
    );
  }

  await requireStatus(
    "residente aislado de la membresía de otro usuario",
    await getDocument(sessions.leo,
      `users/${sessions.ana.uid}/memberships/${DEMO_COMMUNITY_ID}`),
    403,
  );
  await requireStatus(
    "residente lee su propio cobro",
    await getDocument(sessions.leo,
      `communities/${DEMO_COMMUNITY_ID}/charges/charge-leo-admin`),
    200,
  );
  await requireStatus(
    "residente no lee el cobro de otra propiedad",
    await getDocument(sessions.leo,
      `communities/${DEMO_COMMUNITY_ID}/charges/charge-ana-admin`),
    403,
  );
  await requireStatus(
    "miembro de junta consulta la cartera del conjunto",
    await getDocument(sessions.ana,
      `communities/${DEMO_COMMUNITY_ID}/charges/charge-leo-admin`),
    200,
  );
  await requireStatus(
    "administrador del conjunto lee cobros del conjunto",
    await getDocument(sessions.admin,
      `communities/${DEMO_COMMUNITY_ID}/charges/charge-leo-admin`),
    200,
  );
  if (verifyReset) await callReset(sessions.system);
}

main().catch((error) => {
  process.stderr.write(`${error.message}\n`);
  process.exitCode = 1;
});
