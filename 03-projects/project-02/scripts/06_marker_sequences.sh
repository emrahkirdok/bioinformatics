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

mkdir -p results/markers

# containers
SINGULARITY_SEQKIT=containers/seqkit_2.3.1.sif

# write one FASTA file per marker, and rename the sequences to the MAG id
for k in $(cat data/markers/marker_list.txt); do
    # create an empty file
    : > results/markers/$k.faa

    for m in $(cat results/mags_kept.txt); do
        # find the protein of this MAG for this marker
        p=$(awk -v m=$m -v k=$k '$1==m && $2==k {print $3}' results/best_hits.tsv)

        # skip the MAG if it does not have this marker
        if [ -n "$p" ]; then
            singularity exec ${SINGULARITY_SEQKIT} seqkit grep -p "$p" results/proteins/$m.faa \
              | singularity exec ${SINGULARITY_SEQKIT} seqkit replace -p '.+' -r "$m" \
              | sed 's/\*$//' >> results/markers/$k.faa
        fi
    done
done
