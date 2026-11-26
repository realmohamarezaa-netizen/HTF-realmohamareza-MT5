//+------------------------------------------------------------------+
//|                                           HTF-realmohamareza.mq5 |
//|         Higher-Timeframe Candles Panel  -  MetaTrader 5 port     |
//|                                                                  |
//|  MetaTrader 5 conversion of the TradingView Pine Script v5       |
//|  indicator "HTF-realmohamareza" by realmohamareza.               |
//|  Behaviour, inputs and default values mirror the original.       |
//|                                                                  |
//|  This source code is subject to the terms of the Mozilla Public  |
//|  License 2.0 at https://mozilla.org/MPL/2.0/                     |
//+------------------------------------------------------------------+
#property copyright "Original Pine Script (c) realmohamareza - MPL 2.0"
#property link      "https://mozilla.org/MPL/2.0/"
#property version   "1.00"
#property description "Draws up to six higher-timeframe candle panels to the right of the current price."
#property description "Each panel shows the last N candles of the selected HTF (including the forming one),"
#property description "the OHLC labels of the forming HTF candle and a timeframe name above the panels."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

//+------------------------------------------------------------------+
//| Font size presets (value = font size in points)                  |
//| (replacement for the Pine size.* constants)                      |
//+------------------------------------------------------------------+
enum ENUM_HTF_LABEL_SIZE
  {
   HTF_SIZE_TINY   = 8,    // Tiny
   HTF_SIZE_SMALL  = 10,   // Small
   HTF_SIZE_NORMAL = 12,   // Normal
   HTF_SIZE_LARGE  = 16,   // Large
   HTF_SIZE_HUGE   = 22    // Huge
  };

//+------------------------------------------------------------------+
//| Inputs (defaults mirror the original Pine Script)                |
//+------------------------------------------------------------------+
input group "HTF 1"
input bool              InpHTF1Show    = true;        // Show HTF 1
input ENUM_TIMEFRAMES   InpHTF1TF      = PERIOD_M5;   // HTF 1 timeframe
input int               InpHTF1Count   = 96;          // HTF 1: number of candles

input group "HTF 2"
input bool              InpHTF2Show    = true;        // Show HTF 2
input ENUM_TIMEFRAMES   InpHTF2TF      = PERIOD_M15;  // HTF 2 timeframe
input int               InpHTF2Count   = 12;          // HTF 2: number of candles

input group "HTF 3"
input bool              InpHTF3Show    = true;        // Show HTF 3
input ENUM_TIMEFRAMES   InpHTF3TF      = PERIOD_H1;   // HTF 3 timeframe
input int               InpHTF3Count   = 12;          // HTF 3: number of candles

input group "HTF 4"
input bool              InpHTF4Show    = true;        // Show HTF 4
input ENUM_TIMEFRAMES   InpHTF4TF      = PERIOD_H4;   // HTF 4 timeframe
input int               InpHTF4Count   = 5;           // HTF 4: number of candles

input group "HTF 5"
input bool              InpHTF5Show    = true;        // Show HTF 5
input ENUM_TIMEFRAMES   InpHTF5TF      = PERIOD_D1;   // HTF 5 timeframe
input int               InpHTF5Count   = 2;           // HTF 5: number of candles

input group "HTF 6"
input bool              InpHTF6Show    = true;        // Show HTF 6
input ENUM_TIMEFRAMES   InpHTF6TF      = PERIOD_W1;   // HTF 6 timeframe
input int               InpHTF6Count   = 1;           // HTF 6: number of candles

input group "Colors"
input color InpBullBody   = C'0,255,8';     // Bullish body
input color InpBullBorder = C'0,124,19';    // Bullish border
input color InpBullWick   = C'0,0,0';       // Bullish wick
input color InpBearBody   = C'245,0,0';     // Bearish body
input color InpBearBorder = C'131,0,0';     // Bearish border
input color InpBearWick   = C'0,0,0';       // Bearish wick

input group "Layout"
input int  InpOffsetBars = 30;    // Padding from current candles (bars)
input int  InpCandleGap  = 1;     // Space between candles (1..4)
input int  InpGroupGap   = 10;    // Space between timeframes (1..10)
input int  InpWidthMult  = 1;     // Candle width multiplier (1..4), width = 2 x value

