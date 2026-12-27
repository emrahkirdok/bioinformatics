# Setting up the system

This document shows how you set up the system for both prjects. First let's go to your scratch folder and create project dir:

Check if you have the Lectures folder

```bash
cd /arf/scratch/{USER}/Lectures
mkdir Project01
cd Project01
```

Now download the data:

```bash
wget https://github.com/emrahkirdok/bioinformatics/raw/refs/heads/main/03-projects/project-01/data.tar.gz
tar -xzf data.tar.gz
```

## Download the containers

Here are the containers for Project 1:

```bash
mkdir -p containers

singularity pull containers/fastp_0.23.4.sif   docker://quay.io/biocontainers/fastp:0.23.4--h125f33a_5
singularity pull containers/bwa_0.7.17.sif     docker://quay.io/biocontainers/bwa:0.7.17--he4a0461_11
singularity pull containers/samtools_1.19.sif  docker://quay.io/biocontainers/samtools:1.19--h50ea8bc_0
singularity pull containers/bcftools_1.19.sif  docker://quay.io/biocontainers/bcftools:1.19--h8b25389_1
singularity pull containers/seqkit_2.3.1.sif   docker://quay.io/biocontainers/seqkit:2.3.1--h9ee0642_0
```

Here are the containers for Project 2:

```bash
mkdir -p containers

singularity pull containers/seqkit_2.3.1.sif      docker://quay.io/biocontainers/seqkit:2.3.1--h9ee0642_0
singularity pull containers/prodigal_2.6.3.sif    docker://quay.io/biocontainers/prodigal:2.6.3--h577a1d6_11
singularity pull containers/hmmer_3.4.sif         docker://quay.io/biocontainers/hmmer:3.4--h503566f_3
singularity pull containers/mafft_7.505.sif       docker://quay.io/biocontainers/mafft:7.505--hec16e2b_0
singularity pull containers/trimal_1.5.0.sif      docker://quay.io/biocontainers/trimal:1.5.0--h9948957_2
singularity pull containers/fasttree_2.1.11.sif   docker://quay.io/biocontainers/fasttree:2.1.11--h7b50bb2_5
singularity pull containers/newick_utils_1.6.sif  docker://quay.io/biocontainers/newick_utils:1.6--hd747bf3_9
singularity pull containers/iqtree_2.3.6.sif      docker://quay.io/biocontainers/iqtree:2.3.6--h503566f_1
```

## Check the containers

You can check each container using these comands. Pick your tool for the respective projects:

```bash
singularity exec containers/fastp_0.23.4.sif fastp --version
singularity exec containers/bwa_0.7.17.sif bwa
singularity exec containers/samtools_1.19.sif samtools --version
singularity exec containers/bcftools_1.19.sif bcftools --version
singularity exec containers/seqkit_2.3.1.sif seqkit version
singularity exec containers/seqkit_2.3.1.sif seqkit version
singularity exec containers/prodigal_2.6.3.sif prodigal -v
singularity exec containers/hmmer_3.4.sif hmmsearch -h
singularity exec containers/mafft_7.505.sif mafft --version
singularity exec containers/trimal_1.5.0.sif trimal --version
singularity exec containers/fasttree_2.1.11.sif FastTree -help
singularity exec containers/newick_utils_1.6.sif nw_display -h
```

`bwa` has no version option. It prints its version in the help text.

## Use the containers

Write `singularity exec`, the container path, and then the command:

```bash
singularity exec containers/bwa_0.7.17.sif bwa index data/reference/CBF_locus.fa
```

In a pipe, do this for each tool:

```bash
singularity exec containers/bcftools_1.19.sif bcftools view -H results/vcf/raw.vcf.gz | wc -l
```

Commands such as `awk`, `sort`, `wc` and `zcat` are already on the system and do not need a container.
