# Установка виртуальных окружений с зависимостями в submodules и поддиректориях

# Запуск скрипта:
# cd ~/vkr
# chmod +x setup.sh
# Проверим синтаксис:
# bash -n setup.sh
# Если ошибок нет, запускаем:
# ./setup.sh


#!/usr/bin/env bash
set -Eeuo pipefail

# Install the project-specific environments.
# No root-level Python environment is created.

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TIMEDART_ENV_NAME="timedart"

# ---------- helpers ----------
info() { printf '\n\033[1;34m[INFO]\033[0m %s\n' "$*"; }
warn() { printf '\n\033[1;33m[WARN]\033[0m %s\n' "$*" >&2; }
die()  { printf '\n\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

require_command() {
    command -v "$1" >/dev/null 2>&1 || die "Не найдена команда '$1'. $2"
}

check_submodules() {
    local missing=0
    for path in ts2vec/requirements.txt TimesURL/requirements.txt TimeDART/requirements.txt mantis/pyproject.toml mantis/uv.lock; do
        [[ -f "$ROOT_DIR/$path" ]] || missing=1
    done

    if (( missing )); then
        info "Не все submodules инициализированы. Выполняю git submodule update --init --recursive."
        git -C "$ROOT_DIR" submodule update --init --recursive
    fi

    for path in ts2vec/requirements.txt TimesURL/requirements.txt TimeDART/requirements.txt mantis/pyproject.toml mantis/uv.lock; do
        [[ -f "$ROOT_DIR/$path" ]] || die "После инициализации не найден файл: $path"
    done
}

ensure_uv_venv() {
    local env_dir="$1"
    local python_version="$2"
    local python_bin="$env_dir/bin/python"

    if [[ -x "$python_bin" ]]; then
        local actual_version
        actual_version="$("$python_bin" -c 'import platform; print(platform.python_version())')"
        if [[ "$actual_version" != "$python_version" ]]; then
            die "В $env_dir уже есть Python $actual_version, ожидался $python_version. Автоматически не удаляю существующее окружение. Если оно больше не нужно, удалите только эту папку и повторите setup.sh."
        fi
        info "Окружение уже существует: $env_dir (Python $actual_version)."
    else
        if [[ -e "$env_dir" ]]; then
            die "Путь $env_dir существует, но интерпретатор bin/python не найден. Проверьте папку вручную; скрипт не удаляет её автоматически."
        fi
        info "Создаю окружение $env_dir (Python $python_version)."
        uv venv --python "$python_version" "$env_dir"
    fi
}

install_requirements_uv() {
    local env_dir="$1"
    local requirements_file="$2"
    [[ -f "$requirements_file" ]] || die "Не найден файл зависимостей: $requirements_file"
    uv pip install --python "$env_dir/bin/python" -r "$requirements_file"
}

# ---------- preflight ----------
info "Корень проекта: $ROOT_DIR"

require_command uv "Установите uv: https://docs.astral.sh/uv/getting-started/installation/"
require_command git "Установите Git."

# In non-interactive Bash, Conda's shell function may not be initialized.
# Try common installation locations before requiring the conda command.
if ! command -v conda >/dev/null 2>&1; then
    for conda_init in \
        "$HOME/miniconda/etc/profile.d/conda.sh" \
        "$HOME/miniconda3/etc/profile.d/conda.sh" \
        "$HOME/anaconda3/etc/profile.d/conda.sh"; do
        if [[ -f "$conda_init" ]]; then
            # shellcheck disable=SC1090
            source "$conda_init"
            break
        fi
    done
fi
require_command conda "Для окружения TimeDART требуется Miniconda или Anaconda. Установите её и убедитесь, что conda доступна в PATH."

check_submodules

# TS2Vec's Bottleneck 1.3.2 may need to be built from source on this platform.
TS2VEC_ENV="$ROOT_DIR/ts2vec/.ts2vec-env"
if [[ ! -x "$TS2VEC_ENV/bin/python" ]] && ! command -v cc >/dev/null 2>&1; then
    die "Для сборки Bottleneck 1.3.2 нужен C-компилятор. Выполните: sudo apt update && sudo apt install -y build-essential, затем повторите setup.sh."
fi

# Install the exact Python runtimes used in the documented environments.
info "Устанавливаю управляемые uv версии Python 3.8.20 и 3.12.3 (если их ещё нет)."
uv python install 3.8.20 3.12.3

# ---------- dataset preparation environment ----------
info "Настраиваю общее окружение для скачивания и preprocessing датасетов."
DATA_ENV="$ROOT_DIR/datasets/BasicMotions/.venv"
ensure_uv_venv "$DATA_ENV" "3.12.3"
uv pip install --python "$DATA_ENV/bin/python" \
    "aeon==1.6.0" \
    "scikit-learn==1.9.1"

# ---------- TS2Vec ----------
info "Настраиваю TS2Vec."
ensure_uv_venv "$TS2VEC_ENV" "3.8.20"
install_requirements_uv "$TS2VEC_ENV" "$ROOT_DIR/ts2vec/requirements.txt"

# ---------- TimesURL ----------
info "Настраиваю TimesURL."
TIMESURL_ENV="$ROOT_DIR/TimesURL/.venv"
ensure_uv_venv "$TIMESURL_ENV" "3.12.3"
install_requirements_uv "$TIMESURL_ENV" "$ROOT_DIR/TimesURL/requirements.txt"

# ---------- TimeDART (Conda) ----------
info "Настраиваю TimeDART (Conda environment: $TIMEDART_ENV_NAME)."
if conda env list | awk -v name="$TIMEDART_ENV_NAME" '$1 == name { found = 1 } END { exit !found }'; then
    actual_version="$(conda run -n "$TIMEDART_ENV_NAME" python -c 'import platform; print(platform.python_version())' 2>/dev/null | tail -n 1)"
    if [[ "$actual_version" != "3.11.0" ]]; then
        die "Conda-окружение '$TIMEDART_ENV_NAME' уже существует с Python '$actual_version', ожидался 3.11.0. Скрипт не удаляет и не пересоздаёт существующие Conda-окружения."
    fi
    info "Conda-окружение '$TIMEDART_ENV_NAME' уже существует (Python $actual_version)."
else
    info "Создаю Conda-окружение '$TIMEDART_ENV_NAME' с Python 3.11.0 и pip."
    conda create -n "$TIMEDART_ENV_NAME" python=3.11.0 pip -y
fi

conda run --no-capture-output -n "$TIMEDART_ENV_NAME" \
    python -m pip install -r "$ROOT_DIR/TimeDART/requirements.txt"

# ---------- Mantis ----------
info "Настраиваю Mantis через pyproject.toml и uv.lock."
MANTIS_ENV="$ROOT_DIR/mantis/.venv"
ensure_uv_venv "$MANTIS_ENV" "3.12.3"
(
    cd "$ROOT_DIR/mantis"
    uv sync --locked
)

# VS Code's Jupyter kernel prompt in the documented setup asked for ipykernel and pip.
# Install them after uv sync; they are notebook tooling, not model runtime dependencies.
uv pip install --python "$MANTIS_ENV/bin/python" pip ipykernel

cat <<'EOF'

============================================================
Настройка окружений завершена.

Созданы/проверены окружения:
  datasets/BasicMotions/.venv  Python 3.12.3 (aeon, scikit-learn)
  ts2vec/.ts2vec-env          Python 3.8.20
  TimesURL/.venv               Python 3.12.3
  Conda: timedart              Python 3.11.0
  mantis/.venv                 Python 3.12.3 (uv sync)

Скрипт не создаёт корневое Python-окружение, не скачивает датасеты
и не создаёт ссылки на NPY-файлы. Загрузка, preprocessing и ссылки
для TS2Vec/TimesURL настраиваются отдельно после подготовки данных.

Для активации окружения вручную:
  source ts2vec/.ts2vec-env/bin/activate
  source TimesURL/.venv/bin/activate
  conda activate timedart
  source mantis/.venv/bin/activate
  source datasets/BasicMotions/.venv/bin/activate

============================================================

EOF
