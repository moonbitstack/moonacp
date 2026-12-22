// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub fn session_epoch_strictly_increasing(
  epoch : Int32,
) -> Int32 where {
  proof_require: epoch >= 0 && epoch < 2147483647,
  proof_ensure: res => res == epoch + 1 && res > epoch,
} {
  epoch + 1
}

///|
pub fn prompt_turn_requires_open_session(
  session_open : Bool,
  cancelled : Bool,
  has_prompt : Bool,
) -> Bool where {
  proof_require: !session_open || cancelled,
  proof_ensure: res => !res,
} {
  if !session_open || cancelled {
    false
  } else {
    has_prompt
  }
}

///|
pub fn permission_deny_overrides_allow(
  policy_denied : Bool,
  user_approved : Bool,
) -> Bool where {
  proof_require: policy_denied,
  proof_ensure: res => !res,
} {
  !policy_denied && user_approved
}

///|
pub fn jsonrpc_batch_bound(
  count : Int32,
  max_batch : Int32,
) -> Int32 where {
  proof_require: count > 0 &&
  max_batch >= 1 &&
  count <= max_batch &&
  max_batch <= 1024,
  proof_ensure: res => res >= 1 && res <= max_batch,
} {
  if count > max_batch {
    max_batch
  } else {
    count
  }
}

///|
pub fn cancel_idempotent_no_revive(
  finished : Bool,
  cancelled : Bool,
) -> Bool where {
  proof_require: finished || cancelled,
  proof_ensure: res => !res,
} {
  !(finished || cancelled)
}

///|
pub fn pending_reverse_rpc_drain_zero(
  open_calls : Int32,
  closed : Bool,
) -> Int32 where {
  proof_require: open_calls >= 0 && open_calls <= 10000 && closed,
  proof_ensure: res => res == 0,
} {
  if closed {
    0
  } else {
    open_calls
  }
}
