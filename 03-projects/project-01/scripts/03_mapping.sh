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

mkdir -p results/bam

# containers
SINGULARITY_BWA=containers/bwa_0.7.17.sif
SINGULARITY_SAMTOOLS=containers/samtools_1.19.sif

for s in N1 N2 S1 S2; do
    # map the reads and sort the alignments
    singularity exec ${SINGULARITY_BWA} bwa mem -t 2 -R "@RG\tID:${s}\tSM:${s}\tPL:ILLUMINA" data/reference/CBF_locus.fa \
        results/trimmed/${s}_R1.trim.fastq.gz results/trimmed/${s}_R2.trim.fastq.gz \
        2> results/bam/${s}.bwa.log \
      | singularity exec ${SINGULARITY_SAMTOOLS} samtools sort -@ 2 -o results/bam/${s}.sorted.bam -

    # index the bam file and count the mapped reads
    singularity exec ${SINGULARITY_SAMTOOLS} samtools index results/bam/${s}.sorted.bam
    singularity exec ${SINGULARITY_SAMTOOLS} samtools flagstat results/bam/${s}.sorted.bam > results/bam/${s}.flagstat.txt
done
