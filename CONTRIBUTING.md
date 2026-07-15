# Участие в разработке

Спасибо за желание помочь проекту.

1. Создайте отдельную ветку для изменения.
2. Не добавляйте в Git `.venv/`, `cache/`, записи, модели и результаты расшифровки.
3. Сохраняйте бизнес-логику в Python, а визуальное состояние — в QML.
4. Для исправления ошибки добавляйте воспроизводящий тест, когда это возможно.
5. Перед pull request выполните smoke-тест и весь набор unit-тестов.

```powershell
$env:QT_QPA_PLATFORM = "offscreen"
.venv\Scripts\python.exe whisper_qt_gui.py --smoke-test
.venv\Scripts\python.exe -m unittest discover -s tests -p "test_*.py" -v
.venv\Scripts\pyside6-qmllint.exe whisper_app\qml\Main.qml
```

В описании pull request укажите пользовательский эффект, способ проверки и изменения зависимостей. Большие бинарные файлы и модели не принимаются.
