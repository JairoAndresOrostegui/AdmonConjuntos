const {initializeApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {FieldValue, getFirestore} = require("firebase-admin/firestore");
const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {setGlobalOptions} = require("firebase-functions/v2/options");
const {DEMO_ACCOUNTS, DEMO_COMMUNITY_ID, DEMO_PASSWORD, demoDocuments} = require("./demo-data");

initializeApp();
setGlobalOptions({region: "southamerica-east1", maxInstances: 4});

async function ensureDemoUsers() {
  const auth = getAuth();
  const pairs = [];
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
    pairs.push([account.key, user.uid]);
  }
  return Object.fromEntries(pairs);
}

async function resolveDemoUsers() {
  const pairs = await Promise.all(DEMO_ACCOUNTS.map(async (account) => {
    try {
      const user = await getAuth().getUserByEmail(account.email);
      return [account.key, user.uid];
    } catch (error) {
      if (error.code === "auth/user-not-found") {
        throw new HttpsError("failed-precondition", `Falta la cuenta ${account.email}.`);
      }
      throw error;
    }
  }));
  return Object.fromEntries(pairs);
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

async function resetDemoData(db, uids) {
  await db.recursiveDelete(db.doc(`communities/${DEMO_COMMUNITY_ID}`));
  await Promise.all(Object.values(uids).map((uid) =>
    db.doc(`users/${uid}/memberships/${DEMO_COMMUNITY_ID}`).delete()));
  const documents = demoDocuments(uids, FieldValue.serverTimestamp());
  await writeInBatches(db, documents);
  return documents.length;
}

exports.bootstrapDemo = onCall(async (request) => {
  const bootstrapUid = process.env.DEMO_BOOTSTRAP_UID;
  if (!bootstrapUid || request.auth?.uid !== bootstrapUid) {
    throw new HttpsError("permission-denied", "Inicialización no autorizada.");
  }
  const db = getFirestore();
  const marker = db.doc("system/bootstrapDemo");
  if ((await marker.get()).exists) {
    throw new HttpsError("already-exists", "El demo ya fue inicializado.");
  }
  const uids = await ensureDemoUsers();
  if (uids.system !== bootstrapUid) {
    throw new HttpsError("failed-precondition", "La cuenta de sistema no coincide.");
  }
  await getAuth().setCustomUserClaims(bootstrapUid, {systemAdmin: true});
  const count = await resetDemoData(db, uids);
  await marker.set({initializedAt: FieldValue.serverTimestamp(), initializedBy: bootstrapUid});
  return {communityId: DEMO_COMMUNITY_ID, documents: count};
});

exports.resetDemo = onCall(async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Debes iniciar sesión.");
  if (request.auth.token.systemAdmin !== true) {
    throw new HttpsError("permission-denied", "Solo el administrador del sistema puede restablecer el demo.");
  }
  if (request.data?.confirmation !== "RESTABLECER DEMO") {
    throw new HttpsError("invalid-argument", "Confirmación inválida.");
  }

  const db = getFirestore();
  const uids = await resolveDemoUsers();
  const count = await resetDemoData(db, uids);
  return {communityId: DEMO_COMMUNITY_ID, documents: count, resetAt: new Date().toISOString()};
});
