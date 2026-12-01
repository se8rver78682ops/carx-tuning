"""Логика калькулятора без интерфейса — её можно проверять тестами."""

from decimal import Decimal, DivisionByZero, InvalidOperation, getcontext

getcontext().prec = 28

MAX_DIGITS = 16
ERROR = "Ошибка"
OPS = {"+": "+", "-": "−", "*": "×", "/": "÷"}


def format_number(value: Decimal) -> str:
    """Красиво выводит число: без лишних нулей, с запятой не больше MAX_DIGITS знаков."""
    if value == 0:
        return "0"
    rounded = Decimal(f"{value:.{MAX_DIGITS}g}")
    exponent = rounded.adjusted()
    if -7 < exponent < MAX_DIGITS:
        text = f"{rounded:f}"
        if "." in text:
            text = text.rstrip("0").rstrip(".")
    else:
        mantissa, exp = f"{rounded:.{MAX_DIGITS - 1}e}".split("e")
        if "." in mantissa:
            mantissa = mantissa.rstrip("0").rstrip(".")
        text = f"{mantissa}e{int(exp)}"
    return text.replace(".", ",")


class Calculator:
    """Обычный калькулятор: операции выполняются по очереди, как в стандартном калькуляторе Windows."""

    def __init__(self) -> None:
        self.clear()

    # ---------- состояние ----------
    def clear(self) -> None:
        self.entry = "0"            # что набрано сейчас (через точку)
        self.accumulator = None     # результат предыдущих действий
        self.pending_op = None      # операция, которая ждёт второе число
        self.start_new_entry = True
        self.operand_entered = False  # введено ли второе число после операции
        self.last_op = None         # для повторного «=»
        self.last_operand = None
        self.history = ""
        self.error = False

    def clear_entry(self) -> None:
        if self.error:
            self.clear()
            return
        self.entry = "0"
        self.start_new_entry = True
        self.operand_entered = True

    @property
    def display(self) -> str:
        if self.error:
            return ERROR
        if self.entry in ("-0",):
            return "-0"
        sign = "-" if self.entry.startswith("-") else ""
        body = self.entry.lstrip("-")
        if body.endswith(".") or ("." in body and body.endswith("0")):
            return sign + body.replace(".", ",")   # пока набираем — показываем как есть
        return format_number(Decimal(self.entry))

    # ---------- ввод ----------
    def _ready_for_input(self) -> None:
        if self.error:
            self.clear()
        if self.start_new_entry:
            self.entry = "0"
            self.start_new_entry = False
            self.operand_entered = True
            if self.pending_op is None:
                self.history = ""

    def input_digit(self, digit: str) -> None:
        self._ready_for_input()
        sign = "-" if self.entry.startswith("-") else ""
        body = self.entry.lstrip("-")
        if sum(ch.isdigit() for ch in body) >= MAX_DIGITS:
            return
        body = digit if body == "0" else body + digit
        self.entry = sign + body

    def input_point(self) -> None:
        self._ready_for_input()
        if "." not in self.entry:
            self.entry += "."

    def backspace(self) -> None:
        if self.error:
            self.clear()
            return
        if self.start_new_entry:
            return
        self.entry = self.entry[:-1]
        if self.entry in ("", "-"):
            self.entry = "0"

    def negate(self) -> None:
        if self.error:
            return
        if self.entry.startswith("-"):
            self.entry = self.entry[1:]
        elif self.entry != "0":
            self.entry = "-" + self.entry
        self.operand_entered = True

    def percent(self) -> None:
        """50 + 10 % → 50 + 5;  50 × 10 % → 50 × 0,1."""
        if self.error:
            return
        value = Decimal(self.entry)
        if self.pending_op in ("+", "-") and self.accumulator is not None:
            value = self.accumulator * value / 100
        else:
            value = value / 100
        self._set_entry(value)
        self.start_new_entry = True
        self.operand_entered = True

    # ---------- вычисления ----------
    def _set_entry(self, value: Decimal) -> None:
        self.entry = format_number(value).replace(",", ".")

    def _apply(self, left: Decimal, op: str, right: Decimal) -> Decimal:
        if op == "+":
            return left + right
        if op == "-":
            return left - right
        if op == "*":
            return left * right
        if op == "/":
            if right == 0:
                raise DivisionByZero
            return left / right
        raise ValueError(op)

    def _fail(self) -> None:
        self.clear()
        self.error = True

    def set_operation(self, op: str) -> None:
        if self.error:
            return
        current = Decimal(self.entry)
        if self.pending_op is not None and self.operand_entered:
            try:
                current = self._apply(self.accumulator, self.pending_op, current)
            except (DivisionByZero, InvalidOperation):
                self._fail()
                return
            self._set_entry(current)
        self.accumulator = current
        self.pending_op = op
        self.start_new_entry = True
        self.operand_entered = False
        self.last_op = None
        self.history = f"{format_number(current)} {OPS[op]}"

    def equals(self) -> None:
        if self.error:
            return
        if self.pending_op is not None:
            left, op = self.accumulator, self.pending_op
            right = Decimal(self.entry) if self.operand_entered else self.accumulator
        elif self.last_op is not None:          # повторное «=» повторяет последнее действие
            left, op, right = Decimal(self.entry), self.last_op, self.last_operand
        else:
            self.history = f"{format_number(Decimal(self.entry))} ="
            self.start_new_entry = True
            return
        try:
            result = self._apply(left, op, right)
        except (DivisionByZero, InvalidOperation):
            self._fail()
            return
        self.history = f"{format_number(left)} {OPS[op]} {format_number(right)} ="
        self.last_op, self.last_operand = op, right
        self.accumulator = None
        self.pending_op = None
        self.operand_entered = False
        self._set_entry(result)
        self.start_new_entry = True
