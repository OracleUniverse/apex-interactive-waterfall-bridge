# Interactive Waterfall & Bridge Chart (`XX_WATERFALL_PRO`)

Enterprise-grade **Oracle APEX Region Plug-in** for financial P&L bridges, CapEx/OpEx variance analysis, SaaS ARR movements, cash-flow reconciliations, and KPI bridges.

- **Live Demo:** [Interactive Waterfall & Bridge Chart Demo](https://g415fb1dbe9e5de-oracleuniverse.adb.ap-sydney-1.oraclecloudapps.com/ords/r/oracleverse/interactive-waterfall-bridge-chart/home)
- **APEX Compatibility:** Oracle APEX `21.2 – 26.2+`
- **Architecture:** 100% Vanilla ES6 Custom Element (`<xx-waterfall-chart>`), zero external JS libraries, strict CSP (`0` inline `style=""` attributes), Redwood Light & Dark theme support.

---

## Key Features

- **Deterministic Bridge Math & Subtotals:** `START`, `INCREASE`, `DECREASE`, `SUBTOTAL`, `TOTAL` (with automatic type inference), zero-crossing negative axis, target/budget reference line, and variance `%` contribution chips.
- **3 Polarity Modes:** `STANDARD`, `REDWOOD_MUTED`, and `INVERTED_COST` (savings = green, overruns = red).
- **4 Orientations & Native RTL:** `AUTO`, `VERTICAL`, upright `VERTICAL_RTL`, and `HORIZONTAL` with upright stage headers and auto-rotating category labels.
- **Interactive UX:** 60 FPS pointer-captured drag & drop (fenced between subtotals), 20-level undo/redo, APEX user preference + `localStorage` persistence, right-click context menu, native SVG micro-tooltips, and full keyboard/ARIA navigation.
- **Per-Segment Variance Filter:** Collapses small variances into `[Other]` per subtotal segment without breaking totals.
- **4 Export Formats:** 2× Retina PNG, standalone 1600×900 SVG, UTF-8 BOM CSV, and JSON.
- **Enterprise APEX Integration:** Supports SQL Query, Table/View, and REST Data Sources via `apex_exec`, 32KB-safe CLOB Data Islands, NLS-safe PL/SQL, 17 declarative Page Designer attributes, and 6 Dynamic Action events.

---

## Quick Installation

1. **Install the Server Package (Required First Step)**
   - Open **SQL Workshop → SQL Scripts** (or SQLcl) as your workspace parsing schema.
   - Upload and run [`1_install_server_package.sql`](1_install_server_package.sql).
   - Confirm `XX_WATERFALL_PKG` compiles with status `VALID`.

2. **Import the APEX Plug-in**
   - Navigate to **App Builder → Shared Components → Plug-ins → Import**.
   - Upload [`2_import_apex_plugin.sql`](2_import_apex_plugin.sql) *(exported from APEX 26.2.1)*.
   - **Using APEX 21.2 – 25.x?** Follow [`MANUAL_INSTALL_GUIDE.md`](MANUAL_INSTALL_GUIDE.md) to create the plug-in manually in Shared Components (~3 minutes) using `xx_waterfall.min.js` and `xx_waterfall.min.css`.

3. **SQL Data Source Contract**
   ```sql
   select step_label,   -- VARCHAR2: category label
          step_value,   -- NUMBER  : delta value (ignored for SUBTOTAL/TOTAL)
          step_type,    -- Optional: START | INCREASE | DECREASE | SUBTOTAL | TOTAL
          stage_group,  -- Optional: stage banner grouping
          step_color,   -- Optional: custom hex color override
          link_url,     -- Optional: drilldown URL (Ctrl+Click / Context Menu)
          step_id       -- Optional: stable unique row identifier
     from your_table
    order by seq_no
   ```

---

## 7-Day Free Evaluation & Commercial Licensing

- **Evaluation:** Leave **Attribute 13 (`License Key`)** blank for a **7-day full-featured evaluation** (all features unlocked, with an evaluation watermark).
- **Commercial Activation:** Contact **Mohammad Taisir** for license activation, custom quotes, or enterprise inquiries:
  - **Email:** `moh.alquraan@gmail.com`
  - **WhatsApp / Phone:** `+962 77 743 7216`
  - **LinkedIn:** [linkedin.com/in/mohdq](https://www.linkedin.com/in/mohdq/)

See [`LICENSE_TERMS.txt`](LICENSE_TERMS.txt) for full evaluation and commercial license terms.
