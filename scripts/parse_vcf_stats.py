#!/usr/bin/env python3

import sys
import json
import re

def parse_vcf_stats(stats_file, output_file):
    stats = {
        'total_variants': 0,
        'snps': 0,
        'indels': 0,
        'mnps': 0,
        'others': 0,
        'multiallelic_sites': 0,
        'multiallelic_snp_sites': 0,
        'ts_tv_ratio': 0,
        'transitions': 0,
        'transversions': 0
    }

    with open(stats_file, 'r') as f:
        for line in f:
            line = line.strip()

            if line.startswith('SN') and 'number of records:' in line:
                match = re.search(r'number of records:\s+(\d+)', line)
                if match:
                    stats['total_variants'] = int(match.group(1))

            elif line.startswith('SN') and 'number of SNPs:' in line:
                match = re.search(r'number of SNPs:\s+(\d+)', line)
                if match:
                    stats['snps'] = int(match.group(1))

            elif line.startswith('SN') and 'number of indels:' in line:
                match = re.search(r'number of indels:\s+(\d+)', line)
                if match:
                    stats['indels'] = int(match.group(1))

            elif line.startswith('SN') and 'number of MNPs:' in line:
                match = re.search(r'number of MNPs:\s+(\d+)', line)
                if match:
                    stats['mnps'] = int(match.group(1))

            elif line.startswith('SN') and 'number of multiallelic sites:' in line:
                match = re.search(r'number of multiallelic sites:\s+(\d+)', line)
                if match:
                    stats['multiallelic_sites'] = int(match.group(1))

            elif line.startswith('SN') and 'number of multiallelic SNP sites:' in line:
                match = re.search(r'number of multiallelic SNP sites:\s+(\d+)', line)
                if match:
                    stats['multiallelic_snp_sites'] = int(match.group(1))

            elif 'transitions (Ts)' in line and line.startswith('TSTV'):
                parts = line.split('\t')
                if len(parts) >= 5:
                    stats['transitions'] = int(parts[2])

            elif 'transversions (Tv)' in line and line.startswith('TSTV'):
                parts = line.split('\t')
                if len(parts) >= 5:
                    stats['transversions'] = int(parts[2])

            elif 'ts/tv' in line and line.startswith('TSTV'):
                parts = line.split('\t')
                if len(parts) >= 5:
                    try:
                        stats['ts_tv_ratio'] = float(parts[4])
                    except ValueError:
                        pass

    with open(output_file, 'w') as f:
        json.dump(stats, f, indent=2)

    print(f"Variant Statistics Summary:")
    print(f"  Total variants: {stats['total_variants']:,}")
    print(f"  SNPs: {stats['snps']:,}")
    print(f"  INDELs: {stats['indels']:,}")
    print(f"  Transitions: {stats['transitions']:,}")
    print(f"  Transversions: {stats['transversions']:,}")
    print(f"  Ts/Tv ratio: {stats['ts_tv_ratio']:.3f}")
    print(f"\nResults saved to: {output_file}")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: parse_vcf_stats.py <variant_stats.txt> <output.json>")
        sys.exit(1)

    parse_vcf_stats(sys.argv[1], sys.argv[2])
