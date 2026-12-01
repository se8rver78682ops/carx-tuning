# Калькулятор

Обычный калькулятор с окном на Python (tkinter). Сторонние библиотеки не нужны.

## Как запустить
```
cd calculator
python calculator.py
```

Сделать `.exe` (как для CarX Тюнинг):
```
pip install pyinstaller
pyinstaller --onefile --windowed --name calculator calculator.py
```

## Что умеет
- `+ − × ÷`, `=`, повторное `=` повторяет последнее действие (`2 + 3 = = =` → 11).
- `%`: `200 + 10 %` → 220, `50 × 10 %` → 5.
- `±`, `C` (сбросить всё), `CE` (стереть число), `⌫` (стереть цифру).
- Точный счёт без ошибок округления: `0,1 + 0,2 = 0,3`.
- Деление на ноль показывает «Ошибка».
- Клавиатура: цифры, `+ - * /`, `Enter` или `=`, `,` или `.`, `%`, `Backspace`, `Delete` (CE), `Esc` (C), `Ctrl+C` / `Ctrl+V`.

## Тесты
```
cd calculator
python -m unittest test_engine
```
