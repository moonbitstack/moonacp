// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "wave8 laws enforce cancel idempotency and reverse RPC drain" {
  assert_false(cancel_idempotent_no_revive(true, false))
  assert_false(cancel_idempotent_no_revive(false, true))
  assert_true(cancel_idempotent_no_revive(false, false))
  assert_eq(pending_reverse_rpc_drain_zero(5, true), 0)
  assert_eq(pending_reverse_rpc_drain_zero(5, false), 5)
  assert_eq(session_epoch_strictly_increasing(3), 4)
}
