# NGS Data Analysis Pipeline

A comprehensive bioinformatics pipeline for analyzing Next-Generation Sequencing (NGS) data from genome, exome, and targeted gene sequencing projects. This pipeline covers the complete workflow from raw FASTQ files to annotated variants with clinical interpretation.

## Pipeline Overview

The pipeline consists of six main steps:

1. **Quality Control** - Initial assessment of raw sequencing data
2. **Trimming** - Adapter removal and quality filtering
3. **Alignment** - Mapping reads to the reference genome
4. **Post-Alignment QC** - Quality assessment of aligned data
5. **Variant Calling** - Identification of SNPs and INDELs
6. **Annotation** - Functional annotation and clinical interpretation

## Requirements

### Software Dependencies

- **FastQC** (v0.11.9+) - Quality control of raw sequencing data
- **MultiQC** (v1.12+) - Aggregation of QC reports
- **fastp** (v0.23.2+) - Read trimming and filtering
- **BWA** (v0.7.17+) - Read alignment
- **Samtools** (v1.15+) - SAM/BAM file manipulation
- **GATK** (v4.2.0+) - Variant calling and processing
- **Picard** (included in GATK) - BAM metrics collection
- **bcftools** (v1.15+) - VCF file manipulation
- **bedtools** (v2.30.0+) - Genomic intervals operations
- **Qualimap** (v2.2.1+) - BAM quality assessment
- **ANNOVAR** (2020-06-08+) - Variant annotation
- **SnpEff** (v5.1+) - Variant effect prediction
- **Python 3** (v3.8+) with numpy

### Reference Data

Required reference files (for hg38):

- Reference genome FASTA file
- Reference genome index (.fai)
- Reference genome dictionary (.dict)
- dbSNP VCF file
- Mills and 1000G gold standard indels VCF
- 1000G phase 1 SNPs VCF
- Target regions BED file (for exome/targeted sequencing)
- Target regions interval list (for exome/targeted sequencing)
- ANNOVAR databases (refGene, gnomAD, ClinVar, COSMIC, etc.)

## Installation

1. Clone or download this repository
2. Install all required software tools
3. Download reference genome and annotation databases
4. Update paths in `config.yaml`

## Configuration

Edit `config.yaml` to set:

- Analysis type (genome, exome, or targeted)
- Paths to reference genome and annotation databases
- Input/output directories
- Sample information
- Analysis parameters
- Computational resources

### Example Configuration

```yaml
ANALYSIS_TYPE: "exome"
REFERENCE_GENOME: "/path/to/reference/hg38.fa"
INPUT_DIR: "./raw_data"
OUTPUT_DIR: "./results"
SAMPLE_NAME: "sample001"
READ1: "sample001_R1.fastq.gz"
READ2: "sample001_R2.fastq.gz"
BWA_THREADS: 8
```

## Usage

### Running the Complete Pipeline

```bash
chmod +x ngs_pipeline.sh
chmod +x scripts/*.sh
chmod +x scripts/*.py

./ngs_pipeline.sh config.yaml
```

### Running Individual Steps

```bash
# Quality control only
./ngs_pipeline.sh config.yaml qc

# Trimming only
./ngs_pipeline.sh config.yaml trim

# Alignment only
./ngs_pipeline.sh config.yaml align

# Post-alignment QC
./ngs_pipeline.sh config.yaml post_qc

# Variant calling
./ngs_pipeline.sh config.yaml call

# Annotation
./ngs_pipeline.sh config.yaml annotate
```

## Output Structure

```
results/
├── qc/
│   ├── raw/                   # FastQC reports for raw reads
│   ├── trimmed/               # FastQC reports for trimmed reads
│   └── aligned/               # Post-alignment QC reports
├── trimmed/                   # Trimmed FASTQ files
├── aligned/                   # BAM files and alignment metrics
├── variants/                  # VCF files and variant statistics
├── annotations/               # Annotated variants
│   ├── *_annovar.hg38_multianno.txt    # ANNOVAR annotations
│   ├── *_snpEff.vcf.gz                 # SnpEff annotations
│   ├── *_clinical_variants.tsv         # Clinical variants
│   ├── *_prioritized_variants.tsv      # Prioritized variants
│   └── *_variant_report.html           # HTML report
└── logs/                      # Pipeline logs
```

## Key Output Files