input group "OHLC labels (forming candle)"
input bool                InpLabelsShow = true;          // Enable OHLC labels
input color               InpLabelColor = clrBlack;      // OHLC label color
input ENUM_HTF_LABEL_SIZE InpLabelSize  = HTF_SIZE_SMALL; // OHLC label size
input bool                InpLbl1Show   = true;          // HTF 1: OHLC labels
input bool                InpLbl2Show   = false;         // HTF 2: OHLC labels
input bool                InpLbl3Show   = false;         // HTF 3: OHLC labels
input bool                InpLbl4Show   = false;         // HTF 4: OHLC labels
input bool                InpLbl5Show   = false;         // HTF 5: OHLC labels
input bool                InpLbl6Show   = false;         // HTF 6: OHLC labels

input group "Timeframe name labels"
input bool                InpTFLabelShow  = true;           // Show timeframe labels
input color               InpTFLabelColor = clrBlack;       // Timeframe label color
input ENUM_HTF_LABEL_SIZE InpTFLabelSize  = HTF_SIZE_LARGE; // Timeframe label size

input group "Misc"
input bool InpAutoChartShift = true;   // Auto-enable chart shift
input int  InpShiftSizePct   = 0;      // Chart shift size, percent (0 = keep current)

//+------------------------------------------------------------------+
//| Constants and global state                                       |
//+------------------------------------------------------------------+
#define OBJ_PREFIX "HTFrz_"

struct SGroupCfg
  {
   bool            show;     // panel enabled
   ENUM_TIMEFRAMES tf;       // higher timeframe
   int             count;    // number of candles to show
   bool            labels;   // show OHLC labels of forming candle
  };

SGroupCfg g_cfg[6];          // per-panel configuration
int       g_drawn[6];        // candles actually drawn per panel
double    g_top       = 0.0; // global highest high of all panels (for TF labels)
int       g_chart_sec = 0;   // chart timeframe seconds
int       g_width     = 2;   // candle body width in chart bars
int       g_gap       = 1;   // gap between candles in chart bars
int       g_group_gap = 10;  // gap between panels in chart bars
int       g_offset    = 30;  // padding from the current candles in chart bars

//+------------------------------------------------------------------+
//| Build a unique object name for a panel                           |
//+------------------------------------------------------------------+
string GName(const int grp, const string tag)
  {
   return(OBJ_PREFIX + IntegerToString(grp) + "_" + tag);
  }

//+------------------------------------------------------------------+
//| Is the panel visible on the current chart timeframe?             |
//| Pine: Validtimeframe() - chart TF < HTF TF and the HTF is an     |
//| exact multiple of the chart TF.                                  |
//+------------------------------------------------------------------+
bool GroupValid(const int idx)
  {
   if(!g_cfg[idx].show)
      return(false);
   const int tf_sec = PeriodSeconds(g_cfg[idx].tf);
   if(tf_sec <= 0)
      return(false);
   return(g_chart_sec < tf_sec && tf_sec % g_chart_sec == 0);
  }

//+------------------------------------------------------------------+
//| Horizontal start offset (in chart bars) of a panel               |
//| Pine: f_compute_htf_offset()                                     |
//+------------------------------------------------------------------+
int GroupOffset(const int idx)
  {
   int off = g_offset;
   for(int k = 0; k < idx; k++)
      if(GroupValid(k))
         off += g_cfg[k].count * (g_width + g_gap) + g_group_gap;
   return(off);
  }

//+------------------------------------------------------------------+
//| Short timeframe text                                             |
//| Pine: f_get_htf_text() -> "5m", "15m", "1H", "4H", "1D", "1W"    |
//+------------------------------------------------------------------+
string TFToText(const ENUM_TIMEFRAMES tf)
  {
   const int s = PeriodSeconds(tf);
   if(s < 60)
      return(IntegerToString(s) + "s");
   if(s / 60 < 60)
      return(IntegerToString(s / 60) + "m");
   if(s / 3600 < 24)
      return(IntegerToString(s / 3600) + "H");
   switch(tf)
     {
      case PERIOD_D1:  return("1D");
      case PERIOD_W1:  return("1W");
      case PERIOD_MN1: return("1M");
     }
   return(IntegerToString(s / 86400) + "D");
  }

