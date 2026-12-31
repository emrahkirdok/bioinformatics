# Downloading data

So far we have downloaded only tutorial data. But for a practical study we need to download our data. This document focuses on downloading two main data types:

- Raw fastq reads from NCBI SRA
- Reference genomes from NCBI RefSeq

## Setting up the containers:

Let's move to our scratch folder and create a directory for our project. Don't forget, the folder that I am showing is just an example, you can download the data whereever you want, you just need to organize the folder system based on your preference:

```bash
cd /arf/scratch/${USER}/Lectures
mkdir Project_Arabidopsis
cd Project_Arabidopsis
```

Always check where you are:

```bash
pwd
```

Let's create our folders:

```bash
mkdir -p data/reference
mkdir -p data/reads
mkdir -p containers
```

Download containers:

```bash
singularity pull sra-tools.sif docker://quay.io/biocontainers/sra-tools:3.4.1--h4304569_1
singularity pull datasets.sif  docker://staphb/ncbi-datasets:18.22.1
```

Containers: `sra-tools` contains the `fastq-dump` and `fasterq-dump` tools to download raw sequencing reads from the NCBI SRA database.

`ncbi-datasesets` containers contains the tools to download the reference genomes of interest.

## Raw fastq reads

[NCBI Sequence Read Archive](https://www.ncbi.nlm.nih.gov/sra) contains raw sequence reads. Let's search for raw reads for *Arabidopsis thaliana*. The following paper contains 27 different *A. thaliana* genomes: [Igolkina et al 2025](https://www.nature.com/articles/s41588-025-02293-0).

Where to find the data? Generally these **Data Availabilitty Statements** where accessions for data is included. In this article we have several accessions included, so let's check only one: 

- PRJEB73474 (NCBI SRA Bioproject accession)
- ERP158243 (ENA Project Accession)

These two are essentially the same, they hold the same data bu in different sites: NCBI SRA is based in United States and ENA (European Nucleitide) based in Europe. But they have different ways to download the data. We will use NCBI SRA way:

Here I made a search in NCBI SRA database for the bioproject accession: PRJEB73474

[https://www.ncbi.nlm.nih.gov/sra/?term=PRJEB73474](https://www.ncbi.nlm.nih.gov/sra/?term=PRJEB73474)

This database generally have short read sequencing data, but this study also contains long reads (Oxford nanopore, PACBIO_SMRT). So you have to read the paper and find the right sequencing dataset. I just selected the smallest possible short read sequencing fastq dataset. These files can be huge, so check the sized before download:

[https://www.ncbi.nlm.nih.gov/sra/ERX14519442[accn]](https://www.ncbi.nlm.nih.gov/sra/ERX14519442[accn])

On this page Size column says 3.1 GB.

The SRA ID for this dataset is ERR15114753. This is the ID that we need to use to download the data.

Now it is time to download. This can be slow, so make sure that you have time to wait. Otherwise create a job script and submit as sbatch job:

```bash
singularity exec containers/sra-tools.sif fastq-dump --split-3 --gzip -O data/reads ERR15114753
```

Don't forget to adjust folder systems based on your preferences. Like I downloaded the containers in the `containers` directory. And also I created read folder `data/reads`. If you created different folders, just adjust them as you wish.

## Downloading reference genomes

To download reference sequences ypou can use [NCBI RefSeq](https://www.ncbi.nlm.nih.gov/refseq/) and [NCBI Genome](https://www.ncbi.nlm.nih.gov/datasets/genome/) databases. NCBI Genome is much more organized then RefSeq, but they both point to the same data anyways.

For example let's search Arabidopsis thaliana Col 0 reference genome, which is the most used one. When I searched Arabidopsis thaliana this is the search screen:

[https://www.ncbi.nlm.nih.gov/datasets/genome/?taxon=3702](https://www.ncbi.nlm.nih.gov/datasets/genome/?taxon=3702)

In this screen we need to find RefSeq accession first. This accession numbe is generally points to the most complete genome. If this column is empty, then use the GenBank version. For this one we have RefSeq version:

- GCF_000001735.4

Now let's use this ID and download the genome:

```bash
singularity exec containers/datasets.sif datasets download genome accession GCF_000001735.4 --include genome,gff3 --filename data/reference/tair10.zip

unzip -p data/reference/tair10.zip '*_genomic.fna' > data/reference/tair10.fna
unzip -p data/reference/tair10.zip '*genomic.gff'  > data/reference/tair10.gff
```

First command downloads everything to `data/reference/tair10.zip` file. We download both genome and gff3 annotation files. Then we extract the files using `unzip` tool.

With this comman we have both reference genome *fna* and annotation *gff*. So you can use all the codes in Project 01. 

I did not test these commands however they are straight forward and clear so I don't expect any errors. Try to replicate these commands with your data and feel free to reach me if you have questions or encountered any errors!