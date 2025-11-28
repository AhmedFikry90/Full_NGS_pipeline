#!/usr/bin/env python3

import sys
import json
import numpy as np

def analyze_coverage(depth_file, output_file):
    print(f"Reading depth file: {depth_file}")

    depths = []
    position_count = 0

    with open(depth_file, 'r') as f:
        for line in f:
            parts = line.strip().split('\t')
            if len(parts) >= 3:
                depth = int(parts[2])
                depths.append(depth)
                position_count += 1

            if position_count % 1000000 == 0:
                print(f"Processed {position_count:,} positions...")

    if not depths:
        print("Error: No coverage data found")
        sys.exit(1)

    depths_array = np.array(depths)

    stats = {
        'total_positions': len(depths),
        'mean_coverage': float(np.mean(depths_array)),
        'median_coverage': float(np.median(depths_array)),
        'min_coverage': int(np.min(depths_array)),
        'max_coverage': int(np.max(depths_array)),
        'std_coverage': float(np.std(depths_array)),
        'positions_0x': int(np.sum(depths_array == 0)),
        'positions_1x': int(np.sum(depths_array >= 1)),
        'positions_10x': int(np.sum(depths_array >= 10)),
        'positions_20x': int(np.sum(depths_array >= 20)),
        'positions_30x': int(np.sum(depths_array >= 30)),
        'positions_50x': int(np.sum(depths_array >= 50)),
        'positions_100x': int(np.sum(depths_array >= 100)),
        'percentile_25': float(np.percentile(depths_array, 25)),
        'percentile_75': float(np.percentile(depths_array, 75)),
        'percentile_90': float(np.percentile(depths_array, 90)),
        'percentile_95': float(np.percentile(depths_array, 95)),
        'percentile_99': float(np.percentile(depths_array, 99))
    }

    total = len(depths)
    stats['pct_1x'] = (stats['positions_1x'] / total) * 100
    stats['pct_10x'] = (stats['positions_10x'] / total) * 100
    stats['pct_20x'] = (stats['positions_20x'] / total) * 100
    stats['pct_30x'] = (stats['positions_30x'] / total) * 100
    stats['pct_50x'] = (stats['positions_50x'] / total) * 100
    stats['pct_100x'] = (stats['positions_100x'] / total) * 100

    with open(output_file, 'w') as f:
        json.dump(stats, f, indent=2)

    print(f"\nCoverage Summary:")
    print(f"  Total positions: {stats['total_positions']:,}")
    print(f"  Mean coverage: {stats['mean_coverage']:.2f}x")
    print(f"  Median coverage: {stats['median_coverage']:.2f}x")
    print(f"  Coverage >= 1x: {stats['pct_1x']:.2f}%")
    print(f"  Coverage >= 10x: {stats['pct_10x']:.2f}%")
    print(f"  Coverage >= 20x: {stats['pct_20x']:.2f}%")
    print(f"  Coverage >= 30x: {stats['pct_30x']:.2f}%")
    print(f"\nResults saved to: {output_file}")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: analyze_coverage.py <depth.txt> <output.json>")
        sys.exit(1)

    analyze_coverage(sys.argv[1], sys.argv[2])
