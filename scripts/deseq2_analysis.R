#!/usr/bin/env Rscript
# Differential expression of small RNA clusters using DESeq2 counts exported from HOMER annotatePeaks.pl

library(tidyverse)
library(DESeq2)

# Paths
counts_file <- "analysis/counts/core_counts.txt"
output_dir <- "analysis/deseq2"
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# Read annotatePeaks output (tab-delimited). Comment lines starting with '#' are skipped.
counts_tbl <- readr::read_tsv(counts_file, comment = "#")

# HOMER annotatePeaks adds metadata columns up front; sample columns start after the annotation block.
annotation_cols <- c(
  "Chr", "Start", "End", "Strand", "PeakID", "Annotation", "Detailed Annotation",
  "Distance to TSS", "Nearest PromoterID", "Nearest Unigene", "Nearest Refseq", "Nearest Ensembl",
  "Gene Name", "Gene Type"
)

sample_cols <- setdiff(names(counts_tbl), annotation_cols)
if (length(sample_cols) == 0) {
  stop("No sample columns detected in counts file. Check annotatePeaks output.")
}

peak_metadata <- counts_tbl %>% select(any_of(annotation_cols))
count_matrix <- counts_tbl %>% select(all_of(sample_cols)) %>% as.data.frame()
row.names(count_matrix) <- counts_tbl$PeakID

# Define sample metadata corresponding to columns in count_matrix
coldata <- tibble(
  sample = sample_cols,
  group = c(rep("NC", 3), rep("met1", 2), rep("ddcc", 2))
) %>% column_to_rownames("sample")

stopifnot(all(rownames(coldata) == colnames(count_matrix)))

# Build DESeq2 dataset and run
dds <- DESeqDataSetFromMatrix(
  countData = round(count_matrix),
  colData = coldata,
  design = ~ group
)

dds <- DESeq(dds)

# Pairwise contrasts
contrasts <- list(
  met1_vs_NC = c("group", "met1", "NC"),
  ddcc_vs_NC = c("group", "ddcc", "NC")
)

for (name in names(contrasts)) {
  res <- results(dds, contrast = contrasts[[name]]) %>%
    lfcShrink(dds, contrast = contrasts[[name]], type = "apeglm") %>%
    as_tibble(rownames = "PeakID") %>%
    left_join(peak_metadata, by = "PeakID") %>%
    relocate(PeakID, padj, log2FoldChange, baseMean)

  readr::write_tsv(res, file.path(output_dir, paste0(name, "_results.tsv")))
}

# Variance stabilized counts for visualization
vsd <- vst(dds)
vsd_counts <- assay(vsd) %>% as.data.frame() %>% rownames_to_column("PeakID")
readr::write_tsv(vsd_counts, file.path(output_dir, "vst_counts.tsv"))

message("DESeq2 analysis complete. Results written to ", output_dir)
