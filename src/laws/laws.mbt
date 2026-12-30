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

///|
pub fn edit_tx_rollback_atomic(
  written : Int32,
  failed : Bool,
) -> Int32 where {
  proof_require: written >= 0 && written <= 256 && failed,
  proof_ensure: res => res == 0,
} {
  if failed {
    0
  } else {
    written
  }
}

///|
pub fn diff_hunk_monotonic_non_overlapping(
  first_start : Int32,
  first_len : Int32,
  second_start : Int32,
) -> Bool where {
  proof_require: first_start >= 1 &&
  first_len >= 0 &&
  first_start <= 100000 &&
  first_len <= 100000 &&
  second_start < first_start + first_len,
  proof_ensure: res => !res,
} {
  second_start >= first_start + first_len
}

///|
pub fn permission_gate_lattice_deny_top(
  a : Int32,
  b : Int32,
) -> Int32 where {
  proof_require: a >= 1 && a <= 4 && b >= 1 && b <= 4 && (a == 4 || b == 4),
  proof_ensure: res => res == 4,
} {
  if b > a {
    b
  } else {
    a
  }
}

///|
pub fn jail_relative_depth_non_negative(
  depth : Int32,
  is_parent : Bool,
) -> Int32 where {
  proof_require: depth >= 0 && depth <= 1000,
  proof_ensure: res => res >= 0,
} {
  if is_parent {
    if depth > 0 {
      depth - 1
    } else {
      0
    }
  } else {
    depth + 1
  }
}

///|
pub fn terminal_ring_buffer_bounded(
  stored : Int32,
  limit : Int32,
) -> Int32 where {
  proof_require: stored >= 0 && limit >= 1 && limit <= 1048576,
  proof_ensure: res => res >= 0 && res <= limit,
} {
  if stored > limit {
    limit
  } else {
    stored
  }
}

///|
pub fn knob_limits_merge_idempotent(
  value : Int32,
) -> Int32 where {
  proof_require: value >= 0 && value <= 1048576,
  proof_ensure: res => res == value,
} {
  value
}
