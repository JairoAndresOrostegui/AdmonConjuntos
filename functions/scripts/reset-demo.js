const {applicationDefault, initializeApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {FieldValue, getFirestore} = require("firebase-admin/firestore");
const {
  DEMO_ACCOUNTS,
  DEMO_COMMUNITY_ID,
  DEMO_PASSWORD,
  demoDocuments,
} = require("../demo-data");

const projectId = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
if (!projectId) {
  throw new Error("Define GCLOUD_PROJECT con el proyecto QA antes de ejecutar.");
}

initializeApp({credential: applicationDefault(), projectId});

async function ensureUsers() {
  const auth = getAuth();
  const entries = [];
  for (const account of DEMO_ACCOUNTS) {
    let user;
    try {
      user = await auth.getUserByEmail(account.email);
    } catch (error) {
      if (error.code !== "auth/user-not-found") throw error;
      user = await auth.createUser({
        email: account.email,
        password: DEMO_PASSWORD,
        displayName: account.name,
        emailVerified: true,
      });
    }
    if (account.key === "system") {
      await auth.setCustomUserClaims(user.uid, {
        ...(user.customClaims || {}),
        systemAdmin: true,
      });
    }
    entries.push([account.key, user.uid]);
  }
  return Object.fromEntries(entries);
}

async function writeInBatches(db, documents) {
  for (let offset = 0; offset < documents.length; offset += 450) {
    const batch = db.batch();
    for (const item of documents.slice(offset, offset + 450)) {
      batch.set(db.doc(item.path), item.data, {merge: false});
    }
    await batch.commit();
  }
}

async function main() {
  const db = getFirestore();
  const uids = await ensureUsers();
  await db.recursiveDelete(db.doc(`communities/${DEMO_COMMUNITY_ID}`));
  await Promise.all(Object.values(uids).map((uid) =>
    db.doc(`users/${uid}/memberships/${DEMO_COMMUNITY_ID}`).delete()));
  const documents = demoDocuments(uids, FieldValue.serverTimestamp());
  await writeInBatches(db, documents);
  process.stdout.write(
    `Demo restablecido en ${projectId}: ${documents.length} documentos.\n` +
    `Usuarios conservados. Clave inicial para cuentas nuevas: ${DEMO_PASSWORD}\n`,
  );
}

main().catch((error) => {
  process.stderr.write(`${error.stack || error}\n`);
  process.exitCode = 1;
});
