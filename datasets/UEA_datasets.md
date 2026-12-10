# Восстановление датасетов

В этом проекте исходные данные и подготовленные массивы не хранятся в Git. В Git находятся скрипты загрузки и предобработки. Поэтому после клонирования `vkr` датасеты нужно скачать и подготовить заново.

Поддерживаемые наборы:

- `BasicMotions`
- `EthanolConcentration`
- `FaceDetection`
- `PEMS-SF`
- `UWaveGestureLibrary`

## 1. Подготовить окружение для работы с датасетами

Сначала клонируйте основной репозиторий с субмодулями и выполните установку окружений:

```bash
git clone --recurse-submodules https://github.com/VitalikCo/vkr.git
cd vkr
./setup.sh
```

`setup.sh` создаёт общее для скриптов загрузки и предобработки окружение:

```text
datasets/BasicMotions/.venv/
```

В нём устанавливаются `aeon` и `scikit-learn`. Отдельное окружение для каждого датасета не требуется: скрипты используют один и тот же набор библиотек.

Активируйте его:

```bash
source datasets/BasicMotions/.venv/bin/activate
```

Дальнейшие команды в этом документе выполняются из корня `vkr`, если не указано иное.

## 2. Скачать исходные данные

У каждого датасета есть собственный `download_data.py`. Скрипт использует `aeon.datasets.load_classification()` и сохраняет исходные файлы в `datasets/<Dataset>/data/`.

Например, для BasicMotions:

```bash
python datasets/BasicMotions/download_data.py
```

Для скачивания всех пяти датасетов:

```bash
for dataset in \
    BasicMotions \
    EthanolConcentration \
    FaceDetection \
    PEMS-SF \
    UWaveGestureLibrary
do
    echo "===== Downloading ${dataset} ====="
    python "datasets/${dataset}/download_data.py"
done
```

После загрузки для каждого набора ожидаются исходные файлы TRAIN и TEST в каталоге:

```text
datasets/<Dataset>/data/<Dataset>/
    <Dataset>_TRAIN.ts
    <Dataset>_TEST.ts
```

Если скрипт сообщает, что данные уже существуют, проверьте содержимое соответствующего каталога `data/`. Повторная загрузка не должна быть нужна, если исходные файлы уже на месте.

## 3. Подготовить данные для TS2Vec и TimesURL

TS2Vec и TimesURL используют общий подготовленный набор массивов. Для каждого датасета запустите:

```bash
python datasets/BasicMotions/prepare_data_for_ts2vec.py
```

Для всех пяти датасетов:

```bash
for dataset in \
    BasicMotions \
    EthanolConcentration \
    FaceDetection \
    PEMS-SF \
    UWaveGestureLibrary
do
    echo "===== Preparing ${dataset} for TS2Vec / TimesURL ====="
    python "datasets/${dataset}/prepare_data_for_ts2vec.py"
done
```

Результат сохраняется в:

```text
datasets/<Dataset>/data/ts2vec/
    X_train.npy
    y_train.npy
    X_test.npy
    y_test.npy
```

Предобработка, используемая в проекте:

- данные приводятся к формату `(объекты, временные точки, каналы)`, то есть `(N, T, C)`;
- `StandardScaler` обучается на обучающей выборке и затем применяется к train и test;
- данные сохраняются как `float32`;
- метки классов кодируются целыми числами и сохраняются как `int64`.

Для TimesURL используются те же массивы `data/ts2vec`. Дополнительные временные координаты и маски формируются загрузчиком TimesURL, поэтому отдельный `prepare_data_for_timesurl.py` не нужен.

### 3.1. Создать символические ссылки для TS2Vec

Загрузчик TS2Vec ищет данные в `ts2vec/datasets/<Dataset>_npy`. После предобработки создайте ссылки:

```bash
mkdir -p ts2vec/datasets

for dataset in \
    BasicMotions \
    EthanolConcentration \
    FaceDetection \
    PEMS-SF \
    UWaveGestureLibrary
do
    ln -sfn \
        "../../datasets/${dataset}/data/ts2vec" \
        "ts2vec/datasets/${dataset}_npy"
done
```

### 3.2. Создать символические ссылки для TimesURL

Загрузчик TimesURL в используемой конфигурации ожидает данные в `TimesURL/src/datasets/<Dataset>_npy`.

```bash
mkdir -p TimesURL/src/datasets

for dataset in \
    BasicMotions \
    EthanolConcentration \
    FaceDetection \
    PEMS-SF \
    UWaveGestureLibrary
do
    ln -sfn \
        "../../../datasets/${dataset}/data/ts2vec" \
        "TimesURL/src/datasets/${dataset}_npy"
done
```

Символические ссылки локальны и не заменяют сами данные. Они не должны приводить к добавлению NPY-файлов в Git. После создания ссылок проверьте `git status` внутри соответствующего субмодуля; если Git показывает ссылки как неотслеживаемые файлы, проверьте `.gitignore` этого субмодуля.

