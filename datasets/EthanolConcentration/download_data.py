# Основано на https://github.com/aeon-toolkit/aeon/blob/main/examples/datasets/data_loading.ipynb
# (раздел Loading directly from tsc.com)

from pathlib import Path
from aeon.datasets import load_classification

# Папка для хранения скачанных файлов
data_dir = Path(__file__).resolve().parent / "data"

# Скачиваем датасет EthanolConcentration из https://www.timeseriesclassification.com/dataset.php
X, y, meta_data = load_classification(
    name="EthanolConcentration",
    extract_path=str(data_dir),
    return_metadata=True,
)

print("Форма X:", X.shape)
print("Форма y:", y.shape)
print("Классы:", set(y))
print("Метаданные:", meta_data)
print("Файлы сохранены в:", data_dir / "EthanolConcentration")