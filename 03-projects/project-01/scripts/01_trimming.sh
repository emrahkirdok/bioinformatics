#!/bin/bash

#SBATCH -J alignment

#SBATCH -p barbun
#SBATCH -N 1
#SBATCH -n 1
#SBATCH -c 20
#SBATCH --time=01:00:00

#SBATCH -o logs/%x-%j-%N-%u.out
#SBATCH -e logs/%x-%j-%N-%u.err

# stop if a command fails
set -euo pipefail

mkdir -p results/qc results/trimmed

# containers
SINGULARITY_FASTP=containers/fastp_0.23.4.sif

# quality control and trimming
for s in N1 N2 S1 S2; do
    singularity exec ${SINGULARITY_FASTP} fastp \
        -i data/reads/${s}_R1.fastq.gz -I data/reads/${s}_R2.fastq.gz \
        -o results/trimmed/${s}_R1.trim.fastq.gz -O results/trimmed/${s}_R2.trim.fastq.gz \
        --detect_adapter_for_pe --cut_tail --cut_mean_quality 20 --length_required 50 \
        --html results/qc/${s}.fastp.html --json results/qc/${s}.fastp.json \
        --thread 2 2> results/qc/${s}.fastp.log
done