## 4. Подготовить данные для Mantis

Mantis использует другой формат входных данных, поэтому для него запускается отдельный скрипт:

```bash
python datasets/BasicMotions/prepare_data_for_mantis.py
```

Для всех пяти датасетов:

```bash
for dataset in \
    BasicMotions \
    EthanolConcentration \
    FaceDetection \
    PEMS-SF \
    UWaveGestureLibrary
do
    echo "===== Preparing ${dataset} for Mantis ====="
    python "datasets/${dataset}/prepare_data_for_mantis.py"
done
```

Результат сохраняется в:

```text
datasets/<Dataset>/data/mantis/
    X_train.npy
    y_train.npy
    X_test.npy
    y_test.npy
    class_labels.npy
```

Формат массивов Mantis – `(объекты, каналы, временные точки)`, то есть `(N, C, T)`. В отличие от подготовки для TS2Vec/TimesURL, в описанной реализации Mantis исходные значения повторно не стандартизируются: нормализация выполняется самой моделью. Файл `class_labels.npy` сохраняет соответствие целочисленных меток исходным названиям классов.

## 5. Подготовить данные для TimeDART

Для BasicMotions текущий сценарий TimeDART использует массивы, подготовленные на шаге 3 для TS2Vec/TimesURL. Затем скрипт в репозитории TimeDART раскладывает их в формат, который ожидает `Dataset_BasicMotions`:

```bash
cd TimeDART
conda activate timedart
python BasicMotions_train_val_test.py
```

Ожидаемые файлы:

```text
TimeDART/datasets/BasicMotions/
    train_d.npy
    train_l.npy
    test_d.npy
    test_l.npy
```

В текущей версии `BasicMotions_train_val_test.py` путь к общим данным записан через `Path.home() / "vkr/..."`. Если проект клонирован не в `~/vkr`, этот путь нужно сделать относительным к расположению скрипта. Например:

```python
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
TIME_DART_ROOT = Path(__file__).resolve().parent

src = PROJECT_ROOT / "datasets" / "BasicMotions" / "data" / "ts2vec"
dst = TIME_DART_ROOT / "datasets" / "BasicMotions"
dst.mkdir(parents=True, exist_ok=True)
```

После изменения скрипта его можно запускать из любой текущей директории.

Для других датасетов сначала проверьте, поддерживает ли их текущий загрузчик TimeDART и используйте соответствующий сценарий подготовки. Наличие NPY-массивов в `data/ts2vec` само по себе ещё не означает, что TimeDART автоматически распознает произвольное имя датасета.

## 6. Проверить, что данные подготовлены

Из корня `vkr`:

```bash
for dataset in \
    BasicMotions \
    EthanolConcentration \
    FaceDetection \
    PEMS-SF \
    UWaveGestureLibrary
do
    echo
    echo "===== ${dataset} ====="
    find "datasets/${dataset}/data" -maxdepth 2 -type f \
        \( -name '*.ts' -o -name '*.npy' \) -printf '%p\n' | sort
done
```

Проверить размеры массивов, формы и типы можно небольшим Python-скриптом:

```bash
python - <<'PY'
from pathlib import Path
import numpy as np

root = Path("datasets")
names = [
    "BasicMotions",
    "EthanolConcentration",
    "FaceDetection",
    "PEMS-SF",
    "UWaveGestureLibrary",
]

for name in names:
    print(f"\n{name}")

    for method in ("ts2vec", "mantis"):
        folder = root / name / "data" / method
        print(f"  {method}:")

        for filename in ("X_train.npy", "y_train.npy", "X_test.npy", "y_test.npy"):
            path = folder / filename
            if not path.exists():
                print(f"    MISSING: {path}")
                continue

            array = np.load(path, mmap_mode="r")
            print(f"    {filename}: shape={array.shape}, dtype={array.dtype}")
PY
```

## 7. Где хранятся данные и что публикуется на GitHub

После восстановления структура одного датасета выглядит так:

```text
datasets/
└── BasicMotions/
    ├── download_data.py
    ├── prepare_data_for_ts2vec.py
    ├── prepare_data_for_mantis.py
    └── data/                         # локальные данные, не Git
        ├── BasicMotions/
        │   ├── BasicMotions_TRAIN.ts
        │   └── BasicMotions_TEST.ts
        ├── ts2vec/
        │   ├── X_train.npy
        │   ├── y_train.npy
        │   ├── X_test.npy
        │   └── y_test.npy
        └── mantis/
            ├── X_train.npy
            ├── y_train.npy
            ├── X_test.npy
            ├── y_test.npy
            └── class_labels.npy
```

В Git хранятся Python-скрипты и этот файл инструкции. Скачанные `.ts` и сгенерированные `.npy` остаются локально и исключены правилами `.gitignore`.

## 8. Деактивация окружения

После скачивания и предобработки:

```bash
deactivate
```

При следующей работе с датасетами окружение можно активировать повторно:

```bash
source datasets/BasicMotions/.venv/bin/activate
```
