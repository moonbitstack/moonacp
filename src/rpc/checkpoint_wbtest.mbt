///|
test "CheckpointStore saves and rolls back to target turn" {
  let store = CheckpointStore::new()
  store.save(SessionCheckpoint::new("cp-1", "s-1", 1))
  store.save(SessionCheckpoint::new("cp-2", "s-1", 2))
  store.save(SessionCheckpoint::new("cp-3", "s-1", 3))
  assert_eq(store.len(), 3)
  let target = store.rollback_to("s-1", "cp-1")
  assert_true(target is Some(_))
  assert_eq(store.list("s-1").length(), 1)
  assert_true(store.get("cp-2") is None)
}
