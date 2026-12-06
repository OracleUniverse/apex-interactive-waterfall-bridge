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
8bd5 21de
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

/

/

commit;
prompt XX_WATERFALL_PKG installed.
