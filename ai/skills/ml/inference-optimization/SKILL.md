---
name: inference-optimization
description: Profile and optimize ML inference latency, throughput, or memory while preserving prediction quality and workload coverage.
---

# Optimize the serving path

Define the deployment workload and service objective. Pin model, runtime,
device, precision, input length distribution, batch size, concurrency, cache
state and output requirements. Specify allowed quality loss and memory limits.
Compare the same work, including failures, timeouts, and generated output length.

1. Establish a reproducible baseline on representative inputs. Distinguish
   cold startup, warm steady state, and end-to-end latency. For streaming,
   report time to first output and subsequent generation rate separately.
2. Profile a separate run. Break down queueing, loading, preprocessing, host
   transfers, model execution and postprocessing. Use synchronized device
   timing for asynchronous execution. Check for host or load-generator limits.
3. Change one measured bottleneck at a time. For example, try length buckets
   for padding waste, batching for underutilization, or lower precision for
   bandwidth pressure. Include conversion, compilation and cache costs where
   the workload pays them. Respect the approved hardware and compute budget.
4. Alternate matched runs after warmup. Report sample counts, variation,
   latency percentiles supported by the sample, throughput in useful units
   per second, peak memory and failure rate. Check numerical differences and
   task quality on representative and difficult examples.

Return a comparison with exact settings and a rollback path. Separate gains
from changes in hardware or workload. Flag tradeoffs such as a throughput
win that violates tail latency. Keep the baseline when correctness or the
quality threshold is unresolved.
