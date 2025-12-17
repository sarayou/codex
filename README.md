# 24 nt smRNA analysis workflow

This repository provides a shell pipeline and an R script to process Arabidopsis thaliana (TAIR10) small RNA single-end datasets (control NC replicates, met1, and ddcc mutants):

1. Adapter trimming with **cutadapt**.
2. Alignment and clustering with **ShortStack** for 21–24 nt reads.
3. Control cluster merging into a `core.bed` using **HOMER**.
4. TagDirectory creation and peak quantification with **HOMER**.
5. Differential analysis with **DESeq2**.

## Files
- `scripts/smrna_pipeline.sh`: Orchestrates trimming, alignment, size-stratified clustering, TagDirectory creation, and HOMER peak quantification.
- `scripts/deseq2_analysis.R`: Consumes HOMER counts and produces DESeq2 contrasts (met1 vs NC, ddcc vs NC) plus variance-stabilized counts.

## Quick start
1. Edit `scripts/smrna_pipeline.sh` to set `RAW_DIR`, `ADAPTER`, `GENOME_FA`, and `SHORTSTACK_GENOME_INDEX`.
2. Place FASTQ files (`NC_1.fastq`, `NC_2.fastq`, `NC_3.fastq`, `met1_1.fastq`, `met1_2.fastq`, `ddcc_1.fastq`, `ddcc_2.fastq`) in `RAW_DIR`.
3. Run the pipeline:
   ```bash
   bash scripts/smrna_pipeline.sh
   ```
   (Uncomment `run_all` inside if you want the script to execute the full workflow when invoked.)
4. Perform DESeq2 analysis:
   ```bash
   Rscript scripts/deseq2_analysis.R
   ```

Outputs are written under `analysis/`, including core cluster BED files, TagDirectories, HOMER counts, and DESeq2 results.
