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

# containers
SINGULARITY_SEQKIT=containers/seqkit_2.3.1.sif

# put all alignments into one long table: marker  MAG  aligned_sequence
for k in $(cat data/markers/marker_list.txt); do
    singularity exec ${SINGULARITY_SEQKIT} seqkit fx2tab results/aln/$k.trim.faa | awk -v k=$k '{print k"\t"$1"\t"$2}'
done > results/aln/all_markers.tsv

# join the markers of each MAG, missing markers are filled with gaps
awk -F'\t' '
    NR==FNR { mags[++n]=$1; next }                       # 1st file: list of MAGs
    { seq[$1,$2]=$3; len[$1]=length($3)                  # 2nd file: the long table
      if (!($1 in seen)) { seen[$1]; order[++nk]=$1 } }
    END {
      for (i=1; i<=n; i++) {
        s=""
        for (j=1; j<=nk; j++) {
          k=order[j]
          if ((k,mags[i]) in seq) s = s seq[k,mags[i]]
          else { g=sprintf("%*s", len[k], ""); gsub(/ /,"-",g); s = s g }
        }
        print ">" mags[i] "\n" s
      }
    }' results/mags_kept.txt results/aln/all_markers.tsv > results/aln/concatenated.faa

singularity exec ${SINGULARITY_SEQKIT} seqkit stats results/aln/concatenated.faa
