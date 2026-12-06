-- XX_WATERFALL_PRO — PL/SQL Server Package
-- Install as workspace schema owner.
set define off verify off feedback off
whenever sqlerror exit sql.sqlcode rollback

create or replace package xx_waterfall_pkg
    authid current_user
as
/**
 * =========================================================================
 * XX_WATERFALL_PRO — Enterprise Commercial Oracle APEX Plugin
 * Suite: Oracleverse Commercial APEX Suite
 * Compatibility: Oracle APEX 24.1 through 26.1+
 *
 * Custom Element : <xx-waterfall-chart>
 * Plugin Type    : Region Type
 * API Version    : 3
 * =========================================================================
 */

    -- =========================================================================
    -- MODERN APEX 24.1+ PROCEDURE SIGNATURES (Primary)
    -- =========================================================================

    -- Render procedure (APEX 24.1+ preferred signature)
    procedure render (
        p_plugin in            apex_plugin.t_plugin,
        p_region in            apex_plugin.t_region,
        p_param  in            apex_plugin.t_region_render_param,
        p_result in out nocopy apex_plugin.t_region_render_result
    );

    -- AJAX procedure (APEX 24.1+ preferred signature)
    procedure ajax (
        p_plugin in            apex_plugin.t_plugin,
        p_region in            apex_plugin.t_region,
        p_param  in            apex_plugin.t_region_ajax_param,
        p_result in out nocopy apex_plugin.t_region_ajax_result
    );

    -- =========================================================================
    -- LEGACY FUNCTION SIGNATURES (Backwards Compatibility — APEX 20.2–23.2)
    -- =========================================================================

    -- Legacy function render (calls shared execute_render internally)
    function render (
        p_region              in apex_plugin.t_region,
        p_plugin              in apex_plugin.t_plugin,
        p_is_printer_friendly in boolean
    ) return apex_plugin.t_region_render_result;

    -- Legacy function ajax (calls shared execute_ajax internally)
    function ajax (
        p_region in apex_plugin.t_region,
        p_plugin in apex_plugin.t_plugin
    ) return apex_plugin.t_region_ajax_result;

    -- =========================================================================
    -- COMMERCIAL LICENSE GENERATOR
    -- =========================================================================

    -- Generate a license key for a named client (author use only)
    function generate_license (
        p_client_code in varchar2 default 'DEMO'
    ) return varchar2;

end xx_waterfall_pkg;
/

/

-- Wrapped package body (obfuscated with Oracle wrap.exe)
create or replace package body xx_waterfall_pkg wrapped 
a000000
b2
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
abcd
b
8edb 2337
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
suHCTOGXLLfR5UQR80Vie767EoC1gSwe4w7S

/

/

commit;
prompt XX_WATERFALL_PKG installed.
