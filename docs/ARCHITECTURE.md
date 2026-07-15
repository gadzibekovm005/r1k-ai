# Архитектура

```text
whisper_qt_gui.py            точка входа
whisper_app/
  qt_app.py                  создание QApplication и QML engine
  qt_controller.py           состояние UI и координация фоновых задач
  config.py                  пользовательские константы
  core/
    model_manager.py         жизненный цикл faster-whisper модели
    batch_processor.py       пакетная обработка
    live_recorder.py         запись и распознавание по горячей клавише
    exporters.py             TXT/SRT/VTT/JSON
  qml/
    Main.qml                 файловый режим и общая оболочка
    LivePage.qml             Live-режим
    components/              переиспользуемые элементы Black Glass
  utils/                     логирование и временные WAV-файлы
tests/                       unit- и QML wiring-тесты
```

UI работает в главном Qt-потоке. Долгие операции запускаются контроллером в фоновых потоках и возвращают состояние через Qt-сигналы. `ModelManager` сериализует замену модели и разделяется пакетным и Live-режимами; контроллер запрещает их одновременный запуск.

Модель импортируется лениво, поэтому открытие интерфейса не ждёт загрузки CTranslate2. CUDA определяется напрямую через `ctranslate2.get_cuda_device_count()`, без зависимости от PyTorch.