//+------------------------------------------------------------------+
//| Delete every object that belongs to one panel                    |
//+------------------------------------------------------------------+
void DeleteGroupObjects(const int grp)
  {
   ObjectsDeleteAll(0, OBJ_PREFIX + IntegerToString(grp) + "_", -1, -1);
   g_drawn[grp - 1] = 0;
  }

//+------------------------------------------------------------------+
//| Create-or-update helpers (MT5 rectangles cannot have separate    |
//| fill and border colors, so the body is a filled rectangle plus   |
//| an outline rectangle - same look as Pine box.new)                |
//+------------------------------------------------------------------+
void UpdateRect(const string name, const datetime t1, const double p1,
                const datetime t2, const double p2, const color clr, const bool fill)
  {
   if(ObjectFind(0, name) < 0)
     {
      if(!ObjectCreate(0, name, OBJ_RECTANGLE, 0, t1, p1, t2, p2))
         return;
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, name, OBJPROP_BACK,       false);
      ObjectSetInteger(0, name, OBJPROP_WIDTH,      1);
     }
   else
     {
      ObjectMove(0, name, 0, t1, p1);
      ObjectMove(0, name, 1, t2, p2);
     }
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_FILL,  fill);
  }

void UpdateWick(const string name, const datetime t, const double p1,
                const double p2, const color clr)
  {
   if(ObjectFind(0, name) < 0)
     {
      if(!ObjectCreate(0, name, OBJ_TREND, 0, t, p1, t, p2))
         return;
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, name, OBJPROP_BACK,       false);
      ObjectSetInteger(0, name, OBJPROP_WIDTH,      1);
      ObjectSetInteger(0, name, OBJPROP_STYLE,      STYLE_SOLID);
      ObjectSetInteger(0, name, OBJPROP_RAY_LEFT,   false);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT,  false);
     }
   else
     {
      ObjectMove(0, name, 0, t, p1);
      ObjectMove(0, name, 1, t, p2);
     }
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
  }

void UpdateText(const string name, const datetime t, const double p,
                const string text, const color clr, const int font_size,
                const ENUM_ANCHOR_POINT anchor)
  {
   if(ObjectFind(0, name) < 0)
     {
      if(!ObjectCreate(0, name, OBJ_TEXT, 0, t, p))
         return;
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTED,   false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
      ObjectSetInteger(0, name, OBJPROP_BACK,       false);
      ObjectSetString(0,  name, OBJPROP_FONT, "Arial");
     }
   else
      ObjectMove(0, name, 0, t, p);
   ObjectSetString(0,  name, OBJPROP_TEXT,     text);
   ObjectSetInteger(0, name, OBJPROP_COLOR,    clr);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, font_size);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR,   anchor);
  }

