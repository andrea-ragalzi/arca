#!/usr/bin/env python3
"""Summarize the station walkthrough's actual frame-post-draw intervals."""
import argparse
import collections
import csv
import math
from pathlib import Path


def durations_file(path):
    with path.open(newline="") as source:
        for row in csv.DictReader(source):
            yield row["run:stage"], int(row["interval_usec"])


def metrics(samples):
    ordered = sorted(samples)

    def ms(percentile):
        return f"{ordered[math.ceil(len(ordered) * percentile) - 1] / 1000:.3f}"

    return [len(samples), round(1_000_000 * len(samples) / sum(samples), 3),
            ms(.50), ms(.95), ms(.99), ms(1.0),
            sum(value > 8333.333 for value in samples),
            sum(value > 12500 for value in samples)]


def rows(source):
    stages = collections.defaultdict(list)
    whole_runs = collections.defaultdict(list)
    first_entries = collections.defaultdict(list)
    entry_elapsed = collections.defaultdict(int)
    for key, interval in durations_file(source):
        if interval <= 0:
            continue
        run, stage = key.split(":", 1)
        stages[key].append(interval)
        if stage != "T0":
            whole_runs[run].append(interval)
            if entry_elapsed[key] < 1_000_000:
                first_entries[key].append(interval)
            entry_elapsed[key] += interval
    for key, series in stages.items():
        run, stage = key.split(":", 1)
        yield [run, stage, *metrics(series)]
        if stage != "T0":
            yield [run, stage + " (first second)", *metrics(first_entries[key])]
    for run, series in whole_runs.items():
        yield [run, "route excluding T0", *metrics(series)]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("intervals", type=Path)
    parser.add_argument("summary", type=Path)
    arguments = parser.parse_args()
    with arguments.summary.open("w", newline="") as output:
        writer = csv.writer(output)
        writer.writerow(["run", "stage", "samples", "mean_fps", "p50_ms", "p95_ms", "p99_ms",
                         "max_ms", "frames_over_8_33ms", "frames_over_12_5ms"])
        writer.writerows(rows(arguments.intervals))
