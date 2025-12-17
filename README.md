# MongoDB-SERVER-44991-Bug

# MongoDB SERVER-44991 Reproduction + Profiling Artifacts

This repo contains scripts and profiling artifacts used to reproduce and analyze the MongoDB/WiredTiger performance regression reported in **SERVER-44991**.

**Issue:** MongoDB Jira – SERVER-44991  
https://jira.mongodb.org/browse/SERVER-44991

## What this repo includes

### Scripts
- **repro.sh**  
  Reproduces the workload from the Jira ticket (original repro adapted for my environment).  
  It:
  1) starts a fresh `mongod` instance,
  2) creates 5 collections and ~10 indexes per collection with long common key prefixes,
  3) bulk inserts data,
  4) runs parallel sparse updates to generate sustained eviction/reconciliation pressure.

- **perf / flamegraph helper scripts (if present)**  
  Scripts to capture `perf` samples for `mongod` during the update phase and generate flamegraphs.

### Profiling Artifacts
- **Flamegraphs (`*.svg`)**: generated from `perf script` output for fast vs. slow runs.
- **Perf data / screenshots**: `perf.data`, `perf report` / screenshots used to highlight hotspots.

## How to use (high-level)
1. Build or install the desired MongoDB version (e.g., 4.0.x and 4.2.x).
2. Run the repro workload using `repro.sh`.
3. Capture perf samples during the update phase and generate flamegraphs to identify the hotspot functions.

## Notes / Attribution
The reproduction workload is based on the reproduction program attached in the Jira ticket:
https://jira.mongodb.org/browse/SERVER-44991  
I modified paths/parameters to run consistently on my machine while keeping the core workload behavior unchanged.

## Output
The key outputs for analysis are the flamegraph SVGs and perf summaries, which highlight the CPU hotspots in WiredTiger’s eviction/reconciliation path for the slow run.
