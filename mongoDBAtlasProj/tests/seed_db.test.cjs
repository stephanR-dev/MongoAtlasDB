const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const script = fs.readFileSync(path.join(__dirname, "../seed_db.js"), "utf8");

function mockMongo({ failPing = false, failUpdate = false } = {}) {
  const collections = new Map();
  const messages = [];
  let nextId = 0;
  function getCollection(name) {
    if (!collections.has(name)) collections.set(name, new Map());
    const docs = collections.get(name);
    return {
      insertOne(record) {
        if (docs.has(record._id)) throw new Error("Duplicate ID");
        docs.set(record._id, { ...record });
        return { acknowledged: true };
      },
      updateOne(filter, update, options = {}) {
        if (failUpdate && name === "smoke_tests") throw new Error("Mock update failure");
        const old = docs.get(filter._id);
        if (!old && !options.upsert) return { matchedCount: 0, acknowledged: true };
        docs.set(filter._id, { ...(old || filter), ...update.$set });
        return { acknowledged: true, matchedCount: old ? 1 : 0 };
      },
      countDocuments(filter) {
        return filter._id.$in.filter(id => docs.has(id)).length;
      },
      findOne(filter) { return docs.get(filter._id) || null; },
      deleteOne(filter) { return { deletedCount: Number(docs.delete(filter._id)) }; }
    };
  }
  const context = {
    process: { env: { MONGO_DEMO_DB: "portfolio_demo" } },
    db: {
      getSiblingDB(name) {
        assert.equal(name, "portfolio_demo");
        return { runCommand: () => ({ ok: failPing ? 0 : 1 }), getCollection };
      }
    },
    ObjectId: function () { return "test-" + (++nextId); },
    print: message => messages.push(message)
  };
  return {
    collections,
    messages,
    context,
    run() { vm.runInNewContext(script, context); }
  };
}

test("initialization and CRUD pass; repeat run creates no duplicates", () => {
  const mongo = mockMongo();
  mongo.run();
  mongo.run();
  assert.equal(mongo.collections.get("devices").size, 3);
  assert.equal(mongo.collections.get("smoke_tests").size, 0);
  assert.equal(mongo.collections.get("devices").get("demo-001").hostname, "web-01");
  assert.equal(mongo.messages.filter(message => message.startsWith("PASS:")).length, 2);
});

test("connectivity failure stops before writes", () => {
  const mongo = mockMongo({ failPing: true });
  assert.throws(() => mongo.run(), /Database ping failed/);
  assert.equal(mongo.collections.size, 0);
});

test("failed CRUD check removes temporary document", () => {
  const mongo = mockMongo({ failUpdate: true });
  assert.throws(() => mongo.run(), /Mock update failure/);
  assert.equal(mongo.collections.get("smoke_tests").size, 0);
});

test("system database names are rejected", () => {
  const mongo = mockMongo();
  mongo.context.process.env.MONGO_DEMO_DB = "admin";
  assert.throws(() => mongo.run(), /Missing or invalid application database name/);
  assert.equal(mongo.collections.size, 0);
});
