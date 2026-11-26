# HTF-realmohamareza — MetaTrader 5

MetaTrader 5 (MQL5) port of the TradingView Pine Script v5 indicator **"HTF-realmohamareza"**.

The indicator draws up to **six higher-timeframe (HTF) candle panels** to the right of the current price, so you can watch M5 / M15 / H1 / H4 / Daily / Weekly candles — including the candle that is still forming — while working on a lower timeframe chart.

> Original Pine Script by **realmohamareza**, licensed under the [Mozilla Public License 2.0](https://mozilla.org/MPL/2.0/).
> This MT5 port keeps the same behaviour, inputs and default values as the original.

**Download:** [Latest release](../../releases/latest) · [Direct .mq5 download (v1.0.0)](../../releases/download/v1.0.0/HTF-realmohamareza.mq5)

---

## Features

- 6 independent HTF panels, each with its own timeframe, candle count and OHLC-label switch
- Live forming HTF candle, updated on every tick
- OHLC price labels of the forming HTF candle (Open / Close / High / Low)
- Timeframe name labels (`5m`, `15m`, `1H`, `4H`, `1D`, `1W`) above the panels
- Fully configurable colors (body / border / wick) and layout (padding, candle gap, panel gap, candle width)

## Installation

1. Download `HTF-realmohamareza.mq5` from the [releases page](../../releases/latest).
2. In MetaTrader 5 open `File -> Open Data Folder -> MQL5 -> Indicators` and copy the file there.
3. Open MetaEditor (`F4` in MT5), open the file and press **Compile (F7)** — it compiles with 0 errors.
4. Back in MT5, refresh the Navigator (right-click -> Refresh) and drag the indicator onto a chart whose timeframe is **lower** than the HTFs you want to see.
5. Zoom out (or scroll right) — the panels start `30` bars to the right of the last candle. The indicator automatically enables *Chart Shift*; you can raise `Chart shift size, %` in the inputs for more room.

## Inputs (defaults = original Pine defaults)

| Input | Default | Description |
|---|---|---|
| HTF 1 Show / Timeframe / Candles | true / M5 / 96 | first panel |
| HTF 2 Show / Timeframe / Candles | true / M15 / 12 | second panel |
| HTF 3 Show / Timeframe / Candles | true / H1 / 12 | third panel |
| HTF 4 Show / Timeframe / Candles | true / H4 / 5 | fourth panel |
| HTF 5 Show / Timeframe / Candles | true / D1 / 2 | fifth panel |
| HTF 6 Show / Timeframe / Candles | true / W1 / 1 | sixth panel |
| Bullish body / border / wick | `#00ff08` / `#007c13` / black | colors of bullish candles |
| Bearish body / border / wick | `#f50000` / `#830000` / black | colors of bearish candles |
| Padding from current candles | 30 bars | distance between price and the first panel |
| Space between candles | 1 (1..4) | gap between candles inside a panel |
| Space between timeframes | 10 (1..10) | gap between panels |
| Candle width multiplier | 1 (1..4) | body width = 2 x value (bars) |
| Enable OHLC labels / color / size | true / black / Small | labels of the forming candle |
| HTF 1..6 OHLC labels | true / false ... | per-panel OHLC label switch |
| Show timeframe labels / color / size | true / black / Large | `5m`...`1W` captions above panels |
| Auto-enable chart shift | true | turns on the chart shift so panels are visible |
| Chart shift size, % | 0 (keep current) | optional right margin size (5..50) |

## Behaviour notes

- A panel is drawn only when **chart TF < HTF TF** and the HTF is an **exact multiple** of the chart TF (same rule as the Pine `Validtimeframe()` function). Example: on an H4 chart, by default only the Daily and Weekly panels appear; on an M1 chart all six appear.
- The right-most candle of each panel is the **currently forming HTF candle** and updates live; its OHLC labels sit at its right edge.
- The timeframe name labels are aligned at the global highest high of all panels (as in the original script).
- Default label and wick colors are black — the original palette targets **light chart backgrounds**. For dark themes change the label/wick colors in the inputs.
- Use **one instance per chart**: all drawings share the `HTFrz_` object prefix, a second instance would overwrite the first.
- MT5 rectangles cannot have separate fill and border colors, so each candle body is drawn as a filled rectangle plus an outline rectangle — visually identical to the Pine `box.new(..., border_color, bgcolor)`.

## Conversion map (Pine -> MQL5)

| Pine | MQL5 |
|---|---|
| `box.new` (candle body) | `OBJ_RECTANGLE` filled + `OBJ_RECTANGLE` outline |
| `line.new` (wicks) | vertical `OBJ_TREND` segments |
| `label.new` OHLC (`style_label_left`) | `OBJ_TEXT` with `ANCHOR_LEFT` |
| `label.new` TF name (`style_label_down`) | `OBJ_TEXT` with `ANCHOR_LOWER` |
| `time(htf)` + `ta.change` (new HTF bar) | `CopyRates(symbol, htf, 0, N)` including the forming bar |
| `bar_index + offset` positioning | `last bar time + offset * PeriodSeconds(chart TF)` |
| `barstate.islast` repositioning | full redraw on ticks / timer (`OnCalculate` + `OnTimer`) |
| `input.timeframe` / `input.int` / `input.color` | native MQL5 typed inputs with identical defaults |

## Repository layout

```
HTF-realmohamareza.mq5          the indicator (single file, ready to compile)
pine-source/                    original Pine Script v5 code (reference)
LICENSE                         Mozilla Public License 2.0
```

## License

Mozilla Public License 2.0 — see [LICENSE](LICENSE).

## فارسی (راهنمای کوتاه)

این پروژه تبدیل اندیکاتور تریدینگ‌ویو **HTF-realmohamareza** به **متاتریدر ۵** است.

1. فایل `HTF-realmohamareza.mq5` را از بخش Releases دانلود کنید.
2. آن را در پوشه `MQL5/Indicators` کپی کنید (از منوی File گزینه Open Data Folder).
3. در متاادیتور با `F7` کامپایلش کنید (بدون خطا).
4. روی چارتی با تایم‌فریم پایین‌تر اندیکاتور را اجرا کنید و برای دیدن پنل‌ها کمی زوم‌اوت کنید.
5. نکته: هر تایم‌فریم بالاتر باید مضرب دقیق تایم‌فریم چارت باشد و رنگ‌های پیش‌فرض برای پس‌زمینه روشن طراحی شده‌اند.
