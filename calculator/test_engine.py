import unittest

from engine import ERROR, Calculator


def run(keys: str) -> str:
    """Нажимает кнопки по строке: цифры, + - * / = . % n(±) c(C) e(CE) b(⌫)."""
    calc = Calculator()
    actions = {"=": calc.equals, ".": calc.input_point, "%": calc.percent, "n": calc.negate,
               "c": calc.clear, "e": calc.clear_entry, "b": calc.backspace}
    for k in keys:
        if k.isdigit():
            calc.input_digit(k)
        elif k in "+-*/":
            calc.set_operation(k)
        else:
            actions[k]()
    return calc.display


class CalculatorTest(unittest.TestCase):
    def test_basic(self):
        self.assertEqual(run("2+3="), "5")
        self.assertEqual(run("9-12="), "-3")
        self.assertEqual(run("6*7="), "42")
        self.assertEqual(run("1/4="), "0,25")

    def test_decimals_are_exact(self):
        self.assertEqual(run(".1+.2="), "0,3")
        self.assertEqual(run("1/3="), "0,3333333333333333")

    def test_chain_left_to_right(self):
        self.assertEqual(run("2+3*4="), "20")
        self.assertEqual(run("2+3*"), "5")

    def test_repeat_equals(self):
        self.assertEqual(run("2+3==="), "11")

    def test_change_operator(self):
        self.assertEqual(run("8+-2="), "6")

    def test_percent(self):
        self.assertEqual(run("200+10%="), "220")
        self.assertEqual(run("50*10%="), "5")

    def test_divide_by_zero(self):
        self.assertEqual(run("5/0="), ERROR)
        self.assertEqual(run("5/0=7"), "7")

    def test_editing(self):
        self.assertEqual(run("123b"), "12")
        self.assertEqual(run("5n"), "-5")
        self.assertEqual(run("5+3e4="), "9")
        self.assertEqual(run("5+3c"), "0")
        self.assertEqual(run("5+e="), "5")
        self.assertEqual(run("1.50"), "1,50")

    def test_big_numbers(self):
        self.assertEqual(run("99999999*99999999*99999999="), "9,999999700000003e23")


if __name__ == "__main__":
    unittest.main()
