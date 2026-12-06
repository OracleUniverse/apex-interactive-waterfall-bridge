# XX_WATERFALL_PRO — Evaluation Guide

## Installation Steps

1. **Install PL/SQL Package** (as schema owner):
   ```sql
   @1_install_server_package.sql
   ```

2. **Import APEX Plugin**:  
   APEX → Shared Components → Plug-ins → Import → `2_import_apex_plugin.sql`

3. **Add Region to Page**:  
   Add region of type **Interactive Waterfall & Bridge Pro**

4. **Configure SQL Query** with columns:
   - `STEP_LABEL` — varchar2 category name
   - `STEP_VALUE` — number delta value
   - `STEP_TYPE`  — optional: START | INCREASE | DECREASE | SUBTOTAL | TOTAL

## Evaluation Period & Support

- **7-day free evaluation** (starting from first use/install) with all features unlocked and a diagonal evaluation watermark.
- **Older APEX Versions (21.2 – 25.x):** If `2_import_apex_plugin.sql` reports a version mismatch on import, follow `MANUAL_INSTALL_GUIDE.md` to create the plug-in manually in Shared Components (takes ~3 minutes).
- **License Activation & Support:** Contact **Mohammad Taisir** at `moh.alquraan@gmail.com` or WhatsApp/Phone `+962 77 743 7216`.
