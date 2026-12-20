// Explicit bucket bounds and clock-to-seconds conversion for duration histograms.

///|
/// The explicit bounds an OTLP histogram of seconds uses when nothing else is given: the SDK's own
/// defaults, five milliseconds to ten seconds, in seconds.
let second_bounds : Array[Double] = [
  0.005, 0.01, 0.025, 0.05, 0.075, 0.1, 0.25, 0.5, 0.75, 1.0, 2.5, 5.0, 7.5, 10.0,
]

///|
/// How long two readings of the clock are between them, in the seconds a duration is measured in.
fn seconds_between(started : Int64, ended : Int64) -> Double {
  let elapsed = if ended > started { ended - started } else { 0L }
  elapsed.to_double() / 1_000_000_000.0
}
