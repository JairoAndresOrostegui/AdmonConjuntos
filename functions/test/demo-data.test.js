const test = require("node:test");
const assert = require("node:assert/strict");
const {DEMO_ACCOUNTS, DEMO_COMMUNITY_ID, DEMO_PASSWORD, demoDocuments} = require("../demo-data");

const uids = Object.fromEntries(DEMO_ACCOUNTS.map((account) => [account.key, `uid-${account.key}`]));
const docs = demoDocuments(uids, "SERVER_TIMESTAMP");

test("demo credentials meet Firebase minimum and stay short", () => {
  assert.ok(DEMO_PASSWORD.length >= 6);
  assert.ok(DEMO_PASSWORD.length <= 12);
  assert.equal(new Set(DEMO_ACCOUNTS.map((a) => a.email)).size, DEMO_ACCOUNTS.length);
});

test("all tenant documents belong to the demo community", () => {
  const tenantDocs = docs.filter((item) => item.path.startsWith("communities/"));
  assert.ok(tenantDocs.length > 30);
  assert.ok(tenantDocs.every((item) => item.path.startsWith(`communities/${DEMO_COMMUNITY_ID}`)));
});

test("every account receives both membership projections", () => {
  for (const account of DEMO_ACCOUNTS) {
    const uid = uids[account.key];
    assert.ok(docs.some((item) => item.path === `users/${uid}/memberships/${DEMO_COMMUNITY_ID}`));
    assert.ok(docs.some((item) => item.path === `communities/${DEMO_COMMUNITY_ID}/memberships/${uid}`));
  }
});

test("financial demo is balanced and uses integer cents", () => {
  const entries = docs.filter((item) => item.path.includes("/ledgerEntries/"));
  const debit = entries.reduce((sum, item) => sum + item.data.debit, 0);
  const credit = entries.reduce((sum, item) => sum + item.data.credit, 0);
  assert.equal(debit, credit);
  assert.ok(docs.filter((item) => item.path.includes("/charges/")).every((item) => Number.isInteger(item.data.amount)));
});

test("property tree references existing parents and has no cycle", () => {
  const nodes = docs.filter((item) => item.path.includes("/propertyNodes/"));
  const byId = new Map(nodes.map((item) => [item.path.split("/").at(-1), item.data]));
  for (const [id, node] of byId) {
    if (node.parentId !== null) assert.ok(byId.has(node.parentId), `${id} has missing parent`);
    const seen = new Set([id]);
    let parent = node.parentId;
    while (parent !== null) {
      assert.ok(!seen.has(parent), `cycle at ${id}`);
      seen.add(parent);
      parent = byId.get(parent).parentId;
    }
  }
});
