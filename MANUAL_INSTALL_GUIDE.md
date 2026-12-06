# XX_WATERFALL_PRO — Manual Installation Guide (From Scratch)

Use this guide if you prefer creating the APEX Region Plug-in manually in **Shared Components** (e.g., strict DBA review or older APEX 21.2–25.x environments) instead of importing `2_import_apex_plugin.sql`.

---

## Step 1: Install the Wrapped Server Package
1. Open **SQL Workshop → SQL Scripts** (or SQLcl / SQL*Plus) as the workspace schema owner.
2. Upload and run `1_install_server_package.sql`.
3. Confirm `XX_WATERFALL_PKG` compiles with status `VALID`.

---

## Step 2: Create the Region Plug-in in APEX
Navigate to **App Builder → Shared Components → Plug-ins → Create → From Scratch**:

- **Name:** `Interactive Waterfall & Bridge Pro`
- **Internal Name:** `XX_WATERFALL_PRO`
- **Type:** `Region`
- **Render Procedure/Function Name:** `xx_waterfall_pkg.render`
- **AJAX Procedure/Function Name:** `xx_waterfall_pkg.ajax`
- **Standard Attributes (check all 3):**
  - `Source Location`
  - `Page Items to Submit`
  - `No Data Found Message`

---

## Step 3: Upload Static Plug-in Files
In the new plug-in's **Files** section, upload:
1. `xx_waterfall.min.js`
2. `xx_waterfall.min.css`

Then under **File URLs to Load**:
- **JavaScript:** `#PLUGIN_FILES#xx_waterfall.min.js`
- **CSS:** `#PLUGIN_FILES#xx_waterfall.min.css`

---

## Step 4: Add Custom Attributes (Component Scope)

| Seq | Static ID | Prompt | Type | Default | LOV / Notes |
|---|---|---|---|---|---|
| 10 | `orientation` | Orientation | Select List | `AUTO` | `AUTO` (Auto detect RTL), `VERTICAL` (Vertical Classic), `HORIZONTAL` (Horizontal Floating Bars), `VERTICAL_RTL` (Vertical RTL) |
| 20 | `bar_dimensions` | Bar Width & Gap | Text | — | Optional `width,gap` e.g. `44,18` |
| 30 | `sort_strategy` | Sort Strategy | Select List | `SOURCE_ORDER` | `SOURCE_ORDER`, `DESCENDING`, `ASCENDING` |
| 40 | `format_mask` | Format / Currency Prefix | Text | `$` | Currency/unit prefix |
| 50 | `value_decimals` | Value Decimal Places | Number | `0` | Decimal places |
| 60 | `enable_drag` | Enable Drag & Drop | Yes/No | `Y` | `Y` / `N` |
| 70 | `enable_highlight` | Enable Step Highlight | Yes/No | `Y` | `Y` / `N` |
| 80 | `enable_export` | Enable Export Toolbar | Yes/No | `Y` | `Y` / `N` |
| 90 | `show_connectors` | Show Connector Lines | Yes/No | `Y` | `Y` / `N` |
| 100 | `show_chips` | Show Variance Chips | Yes/No | `Y` | `Y` / `N` |
| 110 | `stage_headers` | Bridge Stage Headers | Text | — | Comma-separated labels |
| 120 | `variance_colors` | Variance Color Mode | Select List | `STANDARD` | `STANDARD`, `REDWOOD_MUTED`, `INVERTED_COST` |
| 130 | `license_key` | License Key | Text | — | Signed key `XXWF-...` (blank = 7-day evaluation) |
| 140 | `target_value` | Target Line Value | Number | — | Optional target reference line |
| 150 | `target_label` | Target Line Label | Text | `Target` | Label for target line |
| 160 | `filter_threshold` | Min Variance Filter | Number | `0` | Initial micro-variance threshold |
| 170 | `chart_height` | Chart Height (px) | Number | — | Optional explicit height (`>= 220`) |

---

## Step 5: Add Plug-in Events (For Dynamic Actions)

| Name | Internal Name |
|---|---|
| Step Selected | `xx-waterfall-step-select` |
| Layout Changed | `xx-waterfall-layout-change` |
| Chart Rendered | `xx-waterfall-rendered` |
| Context Menu Action | `xx-waterfall-context-menu` |
| Threshold Changed | `xx-waterfall-threshold-change` |
| Step Drilldown | `xx-waterfall-drilldown` |

---

## Support & License Activation
- **Author:** Mohammad Taisir
- **Email:** `moh.alquraan@gmail.com`
- **WhatsApp / Phone:** `+962 77 743 7216`
