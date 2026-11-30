from pathlib import Path
import numpy as np
from aeon.datasets import load_classification

# Путь к проекту EthanolConcentration
data_dir = Path(__file__).resolve().parent / "data"
output_dir = data_dir / "mantis"
output_dir.mkdir(parents=True, exist_ok=True)

# Загружаем отдельно train и test.
# Файлы .ts должны быть уже скачаны в data/EthanolConcentration/
X_train, y_train = load_classification(
    "EthanolConcentration",
    split="TRAIN",
    extract_path=str(data_dir),
)

X_test, y_test = load_classification(
    "EthanolConcentration",
    split="TEST",
    extract_path=str(data_dir),
)

# Данные не стандартизируем.

# Кодируем метки классов целыми числами
labels = np.unique(y_train)
label_transform = {label: i for i, label in enumerate(labels)}

if not set(np.unique(y_test)).issubset(set(labels)):
    raise ValueError("В тестовой выборке обнаружены неизвестные классы")

# Сохраняем соответствие индексов исходным названиям классов
np.save(output_dir / "class_labels.npy", labels)

y_train = np.array([label_transform[label] for label in y_train])
y_test = np.array([label_transform[label] for label in y_test])

# Сохраняем в исходном формате, который как раз подходит для Mantis: (N, C, T)
np.save(output_dir / "X_train.npy", X_train.astype(np.float32))
np.save(output_dir / "y_train.npy", y_train.astype(np.int64))
np.save(output_dir / "X_test.npy", X_test.astype(np.float32))
np.save(output_dir / "y_test.npy", y_test.astype(np.int64))

print("Train:", X_train.shape, y_train.shape)
print("Test:", X_test.shape, y_test.shape)
print("Saved to:", output_dir)