//+------------------------------------------------------------------+
//| Redraw one higher-timeframe panel                                |
//| Pine: f_render_candles() + f_update_last() + f_reorder_candles() |
//+------------------------------------------------------------------+
void UpdateGroup(const int idx, const datetime last_bar)
  {
   const int    grp  = idx + 1;
   const string base = OBJ_PREFIX + IntegerToString(grp) + "_";

   if(!GroupValid(idx))
     {
      DeleteGroupObjects(grp);
      return;
     }

   //--- read the last N HTF candles, index 0 = forming candle
   MqlRates rates[];
   ArraySetAsSeries(rates, true);
   const int got = CopyRates(_Symbol, g_cfg[idx].tf, 0, g_cfg[idx].count, rates);
   if(got <= 0)
     {
      DeleteGroupObjects(grp);          // HTF history not ready yet - retry later
      return;
     }

   const int n   = MathMin(got, g_cfg[idx].count);
   const int off = GroupOffset(idx);

   //--- j = 0 -> oldest candle (closest to price), j = n-1 -> forming candle
   for(int j = 0; j < n; j++)
     {
      const int    s    = n - 1 - j;
      const double o    = rates[s].open;
      const double h    = rates[s].high;
      const double l    = rates[s].low;
      const double c    = rates[s].close;
      const bool   bull = (c > o);

      if(h > g_top)
         g_top = h;

      //--- bar offsets from the last chart bar (Pine: bar_index + t_buffer)
      const int      bar_off = off + (g_width + g_gap) * (j + 1);
      const datetime t_left  = (datetime)((long)last_bar + (long)bar_off * g_chart_sec);
      const datetime t_right = (datetime)((long)last_bar + (long)(bar_off + g_width) * g_chart_sec);
      const datetime t_mid   = (datetime)((long)last_bar + (long)(bar_off + g_width / 2) * g_chart_sec);

      const string slot   = IntegerToString(j);
      const color  c_body = bull ? InpBullBody   : InpBearBody;
      const color  c_bord = bull ? InpBullBorder : InpBearBorder;
      const color  c_wick = bull ? InpBullWick   : InpBearWick;
      const double p_top  = MathMax(o, c);
      const double p_bot  = MathMin(o, c);

      UpdateRect(base + "body_" + slot, t_left, p_top, t_right, p_bot, c_body, true);
      UpdateRect(base + "bord_" + slot, t_left, p_top, t_right, p_bot, c_bord, false);
      UpdateWick(base + "wu_" + slot,   t_mid, h,     p_top, c_wick);
      UpdateWick(base + "wd_" + slot,   t_mid, p_bot, l,     c_wick);
     }

   //--- remove stale objects if the panel shrank (e.g. history reload)
   for(int j = n; j < g_cfg[idx].count; j++)
     {
      const string slot = IntegerToString(j);
      ObjectDelete(0, base + "body_" + slot);
      ObjectDelete(0, base + "bord_" + slot);
      ObjectDelete(0, base + "wu_"   + slot);
      ObjectDelete(0, base + "wd_"   + slot);
     }

   g_drawn[idx] = n;

   //--- OHLC labels of the forming (right-most) candle - Pine: f_show_labels()
   if(InpLabelsShow && g_cfg[idx].labels)
     {
      const double   o       = rates[0].open;
      const double   h       = rates[0].high;
      const double   l       = rates[0].low;
      const double   c       = rates[0].close;
      const int      bar_off = off + (g_width + g_gap) * n + g_width;
      const datetime t_right = (datetime)((long)last_bar + (long)bar_off * g_chart_sec);
      const int      fs      = (int)InpLabelSize;

      UpdateText(base + "lb_o", t_right, o, DoubleToString(o, _Digits), InpLabelColor, fs, ANCHOR_LEFT);
      UpdateText(base + "lb_c", t_right, c, DoubleToString(c, _Digits), InpLabelColor, fs, ANCHOR_LEFT);
      UpdateText(base + "lb_h", t_right, h, DoubleToString(h, _Digits), InpLabelColor, fs, ANCHOR_LEFT);
      UpdateText(base + "lb_l", t_right, l, DoubleToString(l, _Digits), InpLabelColor, fs, ANCHOR_LEFT);
     }
   else
     {
      ObjectDelete(0, base + "lb_o");
      ObjectDelete(0, base + "lb_c");
      ObjectDelete(0, base + "lb_h");
      ObjectDelete(0, base + "lb_l");
     }
  }