- **Final BAM**: `aligned/{sample}_final.bam` - Aligned, deduplicated, and recalibrated reads
- **Final VCF**: `variants/{sample}_final_variants.vcf.gz` - All called variants
- **PASS VCF**: `variants/{sample}_pass_variants.vcf.gz` - Filtered high-quality variants
- **ANNOVAR Annotations**: `annotations/{sample}_annovar.hg38_multianno.txt` - Comprehensive annotations
- **Clinical Variants**: `annotations/{sample}_clinical_variants.tsv` - Clinically relevant variants
- **Prioritized Variants**: `annotations/{sample}_prioritized_variants.tsv` - Variants ranked by pathogenicity
- **HTML Report**: `annotations/{sample}_variant_report.html` - Visual summary of results
- **MultiQC Report**: `qc/aligned/final_multiqc_report.html` - Comprehensive QC report

## Pipeline Steps in Detail

### 1. Quality Control (01_quality_control.sh)

- Runs FastQC on raw FASTQ files
- Generates MultiQC report
- Computes basic sequencing statistics

### 2. Trimming (02_trimming.sh)

- Removes adapter sequences
- Trims low-quality bases
- Filters short reads
- Performs quality control on trimmed reads

### 3. Alignment (03_alignment.sh)

- Aligns reads to reference genome using BWA-MEM
- Converts SAM to BAM and sorts
- Marks duplicate reads
- Performs base quality score recalibration (BQSR)
- Generates alignment statistics

### 4. Post-Alignment QC (04_post_alignment_qc.sh)

- Runs Qualimap for BAM quality assessment
- Collects multiple alignment metrics
- Calculates insert size distribution
- Computes coverage statistics
- Generates comprehensive MultiQC report

### 5. Variant Calling (05_variant_calling.sh)

- Calls variants using GATK HaplotypeCaller
- Separates SNPs and INDELs
- Applies hard filters to variants
- Extracts PASS variants
- Computes variant statistics

### 6. Annotation (06_annotation.sh)

- Annotates variants with ANNOVAR (multiple databases)
- Annotates variants with SnpEff
- Adds dbSNP identifiers
- Filters for clinically relevant variants
- Prioritizes variants by pathogenicity
- Generates HTML and TSV reports

## Python Utilities

- `compute_fastq_stats.py` - Calculate FASTQ statistics
- `analyze_coverage.py` - Analyze coverage depth
- `parse_vcf_stats.py` - Parse VCF statistics
- `filter_clinical_variants.py` - Filter clinically relevant variants
- `prioritize_variants.py` - Prioritize variants by pathogenicity score
- `convert_annovar_to_json.py` - Convert ANNOVAR output to JSON
- `create_variant_report.py` - Generate HTML variant report
- `generate_report.py` - Generate final pipeline report

## Quality Metrics

The pipeline generates multiple quality metrics:

- Read quality scores
- GC content
- Sequence duplication levels
- Adapter content
- Mapping rates
- Coverage depth and breadth
- Insert size distribution
- Ts/Tv ratio
- Variant quality scores

## Variant Prioritization

Variants are prioritized based on:

- Functional impact (frameshift, stopgain, etc.)
- ClinVar pathogenicity classification
- SIFT and PolyPhen predictions
- CADD scores
- Allele frequency in gnomAD
- Presence in COSMIC database

## Troubleshooting

### Common Issues

1. **Out of memory errors**: Reduce `GATK_MEMORY` in config.yaml
2. **Missing reference files**: Verify all paths in config.yaml
3. **Permission denied**: Run `chmod +x` on all scripts
4. **Tool not found**: Ensure all tools are installed and in PATH

## Performance Considerations

- Typical runtime for 30x WES: 6-12 hours
- Typical runtime for 30x WGS: 24-48 hours
- RAM requirement: 16-32 GB
- Storage requirement: 100-500 GB (depending on coverage)

## Citation

If you use this pipeline, please cite the relevant tools:

- FastQC: Andrews S. (2010)
- BWA: Li H. and Durbin R. (2009)
- GATK: McKenna A. et al. (2010)
- ANNOVAR: Wang K. et al. (2010)
- SnpEff: Cingolani P. et al. (2012)

## License

This pipeline is provided as-is for research purposes.

## Contact
##Dr: Ahmed Fikry El-Sayed"
email: ahmedfikry.nrc@gmail.com

For questions or issues, please create an issue in the repository.
