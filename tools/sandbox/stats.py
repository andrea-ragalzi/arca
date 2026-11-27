"""Summarize rendered VIS-01 frame logs with nearest-rank percentiles."""

import argparse
import csv
import math
from collections import defaultdict
from pathlib import Path
from statistics import mean


def nearest_rank(sorted_values: list[float], fraction: float) -> float:
	return sorted_values[math.ceil(len(sorted_values) * fraction) - 1]


def main() -> None:
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("frames", type=Path)
	parser.add_argument("summary", type=Path)
	args = parser.parse_args()
	intervals: dict[tuple[str, str], list[float]] = defaultdict(list)
	gpu_times: dict[tuple[str, str], list[float]] = defaultdict(list)
	with args.frames.open(newline="") as source:
		for row in csv.DictReader(source):
			key = row["variant"], row["stage"]
			intervals[key].append(int(row["interval_us"]) / 1000.0)
			gpu_ms = float(row["gpu_ms"])
			if gpu_ms > 0:
				gpu_times[key].append(gpu_ms)
	if not intervals:
		parser.error("input contains no frame samples")

	with args.summary.open("w", newline="") as target:
		writer = csv.writer(target)
		writer.writerow(["variant", "stage", "frames", "mean_fps", "p50_ms", "p95_ms",
			"p99_ms", "max_ms", "over_16_67", "gpu_p50_ms"])
		for key, values in sorted(intervals.items()):
			values.sort()
			gpu = sorted(gpu_times[key])
			writer.writerow([
				*key, len(values), round(1000.0 / mean(values), 2),
				*(round(nearest_rank(values, q), 3) for q in (0.5, 0.95, 0.99)),
				max(values), sum(value > 1000.0 / 60 for value in values),
				round(nearest_rank(gpu, 0.5), 3) if gpu else "",
			])


if __name__ == "__main__":
	main()
