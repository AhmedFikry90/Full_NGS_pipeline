#!/usr/bin/env python3

import sys
import gzip
import json
from collections import defaultdict

def process_fastq(filename):
    stats = {
        'total_reads': 0,
        'total_bases': 0,
        'gc_count': 0,
        'quality_scores': [],
        'read_lengths': []
    }

    open_func = gzip.open if filename.endswith('.gz') else open

    with open_func(filename, 'rt') as f:
        line_count = 0
        sequence = ''
        quality = ''

        for line in f:
            line = line.strip()
            line_count += 1

            if line_count % 4 == 2:
                sequence = line
                stats['total_reads'] += 1
                stats['total_bases'] += len(sequence)
                stats['read_lengths'].append(len(sequence))
                stats['gc_count'] += sequence.count('G') + sequence.count('C')

            elif line_count % 4 == 0:
                quality = line
                quality_values = [ord(c) - 33 for c in quality]
                stats['quality_scores'].extend(quality_values)

    return stats

def combine_stats(r1_stats, r2_stats):
    combined = {
        'total_reads': r1_stats['total_reads'] + r2_stats['total_reads'],
        'total_bases': r1_stats['total_bases'] + r2_stats['total_bases'],
        'gc_content': ((r1_stats['gc_count'] + r2_stats['gc_count']) /
                      (r1_stats['total_bases'] + r2_stats['total_bases'])) * 100,
        'avg_read_length': ((r1_stats['total_bases'] + r2_stats['total_bases']) /
                           (r1_stats['total_reads'] + r2_stats['total_reads'])),
        'avg_quality': (sum(r1_stats['quality_scores'] + r2_stats['quality_scores']) /
                       len(r1_stats['quality_scores'] + r2_stats['quality_scores'])),
        'min_read_length': min(min(r1_stats['read_lengths']), min(r2_stats['read_lengths'])),
        'max_read_length': max(max(r1_stats['read_lengths']), max(r2_stats['read_lengths']))
    }

    return combined

def main():
    if len(sys.argv) != 4:
        print("Usage: compute_fastq_stats.py <read1.fastq.gz> <read2.fastq.gz> <output.json>")
        sys.exit(1)

    r1_file = sys.argv[1]
    r2_file = sys.argv[2]
    output_file = sys.argv[3]

    print(f"Processing {r1_file}...")
    r1_stats = process_fastq(r1_file)

    print(f"Processing {r2_file}...")
    r2_stats = process_fastq(r2_file)

    print("Combining statistics...")
    combined_stats = combine_stats(r1_stats, r2_stats)

    with open(output_file, 'w') as f:
        json.dump(combined_stats, f, indent=2)

    print(f"Statistics saved to {output_file}")
    print(f"Total reads: {combined_stats['total_reads']:,}")
    print(f"Total bases: {combined_stats['total_bases']:,}")
    print(f"GC content: {combined_stats['gc_content']:.2f}%")
    print(f"Average read length: {combined_stats['avg_read_length']:.1f}")
    print(f"Average quality score: {combined_stats['avg_quality']:.1f}")

if __name__ == '__main__':
    main()
