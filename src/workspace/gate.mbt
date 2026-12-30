// Declarative HITL permission gate (`DenyAlways > AskUser > AllowSession > AllowOnce`).

///|
/// Policy verdict returned by `PermissionGate`.
#derive(Eq)
pub(all) enum PolicyDecision {
  AllowOnce
  AllowSession
  AskUser
  DenyAlways
}

///|
pub extend PolicyDecision with Eq::{equal, not_equal}

///|
/// Numeric precedence rank implementing the lattice `DenyAlways > AskUser > AllowSession > AllowOnce`.
pub fn PolicyDecision::rank(self : PolicyDecision) -> Int32 {
  match self {
    AllowOnce => 1
    AllowSession => 2
    AskUser => 3
    DenyAlways => 4
  }
}

///|
/// Join (supremum) of two policy decisions: the stricter decision wins.
pub fn PolicyDecision::join(
  self : PolicyDecision,
  other : PolicyDecision,
) -> PolicyDecision {
  if other.rank() > self.rank() {
    other
  } else {
    self
  }
}

///|
/// A single declarative permission rule matching tool kind, path glob, or argv prefix.
pub(all) struct PermissionRule {
  kind : @moonacp.ToolKind?
  path_glob : String?
  command_prefix : String?
  decision : PolicyDecision
}

///|
/// Policy evaluation engine with session-scoped approval memory.
pub struct PermissionGate {
  rules : Array[PermissionRule]
  remembered : Map[String, PolicyDecision]
}

///|
pub fn PermissionGate::new(rules? : Array[PermissionRule]) -> PermissionGate {
  { rules: rules.unwrap_or([]), remembered: Map([]), }
}

///|
/// Adds a rule to the gate.
pub fn PermissionGate::add_rule(
  self : PermissionGate,
  rule : PermissionRule,
) -> Unit {
  self.rules.push(rule)
}

///|
/// Remembers a session-scoped decision for a key (e.g., command prefix or path).
pub fn PermissionGate::remember(
  self : PermissionGate,
  key : String,
  decision : PolicyDecision,
) -> Unit {
  match self.remembered.get(key) {
    Some(existing) => self.remembered[key] = existing.join(decision)
    None => self.remembered[key] = decision
  }
}

///|
/// Evaluates all matching rules using lattice join (`DenyAlways` always dominates).
pub fn PermissionGate::evaluate(
  self : PermissionGate,
  kind? : @moonacp.ToolKind,
  path? : String,
  command? : String,
) -> PolicyDecision {
  let mut matched = false
  let mut result = PolicyDecision::AllowOnce
  for rule in self.rules {
    if rule.kind is Some(want_kind) {
      guard kind is Some(got_kind) && got_kind == want_kind else { continue }
    }
    if rule.path_glob is Some(pattern) {
      guard path is Some(got_path) else { continue }
      let ok = @moonglob.glob_match(pattern, got_path) catch { _ => false }
      if !ok {
        continue
      }
    }
    if rule.command_prefix is Some(prefix) {
      guard command is Some(got_cmd) && got_cmd.has_prefix(prefix) else {
        continue
      }
    }
    if !matched {
      result = rule.decision
      matched = true
    } else {
      result = result.join(rule.decision)
    }
  }
  if command is Some(cmd) {
    if self.remembered.get(cmd) is Some(mem) {
      result = if matched { result.join(mem) } else { mem }
      matched = true
    }
  }
  if path is Some(p) {
    if self.remembered.get(p) is Some(mem) {
      result = if matched { result.join(mem) } else { mem }
      matched = true
    }
  }
  if matched {
    result
  } else {
    PolicyDecision::AskUser
  }
}
