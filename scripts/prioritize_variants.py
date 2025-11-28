#!/usr/bin/env python3

import sys
import csv

def calculate_priority_score(row):
    score = 0

    exonic_func = row.get('ExonicFunc.refGene', '.')
    if exonic_func == 'frameshift deletion' or exonic_func == 'frameshift insertion':
        score += 10
    elif exonic_func == 'stopgain' or exonic_func == 'stoploss':
        score += 9
    elif exonic_func == 'nonsynonymous SNV':
        score += 5

    clinsig = row.get('CLINSIG', '.')
    if 'pathogenic' in clinsig.lower() and 'conflicting' not in clinsig.lower():
        score += 10
    elif 'likely_pathogenic' in clinsig.lower():
        score += 8
    elif 'uncertain' in clinsig.lower():
        score += 3

    sift = row.get('SIFT_pred', '.')
    if sift == 'D':
        score += 3

    polyphen = row.get('Polyphen2_HDIV_pred', '.')
    if polyphen == 'D':
        score += 3
    elif polyphen == 'P':
        score += 2

    cadd = row.get('CADD_phred', '.')
    try:
        if cadd != '.' and float(cadd) >= 20:
            score += 5
        elif cadd != '.' and float(cadd) >= 15:
            score += 3
    except ValueError:
        pass

    af = row.get('gnomad30_genome_AF', '.')
    try:
        if af == '.':
            score += 5
        elif float(af) < 0.001:
            score += 4
        elif float(af) < 0.01:
            score += 2
    except ValueError:
        pass

    cosmic = row.get('cosmic70', '.')
    if cosmic not in ['.', '']:
        score += 5

    return score

def prioritize_variants(annovar_file, output_file):
    variants = []

    with open(annovar_file, 'r') as f:
        reader = csv.DictReader(f, delimiter='\t')

        for row in reader:
            score = calculate_priority_score(row)
            row['Priority_Score'] = score

            if score > 0:
                variants.append(row)

    variants.sort(key=lambda x: x['Priority_Score'], reverse=True)

    if not variants:
        print("No variants to prioritize")
        with open(output_file, 'w') as f:
            f.write("No variants with priority scores > 0\n")
        return

    with open(output_file, 'w', newline='') as f:
        if variants:
            fieldnames = list(variants[0].keys())
            writer = csv.DictWriter(f, fieldnames=fieldnames, delimiter='\t')
            writer.writeheader()
            writer.writerows(variants)

    print(f"Prioritized {len(variants)} variants")
    print(f"Top variant score: {variants[0]['Priority_Score']}")
    print(f"Results saved to: {output_file}")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: prioritize_variants.py <annovar_output.txt> <prioritized_variants.tsv>")
        sys.exit(1)

    prioritize_variants(sys.argv[1], sys.argv[2])
