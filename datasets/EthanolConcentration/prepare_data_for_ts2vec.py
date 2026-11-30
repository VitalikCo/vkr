# В download_data.py мы скачали данные в формате .ts
# Но в TS2Vec загрузка данных для подачи в модель другая (см. https://github.com/zhihanyue/ts2vec/blob/main/datautils.py):
# В репозитории TS2Vec в datautils.py есть отдельные функции загрузки для разных форматов данных: 
# load_UCR() читает файлы .tsv, а load_UEA() читает файлы .arff (не .ts как у нас скачано). 
# Затем данные преобразуются в массивы NumPy, которые принимает модель. 

# Т.к. мы скачали данные в формате .ts, то просто вызвать datautils.load_UEA('EthanolConcentration') не получится: 
# эта функция ищет .arff-файлы в папке datasets/UEA/EthanolConcentration/.

# Решение: можно преобразовать данные один раз в формат .npy, который умеет читать обычный NumPy.


from pathlib import Path
import numpy as np
from aeon.datasets import load_classification
from sklearn.preprocessing import StandardScaler

data_dir = Path(__file__).resolve().parent / "data"
output_dir = data_dir / "ts2vec"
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

# aeon:   (объекты, каналы, временные точки)
# -> TS2Vec: (объекты, временные точки, каналы)
X_train = np.transpose(X_train, (0, 2, 1))
X_test = np.transpose(X_test, (0, 2, 1))

# Стандартизация как в TS2Vec load_UEA() (EthanolConcentration - это датасет из набора UEA)
# (https://github.com/zhihanyue/ts2vec/blob/b0088e14a99706c05451316dc6db8d3da9351163/datautils.py#L79)
scaler = StandardScaler()

scaler.fit(X_train.reshape(-1, X_train.shape[-1]))

X_train = scaler.transform(
    X_train.reshape(-1, X_train.shape[-1])
).reshape(X_train.shape)

X_test = scaler.transform(
    X_test.reshape(-1, X_test.shape[-1])
).reshape(X_test.shape)

X_train = X_train.astype(np.float32)
X_test = X_test.astype(np.float32)

# Кодирование меток как в TS2Vec load_UEA()
# преобразуем текстовые метки классов в целые числа
labels = np.unique(y_train)
label_transform = {label: i for i, label in enumerate(labels)}

# Сохраняем параметры стандартизации 
# (они пригодятся на инференсе моделей, когда поступят новые данные и к ним надо будет применить стандартизацию)
#np.savez(
#    output_dir / "scaler.npz",
#    mean=scaler.mean_,
#    scale=scaler.scale_
#)

# Сохраняем соответствие индексов исходным названиям классов
#np.save(output_dir / "class_labels.npy", labels)

y_train = np.array([label_transform[label] for label in y_train], dtype=np.int64)
y_test = np.array([label_transform[label] for label in y_test], dtype=np.int64)

# Сохранение
np.save(output_dir / "X_train.npy", X_train)
np.save(output_dir / "y_train.npy", y_train)
np.save(output_dir / "X_test.npy", X_test)
np.save(output_dir / "y_test.npy", y_test)

print("Train:", X_train.shape, y_train.shape)
print("Test: ", X_test.shape, y_test.shape)
print("Файлы сохранены в:", output_dir)