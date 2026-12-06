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
8fc8 22b9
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

/

/

commit;
prompt XX_WATERFALL_PKG installed.
