# Nextflow Training

Hands-on Nextflow and nf-core training published as a [MkDocs Material](https://squidfunk.github.io/mkdocs-material/) site on GitHub Pages.

The material is site-agnostic: it uses public test data from [nf-core/test-datasets](https://github.com/nf-core/test-datasets) and public institutional configuration profiles from [nf-core/configs](https://github.com/nf-core/configs).

## Build Locally

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
mkdocs serve
```

Open <http://127.0.0.1:8000> to preview the site. Run `mkdocs build --strict` to check for broken links.

## Publish to GitHub Pages

1. Push the repository to GitHub.
2. In **Settings > Pages**, set **Source** to **GitHub Actions**.
3. Pushes to `main` run `.github/workflows/deploy.yml`, which builds and deploys the site.

## Instructor Setup

*Engineering Production-Ready Nextflow Pipelines* begins from a completed `readmap` pipeline (the result of *Writing Bioinformatics Workflows in Nextflow*). That pipeline lives on the [`readmap` branch](https://github.com/Ethan-Hetrick/nextflow_training_full_course/tree/readmap) of this repository; participants fork the repository (including all branches) and clone that branch. The branch also contains the test data under `test-data/` (paired-end FASTQs in `test-data/viralmetagenome_full/` and the reference in `test-data/genomes/MN908947.3.fasta`, sourced from [nf-core/test-datasets](https://github.com/nf-core/test-datasets/tree/viralrecon)), so `test-data/` must not be listed in its `.gitignore`.

## Layout

```text
docs/                  Course pages and images
mkdocs.yml             Site configuration and navigation
requirements.txt       Python dependencies for the site build
.github/workflows/     GitHub Pages deployment
```
