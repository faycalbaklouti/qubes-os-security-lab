import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { install } from "./shims";

install();

const tree = process.argv[2];
const main = path.join(tree, "app", "src", "main");
const { DB } = await import(path.join(main, "database", "index.ts"));
const { PendingEventType } = await import(path.join(tree, "app", "src", "types.ts"));

let failures = 0;
function check(name: string, ok: boolean) {
  console.log(`${ok ? "PASS" : "FAIL"}: ${name}`);
  if (!ok) failures++;
}

// The schema of the tree stands in for the dbmate migrations. SQLite creates the
// shadow tables of the full text index itself.
const schema = fs
  .readFileSync(path.join(main, "database", "schema.sql"), "utf8")
  .split("\n")
  .filter((line) => !line.startsWith("CREATE TABLE IF NOT EXISTS 'search_index_"))
  .join("\n");

class HarnessDB extends DB {
  constructor(dir: string) {
    super({ encryptSourceMessage: async (text: string) => `encrypted:${text}` }, dir);
  }
  runMigrations() {
    (this as any).db.exec(schema);
  }
}

const dir = fs.mkdtempSync(path.join(os.tmpdir(), "reply-delete-"));
const db = new HarnessDB(dir) as any;

const source = {
  uuid: "source1",
  journalist_designation: "Foo Bar",
  is_starred: false,
  is_seen: false,
  has_attachment: false,
  last_updated: "",
  public_key: "",
  fingerprint: "",
};
const message = (uuid: string, count: number) => ({
  kind: "message",
  uuid,
  source: "source1",
  size: 50,
  is_read: false,
  seen_by: [],
  interaction_count: count,
});
const itemUuids = () =>
  db.getSourceWithItems("source1", { limit: "all" }).items.map((i: any) => i.uuid);

db.updateSources({ source1: source });
db.updateItems({ item1: message("item1", 1) });

// (a) A reply the journalist has written but that has not been synced yet
await db.addPendingReplySentEvent("reply text", "source1", 2);
const reply = itemUuids().find((uuid: string) => uuid !== "item1");
check("the unsynced reply is listed in the conversation", reply !== undefined);

let error = "";
let result: unknown = undefined;
try {
  result = db.addPendingItemEvent(reply, PendingEventType.ItemDeleted);
} catch (e) {
  error = String(e);
}
check(error === "" ? "deleting the unsynced reply does not fail" : `deleting the unsynced reply fails: ${error}`, error === "");
check("deleting the unsynced reply gives null", result === null);
check(
  "the deleted reply is no longer in the conversation",
  !itemUuids().includes(reply),
);
check(
  "no reply is left queued to be sent to the source",
  !db.getPendingEvents().some((e: any) => e.type === PendingEventType.ReplySent),
);
check("no pending event is left", db.getPendingEvents().length === 0);

// (b) A reply that is queued and also already in items, as in the datastore.test.ts
// case "pending ReplySent and then pending ItemDeleted should delete reply"
await db.addPendingReplySentEvent("second reply", "source1", 3);
const synced = itemUuids().find((uuid: string) => uuid !== "item1");
db.updateItems({ [synced]: { ...message(synced, 3), kind: "reply" } });
const eventId = db.addPendingItemEvent(synced, PendingEventType.ItemDeleted);
check("deleting a queued reply that is in items records an event", typeof eventId === "string");
check(
  "the deleted reply is hidden from the conversation",
  !itemUuids().includes(synced),
);
check(
  "the queued reply and the deletion are both pending",
  JSON.stringify(
    db
      .getPendingEvents()
      .map((e: any) => e.type)
      .sort(),
  ) === JSON.stringify([PendingEventType.ItemDeleted, PendingEventType.ReplySent].sort()),
);

// Deleting a synced item still records an event, and an unknown item still gives null
const event = db.addPendingItemEvent("item1", PendingEventType.ItemDeleted);
check("deleting a synced item records a pending event", typeof event === "string");
check("the synced item is no longer in the conversation", !itemUuids().includes("item1"));
check(
  "deleting an item that does not exist gives null",
  db.addPendingItemEvent("nonexistent", PendingEventType.ItemDeleted) === null,
);

db.close();
fs.rmSync(dir, { recursive: true, force: true });
if (failures > 0) {
  console.log(`${failures} check(s) failed`);
  process.exit(1);
}
console.log("all checks passed");
