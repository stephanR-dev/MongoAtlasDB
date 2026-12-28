// Executed using mongosh. This file never receives or prints credentials.
(() => {
  const name = process.env.MONGO_DEMO_DB;
  if (!name || !/^[a-z][a-z0-9_]{0,62}$/.test(name) ||
      ["admin", "local", "config"].includes(name)) {
    throw new Error("Missing or invalid application database name");
  }

  const target = db.getSiblingDB(name);
  if (target.runCommand({ ping: 1 }).ok !== 1) {
    throw new Error("Database ping failed");
  }

  const devices = target.getCollection("devices");
  const samples = [
    { _id: "demo-001", hostname: "web-01", role: "frontend", status: "online" },
    { _id: "demo-002", hostname: "api-01", role: "backend", status: "online" },
    { _id: "demo-003", hostname: "db-01", role: "database", status: "maintenance" }
  ];

  // Fixed document IDs and upserts make repeated initialization idempotent.
  for (const { _id, ...fields } of samples) {
    const result = devices.updateOne(
      { _id },
      { $set: fields },
      { upsert: true }
    );
    if (!result.acknowledged) {
      throw new Error("Sample write was not acknowledged");
    }
  }

  const count = devices.countDocuments({ _id: { $in: samples.map(d => d._id) } });
  if (count !== samples.length) {
    throw new Error("Unexpected number of sample records");
  }

  // Verify Create, Read, Update and Delete with an isolated, temporary record.
  const checks = target.getCollection("smoke_tests");
  const id = new ObjectId();
  let created = false;
  try {
    const insert = checks.insertOne({ _id: id, value: "created" });
    if (!insert.acknowledged) throw new Error("Create failed");
    created = true;

    if (checks.findOne({ _id: id })?.value !== "created") {
      throw new Error("Read failed");
    }

    const update = checks.updateOne({ _id: id }, { $set: { value: "updated" } });
    if (update.matchedCount !== 1 ||
        checks.findOne({ _id: id })?.value !== "updated") {
      throw new Error("Update failed");
    }

    if (checks.deleteOne({ _id: id }).deletedCount !== 1) {
      throw new Error("Delete failed");
    }
    created = false;
    if (checks.findOne({ _id: id }) !== null) {
      throw new Error("Deleted record still exists");
    }
  } finally {
    if (created) checks.deleteOne({ _id: id });
  }

  print("PASS: Atlas connectivity, sample upserts and CRUD smoke test");
  print("Sample documents: " + count);
})();
