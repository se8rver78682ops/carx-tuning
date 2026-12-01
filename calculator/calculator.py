"""Обычный калькулятор с окном (tkinter входит в стандартный Python для Windows)."""

import tkinter as tk

from engine import Calculator

BG = "#1f1f1f"
DISPLAY_FG = "#ffffff"
HISTORY_FG = "#9a9a9a"
COLORS = {
    "digit": ("#3b3b3b", "#4a4a4a"),
    "func": ("#2d2d2d", "#3a3a3a"),
    "op": ("#2d2d2d", "#3a3a3a"),
    "eq": ("#4c9be8", "#6aaff0"),
}

# (текст, действие, стиль)
LAYOUT = [
    [("%", "percent", "func"), ("CE", "ce", "func"), ("C", "clear", "func"), ("⌫", "back", "func")],
    [("7", "7", "digit"), ("8", "8", "digit"), ("9", "9", "digit"), ("÷", "/", "op")],
    [("4", "4", "digit"), ("5", "5", "digit"), ("6", "6", "digit"), ("×", "*", "op")],
    [("1", "1", "digit"), ("2", "2", "digit"), ("3", "3", "digit"), ("−", "-", "op")],
    [("±", "neg", "func"), ("0", "0", "digit"), (",", "point", "digit"), ("+", "+", "op")],
    [("=", "eq", "eq")],
]


class CalculatorApp:
    def __init__(self, root: tk.Tk) -> None:
        self.calc = Calculator()
        self.root = root
        root.title("Калькулятор")
        root.configure(bg=BG)
        root.minsize(300, 430)

        self.history_var = tk.StringVar()
        self.display_var = tk.StringVar()

        tk.Label(root, textvariable=self.history_var, anchor="e", bg=BG, fg=HISTORY_FG,
                 font=("Segoe UI", 12)).grid(row=0, column=0, columnspan=4, sticky="nsew", padx=12, pady=(12, 0))
        self.display = tk.Label(root, textvariable=self.display_var, anchor="e", bg=BG, fg=DISPLAY_FG,
                                font=("Segoe UI", 34, "bold"))
        self.display.grid(row=1, column=0, columnspan=4, sticky="nsew", padx=12, pady=(0, 8))

        for r, row in enumerate(LAYOUT, start=2):
            span = 4 // len(row)
            for c, (text, action, style) in enumerate(row):
                normal, hover = COLORS[style]
                btn = tk.Button(root, text=text, bg=normal, fg="white", activebackground=hover,
                                activeforeground="white", relief="flat", bd=0,
                                font=("Segoe UI", 18 if style != "func" else 15),
                                command=lambda a=action: self.press(a))
                btn.grid(row=r, column=c * span, columnspan=span, sticky="nsew", padx=2, pady=2)
                btn.bind("<Enter>", lambda e, b=btn, h=hover: b.configure(bg=h))
                btn.bind("<Leave>", lambda e, b=btn, n=normal: b.configure(bg=n))
            root.rowconfigure(r, weight=1)
        for c in range(4):
            root.columnconfigure(c, weight=1, uniform="col")

        root.bind("<Key>", self.on_key)
        root.bind("<Return>", lambda e: self.press("eq"))
        root.bind("<KP_Enter>", lambda e: self.press("eq"))
        root.bind("<BackSpace>", lambda e: self.press("back"))
        root.bind("<Escape>", lambda e: self.press("clear"))
        root.bind("<Delete>", lambda e: self.press("ce"))
        root.bind("<Control-c>", self.copy)
        root.bind("<Control-v>", self.paste)
        root.bind("<Configure>", lambda e: self.fit_display())
        self.refresh()

    def press(self, action: str) -> None:
        c = self.calc
        if action.isdigit():
            c.input_digit(action)
        else:
            {
                "point": c.input_point,
                "+": lambda: c.set_operation("+"),
                "-": lambda: c.set_operation("-"),
                "*": lambda: c.set_operation("*"),
                "/": lambda: c.set_operation("/"),
                "eq": c.equals,
                "clear": c.clear,
                "ce": c.clear_entry,
                "back": c.backspace,
                "neg": c.negate,
                "percent": c.percent,
            }[action]()
        self.refresh()

    def on_key(self, event: tk.Event) -> None:
        ch = event.char
        if ch.isdigit():
            self.press(ch)
        elif ch in "+-*/":
            self.press(ch)
        elif ch in ".,":
            self.press("point")
        elif ch == "=":
            self.press("eq")
        elif ch == "%":
            self.press("percent")

    def copy(self, _event=None) -> None:
        self.root.clipboard_clear()
        self.root.clipboard_append(self.calc.display.replace(",", "."))

    def paste(self, _event=None) -> None:
        try:
            text = self.root.clipboard_get().strip().replace(" ", "")
        except tk.TclError:
            return
        for ch in text:
            if ch.isdigit():
                self.calc.input_digit(ch)
            elif ch in ".,":
                self.calc.input_point()
        self.refresh()

    def refresh(self) -> None:
        self.history_var.set(self.calc.history)
        self.display_var.set(self.calc.display)
        self.fit_display()

    def fit_display(self) -> None:
        """Уменьшает шрифт, если длинное число не помещается."""
        text = self.display_var.get()
        width = max(self.root.winfo_width() - 30, 200)
        size = 34
        while size > 12 and len(text) * size * 0.62 > width:
            size -= 2
        self.display.configure(font=("Segoe UI", size, "bold"))


def main() -> None:
    root = tk.Tk()
    root.geometry("320x480")
    CalculatorApp(root)
    root.mainloop()


if __name__ == "__main__":
    main()
