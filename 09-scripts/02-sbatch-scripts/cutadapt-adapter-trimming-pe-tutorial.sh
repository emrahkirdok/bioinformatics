#!/bin/bash

#SBATCH -J cutadapt-trimming-pe

#SBATCH -A egitimg21
#SBATCH -p barbun
#SBATCH -N 1
#SBATCH -n 1
#SBATCH -c 20
#SBATCH --time=01:00:00

#SBATCH -o logs/%x-%j-%N-%u.out
#SBATCH -e logs/%x-%j-%N-%u.err

mkdir -p results/processed

# containers
SINGULARITY_FASTQC=containers/fastqc_0.13.0.sif
SINGULARITY_CUTADAPT=containers/cutadapt_5.2.sif

# tool parameters
THREADS=10
QUALITY=20
MIN_LENGTH=10
ADAPTER=AGATCGGAAGAG

singularity run ${SINGULARITY_CUTADAPT} cutadapt -q ${QUALITY} --minimum-length ${MIN_LENGTH} --trim-n -Z -j ${THREADS} -a ${ADAPTER} -A ${ADAPTER} -o results/processed/SRR7405885_1.fastq.gz -p results/processed/SRR7405885_2.fastq.gz data/SRR7405885_1.fastq.gz data/SRR7405885_2.fastq.gz

mkdir -p results/fastqc-after-trimming

singularity run ${SINGULARITY_FASTQC} fastqc results/processed/SRR7405885_1.fastq.gz results/processed/SRR7405885_2.fastq.gz --thread 4 --nogroup --outdir results/fastqc-after-trimming

