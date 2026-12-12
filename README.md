# 🌌 Valty Shell Calculator (Valty OS)

> **Professional-grade Scientific CLI Calculator & Physics Solver**
> Optimized for Science Students (Thanaweya Amma Curriculum)

---

## 🚀 Overview

Valty OS is not just a calculator; it's a high-performance terminal-based operating environment designed for high school and college science students. It combines a robust mathematical engine with a deep understanding of physics, chemistry, and engineering units.

<img width="461" height="245" alt="image" src="https://github.com/user-attachments/assets/33c87252-e5fc-43a1-b7d4-42f507e15031" />


## ✨ Key Features

### 🧮 Advanced Mathematical Engine
*   **Fluent Logic**: Supports implicit multiplication (e.g., `2pi`, `2(3+4)`, `2sin30`).
*   **Reliable Parsing**: Supports nested functions, scientific notation, degree/radian/gradian trig, and explicit domain and division-by-zero errors.
*   **High Precision**: Uses `awk` floating-point arithmetic and configurable display precision.
*   **Scientific Range**: Handles values from $10^{-100}$ to $10^{100}$ with automatic scientific notation switching.
*   **Fractional Powers**: Supports real fractional powers and roots, including odd roots of negative values (e.g., `27^(1/3)` and `(-8)^(1/3)`).

### 🔄 Professional Unit Converter
*   **SI Prefixes**: Support from **Femto** ($10^{-15}$) to **Tera** ($10^{12}$).
*   **Offset Logic**: Specialized engine for Temperature conversions (°C, °F, K, °R).
*   **10+ Categories**: Electricity, Mechanics, Pressure, Data Storage, Time, Area, and more.
*   **Smart "Ans"**: Use your last calculation result directly in the converter.

### ⚛️ Physics Curriculum Solver
*   **Chapters 1-8**: Dedicated solvers for DC Circuits, Magnetism, Induction, AC Circuits, and Modern Physics.
*   **Constants**: Hardcoded curriculum-accurate constants ($c, h, G, N_a, k_b, q_e$).
*   **Meters Solver**: Specialized logic for Ammeters, Voltmeters, and Ohmmeters (Rs, Rm, Rx).

### 📈 Equation & Ratio Solvers
*   **Polynomials**: Solve Linear and Quadratic equations instantly.
*   **Simultaneous**: 2 and 3 unknown variables using Cramer's Determinant method.
*   **Proportions**: Solve $a/b = c/d$ with the `?` unknown operator.
*   **Simplifier**: Reduce ratios like `0.5:1:1.5` to `1:2:3`.

## 🎮 Interface & Shortcuts

The system uses a cyberpunk-themed ASCII interface with dedicated navigation keys:

| Key | Action |
| :--- | :--- |
| `[m]` | **Manual**: Detailed system documentation |
| `[u]` | **Units**: Launch the Professional Converter |
| `[e]` | **Equations**: Open the Physics & Math Solver |
| `[s]` | **Settings**: Toggle precision, angle mode (DEG/RAD), and format |
| `[y]` | **History**: View last 10 calculations |
| `[q]` | **Shutdown**: Safely terminate the session |

## 🛠️ Installation & Usage

1.  **Requirements**: Bash 4.2 or newer, `awk`, and common utilities (`sed`, `tail`, `tr`, `sort`, `seq`, `clear`, `sleep`, `rm`, and `chmod`).
2.  **Run**:
    ```bash
    bash Calculator.sh
    ```
3.  **Run calculator regression tests**:
    ```bash
    bash tests/test_calculator.sh
    bash tests/test_equations.sh
    ```

The `[D]` setting selects normal, scientific `e`, or `* 10^` display while `[E]` controls precision. `[4]` selects fixed, scientific, or normal number formatting; `[A]` changes the decimal mark, `[B]` toggles digit grouping, and `[C]` switches result cards between boxed and compact layouts. Decimal marks and digit grouping apply to displayed results.

### Accessibility

The calculator runs in the terminal, so its text size is controlled by the terminal emulator rather than by the script. In Git Bash's mintty terminal, hold **Ctrl** and scroll up to enlarge the text; this applies across all calculator menus and screens. Use the terminal's zoom controls in other terminal applications.

## 🕵️ Easter Eggs
The system contains several hidden modes. Try typing these at the main prompt and they will appear

---

**Developed by**: Antigravity (AI Architect)  
**Idea Founder**: Itachi Sensei 17  
**Status**: ONLINE ●
