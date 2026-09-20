const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");

const projectId = "admonconjuntos";
let env;

test.before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) return;
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, "..", "..", "firestore.rules"), "utf8"),
    },
  });
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await db.doc("users/admin/memberships/tenant-a").set({
      active: true, roles: ["community_admin"], propertyNodeIds: [],
    });
    await db.doc("users/resident/memberships/tenant-a").set({
      active: true, roles: ["resident"], propertyNodeIds: ["apt-1"],
    });
    await db.doc("communities/tenant-a/memberships/resident").set({
      active: true, roles: ["resident"], propertyNodeIds: ["apt-1"],
    });
    await db.doc("communities/tenant-a/memberships/other").set({
      active: true, roles: ["resident"], propertyNodeIds: ["apt-2"],
    });
    await db.doc("users/outsider/memberships/tenant-b").set({
      active: true, roles: ["resident"], propertyNodeIds: ["apt-9"],
    });
    await db.doc("communities/tenant-a").set({name: "Tenant A"});
    await db.doc("communities/tenant-a/charges/own").set({
      debtorUid: "resident", propertyNodeId: "apt-1", status: "published", amount: 100,
    });
    await db.doc("communities/tenant-a/charges/other").set({
      debtorUid: "other", propertyNodeId: "apt-2", status: "published", amount: 100,
    });
    await db.doc("communities/tenant-a/payments/approved").set({
      payerUid: "resident", amount: 100, status: "approved",
    });
  });
});

test.after(async () => {
  if (env) await env.cleanup();
});

test("rules tests require emulator", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, () => {
  assert.ok(env);
});

test("unauthenticated users cannot read or write tenant data", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, async () => {
  const db = env.unauthenticatedContext().firestore();
  const ref = db.doc("communities/tenant-a");
  await assertFails(ref.get());
  await assertFails(ref.set({name: "Intruso"}));
});

test("system administrator can create a tenant", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, async () => {
  const db = env.authenticatedContext("system", {systemAdmin: true}).firestore();
  await assertSucceeds(db.doc("communities/tenant-system").set({name: "Nuevo tenant"}));
});

test("tenant isolation denies an unrelated resident", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, async () => {
  const outsider = env.authenticatedContext("outsider").firestore();
  await assertFails(outsider.doc("communities/tenant-a").get());
});

test("administrator can create a property node and resident cannot", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, async () => {
  const payload = {
    name: "Apto 1", kind: "apartamento", code: "1", parentId: null,
    isCommonArea: false, order: 0, active: true, createdBy: "admin",
    createdAt: require("firebase/firestore").serverTimestamp(),
    updatedAt: require("firebase/firestore").serverTimestamp(),
  };
  const admin = env.authenticatedContext("admin").firestore();
  await assertSucceeds(admin.doc("communities/tenant-a/propertyNodes/apt-new").set(payload));
  const resident = env.authenticatedContext("resident").firestore();
  await assertFails(resident.doc("communities/tenant-a/propertyNodes/apt-no").set({...payload, createdBy: "resident"}));
});

test("resident reads only own financial documents", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, async () => {
  const db = env.authenticatedContext("resident").firestore();
  await assertSucceeds(db.doc("communities/tenant-a/charges/own").get());
  await assertFails(db.doc("communities/tenant-a/charges/other").get());
});

test("resident cannot enumerate other memberships", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, async () => {
  const db = env.authenticatedContext("resident").firestore();
  await assertSucceeds(db.doc("communities/tenant-a/memberships/resident").get());
  await assertFails(db.doc("communities/tenant-a/memberships/other").get());
});

test("approved payment cannot be edited or deleted", {skip: !process.env.FIRESTORE_EMULATOR_HOST}, async () => {
  const db = env.authenticatedContext("admin").firestore();
  const ref = db.doc("communities/tenant-a/payments/approved");
  await assertFails(ref.update({status: "rejected"}));
  await assertFails(ref.delete());
});
