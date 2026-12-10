# Development of Self-supervised Representations of Multivariate Time Series for Classification of Operating Modes of Technical Systems

Research project focused on adaptation of existing self-supervised learning methods and/or data processing strategies to obtain meaningful representations of multivariate time series from technical systems for subsequent classification of operating modes.

The project explores, reproduces, modifies, and compares several approaches to time series analysis using different datasets and experimental settings.

## Research Methods

The project includes the following methods:

| Method | Original Repository | Personal Fork |
|---|---|---|
| TS2Vec | [zhihanyue/ts2vec](https://github.com/zhihanyue/ts2vec) | [VitalikCo/ts2vec](https://github.com/VitalikCo/ts2vec) |
| TimesURL | [Alrash/TimesURL](https://github.com/Alrash/TimesURL) | [VitalikCo/TimesURL](https://github.com/VitalikCo/TimesURL) |
| TimeDART | [ustc-time-series/TimeDART](https://github.com/ustc-time-series/TimeDART) | [VitalikCo/TimeDART](https://github.com/VitalikCo/TimeDART) |
| Mantis | [vfeofanov/mantis](https://github.com/vfeofanov/mantis) | [VitalikCo/mantis](https://github.com/VitalikCo/mantis) |

The methods are included as Git submodules. Their original implementations and histories are maintained separately from this research repository.

Personal modifications are maintained in the corresponding forks, primarily in the `vkr-adaptations` branch.

## Repository Structure

```text
vkr/
│
├── datasets/
│   ├── BasicMotions/
│   ├── EthanolConcentration/
│   ├── FaceDetection/
│   ├── PEMS-SF/
│   └── UWaveGestureLibrary/
│
├── ts2vec/       # Git submodule
├── TimesURL/     # Git submodule
├── TimeDART/     # Git submodule
├── mantis/       # Git submodule
│
├── notebooks/    # Research notebooks (TO DO)
├── experiments/  # Experiment configurations and scripts (TO DO)
├── scripts/      # Utility and automation scripts (TO DO)
│
├── setup.sh      # Environment setup script
├── .gitmodules
├── .gitignore
└── README.md
```

The `datasets/` directory contains scripts for downloading and preprocessing datasets. Raw datasets and generated NumPy arrays are not stored in the main Git repository.

## Getting Started

### 1. Clone the repository

Clone the repository together with all its submodules:

```bash
git clone --recurse-submodules https://github.com/VitalikCo/vkr.git
cd vkr
```

If the repository was cloned without submodules, initialize them with:

```bash
git submodule update --init --recursive
```

### 2. Set Up Python Environments

The project uses separate Python environments for individual methods to avoid dependency conflicts between different implementations.

Environment setup is automated using the `setup.sh` script located in the project root.

First, make sure that `uv`, Conda, and Git are installed. On Ubuntu/WSL, a C compiler is also required for building some TS2Vec dependencies. It can be installed with:

```bash
sudo apt update
sudo apt install -y build-essential
```

Run the setup script:

```bash
chmod +x setup.sh
./setup.sh
```

The script creates and configures the following environments:

- **TS2Vec:** Python 3.8, managed by uv.
- **TimesURL:** Python 3.12, managed by uv.
- **TimeDART:** Python 3.11, managed by Conda.
- **Mantis:** Python 3.12, managed by uv using its `pyproject.toml` and `uv.lock`.
- **Dataset preparation:** Python 3.12 environment with `aeon` and `scikit-learn`.

Each environment is created independently inside its corresponding project directory, except for the TimeDART Conda environment.

The script does not create a root-level Python environment or download datasets.

### 3. Dataset Preparation

Dataset downloading and preprocessing scripts are located in `datasets/`.

The project currently includes the following datasets:

- BasicMotions
- EthanolConcentration
- FaceDetection
- PEMS-SF
- UWaveGestureLibrary

Each dataset has its own directory containing scripts for downloading the original data and preparing method-specific input files.

For detailed instructions on downloading and preprocessing the datasets, see [UEA_datasets.md](datasets/UEA_datasets.md).

The generated data is stored locally and excluded from the main repository.

## Experimental Reproducibility

The repository aims to maintain reproducible experimental configurations, dataset preprocessing procedures, model modifications, and evaluation results.

Each method is pinned to a specific Git commit through its submodule reference.

## Acknowledgements

This research builds upon the work of the original authors of TS2Vec, TimesURL, TimeDART, and Mantis.

Please refer to the corresponding original repositories and license files for details about each implementation.

## Author

VitalikCo