//+------------------------------------------------------------------+
//| Full redraw of all panels and labels                             |
//+------------------------------------------------------------------+
void UpdateAll(const bool force = false)
  {
   //--- light throttling: on a new chart bar always redraw,
   //--- intrabar ticks are limited to ~10 updates per second
   static uint     last_ms  = 0;
   static datetime last_bar = 0;

   const datetime lb = iTime(_Symbol, _Period, 0);
   if(lb == 0)
      return;

   const uint now = GetTickCount();
   if(!force && lb == last_bar && (now - last_ms) < 100)
      return;
   last_ms  = now;
   last_bar = lb;

   g_top = 0.0;
   for(int i = 0; i < 6; i++)
     {
      g_drawn[i] = 0;
      UpdateGroup(i, lb);
     }

   //--- timeframe name labels above the panels, all at the global
   //--- highest high (Pine: f_compute_label_position)
   if(InpTFLabelShow && g_top > 0.0)
     {
      for(int i = 0; i < 6; i++)
        {
         if(!GroupValid(i) || g_drawn[i] <= 0)
            continue;
         const int grp     = i + 1;
         const int n       = g_drawn[i];
         const int bar_off = GroupOffset(i) + (n * (g_width + g_gap)) / 2 + (g_width + g_gap);
         const datetime t  = (datetime)((long)lb + (long)bar_off * g_chart_sec);
         UpdateText(GName(grp, "tf"), t, g_top, TFToText(g_cfg[i].tf),
                    InpTFLabelColor, (int)InpTFLabelSize, ANCHOR_LOWER);
        }
     }
   else
     {
      for(int i = 0; i < 6; i++)
         ObjectDelete(0, GName(i + 1, "tf"));
     }

   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| Expert initialization / indicator setup                          |
//+------------------------------------------------------------------+
int OnInit()
  {
   g_chart_sec = PeriodSeconds(_Period);
   if(g_chart_sec <= 0)
      g_chart_sec = 60;

   g_width     = MathMax(1, MathMin(4, InpWidthMult)) * 2;
   g_gap       = MathMax(1, MathMin(4, InpCandleGap));
   g_group_gap = MathMax(1, MathMin(10, InpGroupGap));
   g_offset    = MathMax(1, InpOffsetBars);

   g_cfg[0].show   = InpHTF1Show;
   g_cfg[0].tf     = InpHTF1TF;
   g_cfg[0].count  = MathMax(1, MathMin(500, InpHTF1Count));
   g_cfg[0].labels = InpLbl1Show;

   g_cfg[1].show   = InpHTF2Show;
   g_cfg[1].tf     = InpHTF2TF;
   g_cfg[1].count  = MathMax(1, MathMin(500, InpHTF2Count));
   g_cfg[1].labels = InpLbl2Show;

   g_cfg[2].show   = InpHTF3Show;
   g_cfg[2].tf     = InpHTF3TF;
   g_cfg[2].count  = MathMax(1, MathMin(500, InpHTF3Count));
   g_cfg[2].labels = InpLbl3Show;

   g_cfg[3].show   = InpHTF4Show;
   g_cfg[3].tf     = InpHTF4TF;
   g_cfg[3].count  = MathMax(1, MathMin(500, InpHTF4Count));
   g_cfg[3].labels = InpLbl4Show;

   g_cfg[4].show   = InpHTF5Show;
   g_cfg[4].tf     = InpHTF5TF;
   g_cfg[4].count  = MathMax(1, MathMin(500, InpHTF5Count));
   g_cfg[4].labels = InpLbl5Show;

   g_cfg[5].show   = InpHTF6Show;
   g_cfg[5].tf     = InpHTF6TF;
   g_cfg[5].count  = MathMax(1, MathMin(500, InpHTF6Count));
   g_cfg[5].labels = InpLbl6Show;

   ArrayInitialize(g_drawn, 0);
   g_top = 0.0;

   //--- single instance per chart: remove leftovers of a previous run
   ObjectsDeleteAll(0, OBJ_PREFIX, -1, -1);

   if(InpAutoChartShift)
     {
      ChartSetInteger(0, CHART_SHIFT, true);
      if(InpShiftSizePct > 0)
         ChartSetInteger(0, CHART_SHIFT_SIZE, MathMax(5, MathMin(50, InpShiftSizePct)));
     }

   IndicatorSetString(INDICATOR_SHORTNAME, "HTF-realmohamareza");
   EventSetTimer(2);

   //--- information about active panels for the current chart timeframe
   string active = "";
   for(int i = 0; i < 6; i++)
      if(GroupValid(i))
         active += (active == "" ? "" : ", ") + TFToText(g_cfg[i].tf);
   if(active == "")
      Print("HTF-realmohamareza: no valid higher timeframe for the ", EnumToString(_Period),
            " chart. All panels are hidden (HTF must be above and an exact multiple of the chart TF).");
   else
      Print("HTF-realmohamareza: active panels: ", active);

   UpdateAll(true);
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Deinitialization                                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   ObjectsDeleteAll(0, OBJ_PREFIX, -1, -1);
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| Tick handler                                                     |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
  {
   UpdateAll();
   return(rates_total);
  }

//+------------------------------------------------------------------+
//| Timer: keeps the panels alive when no ticks arrive               |
//| (HTF history loading, quiet markets, weekend)                    |
//+------------------------------------------------------------------+
void OnTimer()
  {
   UpdateAll();
  }
//+------------------------------------------------------------------+
