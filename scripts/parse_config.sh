#!/bin/bash

CONFIG_FILE=$1

if [ ! -f "$CONFIG_FILE" ]; then
    echo "Error: Configuration file $CONFIG_FILE not found"
    exit 1
fi

parse_yaml() {
    local prefix=$2
    local s='[[:space:]]*' w='[a-zA-Z0-9_]*' fs=$(echo @|tr @ '\034')
    sed -ne "s|^\($s\):|\1|" \
         -e "s|^\($s\)\($w\)$s:$s[\"']\(.*\)[\"']$s\$|\1$fs\2$fs\3|p" \
         -e "s|^\($s\)\($w\)$s:$s\(.*\)$s\$|\1$fs\2$fs\3|p" $1 |
    awk -F$fs '{
        indent = length($1)/2;
        vname[indent] = $2;
        for (i in vname) {if (i > indent) {delete vname[i]}}
        if (length($3) > 0) {
            vn=""; for (i=0; i<indent; i++) {vn=(vn)(vname[i])("_")}
            printf("%s%s=\"%s\"\n", "'$prefix'",vn, $2, $3);
        }
    }'
}

eval $(parse_yaml "$CONFIG_FILE")

export ANALYSIS_TYPE
export REFERENCE_GENOME
export REFERENCE_INDEX
export REFERENCE_DICT
export KNOWN_SITES_DBSNP
export KNOWN_SITES_INDELS
export KNOWN_SITES_1000G
export TARGET_BED
export TARGET_INTERVALS
export INPUT_DIR
export OUTPUT_DIR
export SAMPLE_NAME
export READ1
export READ2
export FASTQC_THREADS
export TRIMMOMATIC_LEADING
export TRIMMOMATIC_TRAILING
export TRIMMOMATIC_SLIDINGWINDOW
export TRIMMOMATIC_MINLEN
export BWA_THREADS
export PLATFORM
export LIBRARY
export GATK_MEMORY
export MIN_BASE_QUALITY
export MIN_MAPPING_QUALITY
export ANNOVAR_DB
export ANNOVAR_PROTOCOLS
export ANNOVAR_OPERATIONS
export MAX_THREADS
export MAX_MEMORY
