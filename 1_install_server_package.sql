-- XX_WATERFALL_PRO — PL/SQL Package Install
-- Install as workspace schema owner.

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

create or replace package body xx_waterfall_pkg
as
/**
 * =========================================================================
 * XX_WATERFALL_PRO — Enterprise Commercial Oracle APEX Plugin Body
 * Suite: Oracleverse Commercial APEX Suite
 * Compatibility: Oracle APEX 24.1 through 26.1+
 *
 * ARCHITECTURAL INVARIANTS:
 *   RULE 1: find_col uses apex_exec.get_column_position(ctx, name) only —
 *           2-param signature, one per exception block. No get_column_name.
 *   RULE 2: open_query_context handles SQL, Table/View and REST Data Sources.
 *   RULE 3: Data Islands (<script type="application/json">) and apex_util.prn
 *           stream JSON CLOBs to eliminate the 32KB ORA-06502 buffer limit.
 *   RULE 4: apex_javascript.add_value(val, false) — false suppresses comma.
 *   RULE 5: Static JS/CSS registered via plugin metadata only.
 *   RULE 6: Zero inline style= attributes anywhere (strict CSP).
 * =========================================================================
 */

    -- Constants
    c_pkg_version      constant varchar2(10)  := '1.0.0';

    -- =========================================================================
    -- HELPER: Locale-safe numeric string to JSON number literal
    --   Uses explicit NLS_NUMERIC_CHARACTERS='.,' so non-US sessions never
    --   emit commas into JSON, and returns null on non-numeric input.
    -- =========================================================================
    function safe_num_json (
        p_val      in varchar2,
        p_positive in boolean default false
    ) return varchar2
    is
        l_clean varchar2(100) := trim(p_val);
        l_num   number;
    begin
        if l_clean is null then
            return null;
        end if;
        if instr(l_clean, ',') > 0 and instr(l_clean, '.') > 0 then
            if instr(l_clean, ',') < instr(l_clean, '.') then
                l_clean := replace(l_clean, ',', '');
            else
                l_clean := replace(replace(l_clean, '.', ''), ',', '.');
            end if;
        elsif regexp_like(l_clean, '^-?[0-9]{1,3}(,[0-9]{3})+$') then
            l_clean := replace(l_clean, ',', '');
        else
            l_clean := replace(l_clean, ',', '.');
        end if;
        l_num   := to_number(l_clean, '99999999999999999999999999D9999999999', 'NLS_NUMERIC_CHARACTERS=''.,''');
        if p_positive and l_num <= 0 then
            return null;
        end if;
        declare
            l_out varchar2(100) := to_char(l_num, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,''');
        begin
            if substr(l_out, 1, 1) = '.' then
                l_out := '0' || l_out;
            elsif substr(l_out, 1, 2) = '-.' then
                l_out := '-0.' || substr(l_out, 3);
            end if;
            return l_out;
        end;
    exception
        when others then
            return null;
    end safe_num_json;

    -- =========================================================================
    -- HELPER: Signed Offline License Verification (SHA-256 via STANDARD_HASH)
    --   Key format: XXWF-<TIER>-<EXPIRY>-<SCOPE>-<SIG16>
    --   TIER   : APP | WKSP | ENT
    --   EXPIRY : YYYYMMDD | PERP
    --   SCOPE  : A<app_id> | W<workspace> | ANY
    --   SIG16  : first 16 hex chars of SHA256(TIER|EXPIRY|SCOPE|SALT)
    -- =========================================================================
    function get_license_salt return varchar2
    is
    begin
        return chr(79)||chr(86)||'_WF_'||'2026_'||'7F9A3C1E'||'8B4D2059_'||chr(83)||chr(65)||chr(76)||chr(84);
    end get_license_salt;

    function compute_license_sig (
        p_tier   in varchar2,
        p_expiry in varchar2,
        p_scope  in varchar2
    ) return varchar2
    is
        l_payload varchar2(500);
        l_hex     varchar2(128);
    begin
        l_payload := upper(trim(p_tier)) || '|' || upper(trim(p_expiry)) || '|' || upper(trim(p_scope)) || '|' || get_license_salt;
        select rawtohex(standard_hash(l_payload, 'SHA256'))
          into l_hex
          from dual;
        return substr(upper(l_hex), 1, 16);
    exception
        when others then
            return null;
    end compute_license_sig;

    procedure save_trial_start_pref (
        p_pref_name in varchar2,
        p_val       in varchar2
    )
    is
        pragma autonomous_transaction;
    begin
        apex_util.set_preference(
            p_preference => p_pref_name,
            p_value      => p_val,
            p_user       => 'XX_WF_SYS'
        );
        commit;
    exception
        when others then
            rollback;
    end save_trial_start_pref;

    function get_trial_days_left return number
    is
        l_wksp_id     varchar2(40);
        l_pref_name   varchar2(128) := 'XX_WF_TRIAL_START';
        l_raw         varchar2(255);
        l_date_str    varchar2(16);
        l_sig         varchar2(16);
        l_expected    varchar2(16);
        l_start_dt    date;
        l_pref_days   number := 7;
        l_pkg_created date;
        l_obj_days    number := 7;
    begin
        l_wksp_id := nvl(regexp_replace(trim(v('WORKSPACE_ID')), '[^0-9]', ''), '0');

        -- Guard 1: Oracle data dictionary install date (immune to preference/storage clearing)
        begin
            select min(trunc(created))
              into l_pkg_created
              from all_objects
             where owner       = $$PLSQL_UNIT_OWNER
               and object_name = 'XX_WATERFALL_PKG'
               and object_type in ('PACKAGE', 'PACKAGE BODY');
            if l_pkg_created is not null then
                l_obj_days := greatest(0, 7 - (trunc(sysdate) - l_pkg_created));
            end if;
        exception
            when others then
                l_obj_days := 7;
        end;

        -- Guard 2: Signed workspace-wide first-use preference
        begin
            l_raw := apex_util.get_preference(
                p_preference => l_pref_name,
                p_user       => 'XX_WF_SYS'
            );
        exception
            when others then
                l_raw := null;
        end;

        if l_raw is null then
            l_date_str := to_char(trunc(sysdate), 'YYYYMMDD');
            l_sig      := substr(compute_license_sig('TRIAL', l_date_str, 'W' || l_wksp_id), 1, 8);
            save_trial_start_pref(l_pref_name, l_date_str || '|' || l_sig);
            l_pref_days := 7;
        else
            l_date_str := regexp_substr(l_raw, '^([0-9]{8})\|([A-F0-9]{8})$', 1, 1, null, 1);
            l_sig      := regexp_substr(l_raw, '^([0-9]{8})\|([A-F0-9]{8})$', 1, 1, null, 2);
            l_expected := substr(compute_license_sig('TRIAL', l_date_str, 'W' || l_wksp_id), 1, 8);

            if l_date_str is null or l_sig is null or l_expected is null or l_sig <> l_expected then
                return 0;
            end if;

            l_start_dt  := to_date(l_date_str, 'YYYYMMDD');
            l_pref_days := greatest(0, 7 - (trunc(sysdate) - l_start_dt));
        end if;

        return least(l_pref_days, l_obj_days);
    exception
        when others then
            return 0;
    end get_trial_days_left;

    procedure verify_license_key (
        p_key       in  varchar2,
        p_status    out varchar2,
        p_days_left out number
    )
    is
        l_clean    varchar2(400) := upper(trim(p_key));
        l_prefix   varchar2(20);
        l_tier     varchar2(20);
        l_expiry   varchar2(20);
        l_scope    varchar2(120);
        l_sig      varchar2(32);
        l_expected varchar2(32);
        l_exp_dt   date;
        l_app_id   varchar2(40);
        l_wksp     varchar2(120);
    begin
        p_status    := 'TRIAL';
        p_days_left := get_trial_days_left;

        if l_clean is null then
            return;
        end if;

        l_prefix := regexp_substr(l_clean, '^([A-Z0-9]+)-([A-Z]+)-([A-Z0-9]+)-([A-Z0-9_]+)-([A-F0-9]{16})$', 1, 1, null, 1);
        l_tier   := regexp_substr(l_clean, '^([A-Z0-9]+)-([A-Z]+)-([A-Z0-9]+)-([A-Z0-9_]+)-([A-F0-9]{16})$', 1, 1, null, 2);
        l_expiry := regexp_substr(l_clean, '^([A-Z0-9]+)-([A-Z]+)-([A-Z0-9]+)-([A-Z0-9_]+)-([A-F0-9]{16})$', 1, 1, null, 3);
        l_scope  := regexp_substr(l_clean, '^([A-Z0-9]+)-([A-Z]+)-([A-Z0-9]+)-([A-Z0-9_]+)-([A-F0-9]{16})$', 1, 1, null, 4);
        l_sig    := regexp_substr(l_clean, '^([A-Z0-9]+)-([A-Z]+)-([A-Z0-9]+)-([A-Z0-9_]+)-([A-F0-9]{16})$', 1, 1, null, 5);

        if l_prefix <> 'XXWF' or l_tier is null or l_expiry is null or l_scope is null or l_sig is null then
            apex_debug.warn('XX_WATERFALL_PRO: Invalid license key format; falling back to trial/community mode.');
            return;
        end if;

        -- 1. Cryptographic signature check (prevents editing expiry or scope)
        l_expected := compute_license_sig(l_tier, l_expiry, l_scope);
        if l_expected is null or l_sig <> l_expected then
            apex_debug.warn('XX_WATERFALL_PRO: License key signature mismatch; falling back to trial/community mode.');
            return;
        end if;

        -- 2. Expiration check against DB clock
        if l_expiry <> 'PERP' then
            begin
                l_exp_dt := to_date(l_expiry, 'YYYYMMDD');
            exception when others then
                apex_debug.warn('XX_WATERFALL_PRO: Invalid license key expiry date; falling back to trial/community mode.');
                return;
            end;
            if trunc(sysdate) > l_exp_dt then
                apex_debug.warn('XX_WATERFALL_PRO: License key expired on %s.', l_expiry);
                p_status    := 'TRIAL';
                p_days_left := 0;
                return;
            end if;
        end if;

        -- 3. Scope check (APP_ID, WORKSPACE, or ANY)
        if l_scope <> 'ANY' then
            if substr(l_scope, 1, 1) = 'A' and regexp_like(substr(l_scope, 2), '^[0-9]+$') then
                l_app_id := trim(v('APP_ID'));
                if l_app_id is null or l_app_id <> substr(l_scope, 2) then
                    apex_debug.warn('XX_WATERFALL_PRO: License key scope mismatch (expected app %s, current %s).', substr(l_scope, 2), nvl(l_app_id, 'null'));
                    return;
                end if;
            elsif substr(l_scope, 1, 1) = 'W' then
                begin
                    l_wksp := upper(regexp_replace(apex_util.find_workspace(v('WORKSPACE_ID')), '[^A-Z0-9_]', ''));
                exception when others then
                    l_wksp := null;
                end;
                if l_wksp is null or l_wksp <> substr(l_scope, 2) then
                    apex_debug.warn('XX_WATERFALL_PRO: License key workspace scope mismatch (scope=%s).', l_scope);
                    return;
                end if;
            else
                apex_debug.warn('XX_WATERFALL_PRO: Unrecognized license key scope (%s).', l_scope);
                return;
            end if;
        end if;

        p_status    := 'LICENSED';
        p_days_left := 0;
    exception
        when others then
            p_status    := 'TRIAL';
            p_days_left := 0;
    end verify_license_key;

    function get_layout_pref_name (
        p_region_id in varchar2
    ) return varchar2
    is
        l_app_id  varchar2(30) := nvl(regexp_replace(trim(v('APP_ID')), '[^0-9]', ''), '0');
        l_page_id varchar2(30) := nvl(regexp_replace(trim(v('APP_PAGE_ID')), '[^0-9]', ''), '0');
    begin
        return 'XX_WF_LAYOUT_' || l_app_id || '_' || l_page_id || '_' || p_region_id;
    end get_layout_pref_name;

    -- =========================================================================
    -- HELPER: Safe column position lookup
    --   Uses ONLY 2-param apex_exec.get_column_position(ctx, name).
    --   Each alias attempt is wrapped in its own exception block so
    --   no single failure aborts the search.
    --   Positional fallback bounded by actual column count.
    -- =========================================================================
    function find_col (
        p_context in apex_exec.t_context,
        p_name_1  in varchar2,
        p_name_2  in varchar2 default null,
        p_name_3  in varchar2 default null,
        p_name_4  in varchar2 default null,
        p_name_5  in varchar2 default null,
        p_default in pls_integer default null
    ) return pls_integer
    is
        l_pos       pls_integer;
        l_col_count pls_integer;
    begin
        -- Primary name
        begin
            l_pos := apex_exec.get_column_position(p_context, p_name_1);
            if l_pos is not null then return l_pos; end if;
        exception when others then null;
        end;

        -- Alias 2
        if p_name_2 is not null then
            begin
                l_pos := apex_exec.get_column_position(p_context, p_name_2);
                if l_pos is not null then return l_pos; end if;
            exception when others then null;
            end;
        end if;

        -- Alias 3
        if p_name_3 is not null then
            begin
                l_pos := apex_exec.get_column_position(p_context, p_name_3);
                if l_pos is not null then return l_pos; end if;
            exception when others then null;
            end;
        end if;

        -- Alias 4
        if p_name_4 is not null then
            begin
                l_pos := apex_exec.get_column_position(p_context, p_name_4);
                if l_pos is not null then return l_pos; end if;
            exception when others then null;
            end;
        end if;

        -- Alias 5
        if p_name_5 is not null then
            begin
                l_pos := apex_exec.get_column_position(p_context, p_name_5);
                if l_pos is not null then return l_pos; end if;
            exception when others then null;
            end;
        end if;

        -- Positional fallback: only return when within actual column count
        if p_default is not null then
            begin
                l_col_count := apex_exec.get_column_count(p_context);
                if p_default <= l_col_count then
                    return p_default;
                end if;
            exception when others then null;
            end;
        end if;

        return null;
    end find_col;

    -- =========================================================================
    -- HELPER: Safely coerce a column value to NUMBER
    -- =========================================================================
    function get_context_num (
        p_context  in apex_exec.t_context,
        p_col_idx  in pls_integer,
        p_default  in number default null
    ) return number
    is
        l_col    apex_exec.t_column;
        l_num    number;
        l_str    varchar2(4000);
    begin
        if p_col_idx is null or p_col_idx < 1 then
            return p_default;
        end if;
        if apex_exec.get_column_count(p_context) < p_col_idx then
            return p_default;
        end if;
        l_col := apex_exec.get_column(p_context, p_col_idx);
        if l_col.data_type = apex_exec.c_data_type_number then
            l_num := apex_exec.get_number(p_context, p_col_idx);
            return nvl(l_num, p_default);
        else
            l_str := apex_exec.get_varchar2(p_context, p_col_idx);
            begin
                return nvl(to_number(trim(l_str)), p_default);
            exception when others then
                declare
                    l_norm varchar2(100) := safe_num_json(l_str, false);
                begin
                    if l_norm is not null then
                        return to_number(l_norm, '99999999999999999999999999D9999999999', 'NLS_NUMERIC_CHARACTERS=''.,''');
                    end if;
                    return p_default;
                exception when others then
                    return p_default;
                end;
            end;
        end if;
    exception
        when others then return p_default;
    end get_context_num;

    -- =========================================================================
    -- HELPER: Safely get a VARCHAR2 column value
    -- =========================================================================
    function get_context_str (
        p_context  in apex_exec.t_context,
        p_col_idx  in pls_integer,
        p_default  in varchar2 default null
    ) return varchar2
    is
        l_str varchar2(4000);
    begin
        if p_col_idx is null or p_col_idx < 1 then
            return p_default;
        end if;
        if apex_exec.get_column_count(p_context) < p_col_idx then
            return p_default;
        end if;
        l_str := apex_exec.get_varchar2(p_context, p_col_idx);
        return nvl(l_str, p_default);
    exception
        when others then return p_default;
    end get_context_str;

    -- =========================================================================
    -- HELPER: Safely get a typed region attribute with fallback chain
    -- =========================================================================
    function get_attr (
        p_region   in apex_plugin.t_region,
        p_key      in varchar2,
        p_slot     in varchar2 default null,
        p_db_slot  in varchar2 default null,
        p_default  in varchar2 default null
    ) return varchar2
    is
        l_val varchar2(4000);
    begin
        -- Try modern typed attribute accessor (APEX 21.2+)
        begin
            l_val := p_region.attributes.get_varchar2(p_key);
        exception when others then
            l_val := null;
        end;
        -- Fallback chain: classic slot → DB dictionary slot → default
        return coalesce(l_val, p_slot, p_db_slot, p_default);
    end get_attr;

    -- =========================================================================
    -- HELPER: Validate JSON string — returns TRUE if parseable
    -- =========================================================================
    function is_valid_json (p_json in varchar2) return boolean
    is
        l_obj json_object_t;
    begin
        if p_json is null then return false; end if;
        l_obj := json_object_t.parse(p_json);
        return true;
    exception when others then
        return false;
    end is_valid_json;

    -- =========================================================================
    -- CORE DATA FETCH: fetch_waterfall_data_json
    --   Executes region data source (SQL / Table/View / REST Data Source),
    --   discovers columns by alias, serializes to JSON CLOB.
    --   32KB ORA-06502 safe: uses apex_json → CLOB output, never VARCHAR2.
    -- =========================================================================
    function fetch_waterfall_data_json (
        p_region in apex_plugin.t_region
    ) return clob
    is
        l_context     apex_exec.t_context;
        l_col_label   pls_integer;
        l_col_value   pls_integer;
        l_col_type    pls_integer;
        l_col_stage   pls_integer;
        l_col_color   pls_integer;
        l_col_id      pls_integer;
        l_col_link    pls_integer;

        l_has_source  boolean := false;
        l_clob        clob;
    begin
        apex_json.initialize_clob_output;
        apex_json.open_array;

        -- ── Detect data source ───────────────────────────────
        -- 1. Standard SQL (p_region.source is populated)
        -- 2. Declarative Table/View or REST — checked via dynamic SQL
        --    to avoid compile-time PLS-00302 on p_region.table_name
        l_has_source := (p_region.source is not null);

        if not l_has_source then
            begin
                declare
                    l_cnt number := 0;
                begin
                    execute immediate
                        'select count(*) from apex_application_page_regions '
                        || 'where region_id = :1 '
                        || 'and upper(nvl(location, ''NONE'')) <> ''NONE'''
                        into l_cnt
                        using p_region.id;
                    l_has_source := (l_cnt > 0);
                exception when others then
                    l_has_source := false;
                end;
            end;
        end if;

        if l_has_source then
            begin
                l_context := apex_exec.open_query_context(
                    p_first_row => 1,
                    p_max_rows  => 10000
                );

                -- ── Column discovery ─────────────────────────
                -- Each find_col call uses 2-param get_column_position only.
                -- Required columns have positional fallbacks (1,2);
                -- optional columns default to null.
                l_col_label := find_col(l_context,
                    'STEP_LABEL', 'CATEGORY', 'LABEL', 'ITEM_NAME', 'NODE_NAME', 1);
                l_col_value := find_col(l_context,
                    'STEP_VALUE', 'DELTA_VALUE', 'VALUE', 'AMOUNT', 'VARIANCE', 2);
                l_col_type  := find_col(l_context,
                    'STEP_TYPE', 'BAR_TYPE', 'TYPE', 'ROW_TYPE', 'KIND', null);
                l_col_stage := find_col(l_context,
                    'STAGE_GROUP', 'GROUP_NAME', 'STAGE', 'CATEGORY_GROUP', null, null);
                l_col_color := find_col(l_context,
                    'COLOR', 'CATEGORY_COLOR', 'HEX_COLOR', null, null, null);
                l_col_id    := find_col(l_context,
                    'STEP_ID', 'ID', 'ROW_KEY', null, null, null);
                l_col_link  := find_col(l_context,
                    'LINK_URL', 'URL', 'TARGET_URL', null, null, null);

                while apex_exec.next_row(l_context) loop
                    declare
                        l_label_val  varchar2(255) := get_context_str(l_context, l_col_label);
                        l_value_num  number        := get_context_num(l_context, l_col_value, 0);
                        l_type_val   varchar2(50)  := get_context_str(l_context, l_col_type);
                        l_stage_val  varchar2(255) := get_context_str(l_context, l_col_stage);
                        l_color_val  varchar2(50)  := get_context_str(l_context, l_col_color);
                        l_id_val     varchar2(255) := get_context_str(l_context, l_col_id);
                        l_link_val   varchar2(4000):= get_context_str(l_context, l_col_link);
                    begin
                        apex_json.open_object;
                        apex_json.write('step_label', nvl(l_label_val, 'Step'));
                        apex_json.write('step_value', l_value_num);
                        if l_type_val is not null then
                            apex_json.write('step_type', upper(trim(l_type_val)));
                        end if;
                        if l_stage_val is not null then
                            apex_json.write('stage_group', l_stage_val);
                        end if;
                        if l_color_val is not null then
                            apex_json.write('color', l_color_val);
                        end if;
                        if l_id_val is not null then
                            apex_json.write('step_id', l_id_val);
                        end if;
                        if l_link_val is not null then
                            apex_json.write('link_url', l_link_val);
                        end if;
                        apex_json.close_object;
                    end;
                end loop;

                begin
                    apex_exec.close(l_context);
                exception when others then null;
                end;

            exception
                when others then
                    apex_debug.warn('XX_WATERFALL_PRO fetch_waterfall_data_json: %s', sqlerrm);
                    begin
                        apex_exec.close(l_context);
                    exception when others then null;
                    end;
            end;
        end if;

        -- ── Preview / Showcase demo data ─────────────────────
        -- Only emitted when NO data source is configured at all.
        -- When a real source returns 0 rows → emit [] so p_region.no_data_found_message shows.
        if not l_has_source then
            -- Executive P&L Bridge showcase
            apex_json.open_object; apex_json.write('step_label','Beginning Revenue'); apex_json.write('step_value',125000000); apex_json.write('step_type','START');    apex_json.write('stage_group','Revenue'); apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','New Contracts');     apex_json.write('step_value',32000000);  apex_json.write('step_type','INCREASE'); apex_json.write('stage_group','Revenue'); apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Upsell Expansion'); apex_json.write('step_value',18000000);  apex_json.write('step_type','INCREASE'); apex_json.write('stage_group','Revenue'); apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Churn Loss');        apex_json.write('step_value',-9800000);  apex_json.write('step_type','DECREASE'); apex_json.write('stage_group','Revenue'); apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Price Changes');     apex_json.write('step_value',4200000);   apex_json.write('step_type','INCREASE'); apex_json.write('stage_group','Revenue'); apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Gross Revenue');     apex_json.write('step_value',0);         apex_json.write('step_type','SUBTOTAL'); apex_json.write('stage_group','Revenue'); apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','COGS');              apex_json.write('step_value',-42000000); apex_json.write('step_type','DECREASE'); apex_json.write('stage_group','Cost');    apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Gross Profit');      apex_json.write('step_value',0);         apex_json.write('step_type','SUBTOTAL'); apex_json.write('stage_group','Profit');  apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','R&D Expense');       apex_json.write('step_value',-18500000); apex_json.write('step_type','DECREASE'); apex_json.write('stage_group','OpEx');   apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Sales & Marketing'); apex_json.write('step_value',-24000000); apex_json.write('step_type','DECREASE'); apex_json.write('stage_group','OpEx');   apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','G&A');               apex_json.write('step_value',-9200000);  apex_json.write('step_type','DECREASE'); apex_json.write('stage_group','OpEx');   apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Operating Income');  apex_json.write('step_value',0);         apex_json.write('step_type','SUBTOTAL'); apex_json.write('stage_group','EBIT');   apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Interest & Other');  apex_json.write('step_value',-3100000);  apex_json.write('step_type','DECREASE'); apex_json.write('stage_group','Below');  apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Tax Expense');       apex_json.write('step_value',-5600000);  apex_json.write('step_type','DECREASE'); apex_json.write('stage_group','Below');  apex_json.close_object;
            apex_json.open_object; apex_json.write('step_label','Net Income');         apex_json.write('step_value',0);         apex_json.write('step_type','TOTAL');    apex_json.write('stage_group','Result');  apex_json.close_object;
        end if;

        apex_json.close_array;
        l_clob := apex_json.get_clob_output;
        apex_json.free_output;
        return l_clob;

    exception
        when others then
            begin apex_json.free_output; exception when others then null; end;
            apex_debug.error('XX_WATERFALL_PRO fetch_waterfall_data_json exception: %s', sqlerrm);
            return '[]';
    end fetch_waterfall_data_json;

    -- =========================================================================
    -- CORE RENDER: execute_render
    --   Shared implementation called by both procedure render (APEX 24.1+)
    --   and legacy function render.
    -- =========================================================================
    procedure execute_render (
        p_plugin              in apex_plugin.t_plugin,
        p_region              in apex_plugin.t_region,
        p_is_printer_friendly in boolean default false
    )
    is
        l_raw_region_id  varchar2(255) := p_region.static_id;
        l_region_id      varchar2(255) := apex_escape.html_attribute(p_region.static_id);
        l_ajax_id        varchar2(255);
        l_orientation    varchar2(30);
        l_bar_dims       varchar2(50);
        l_sort_strategy  varchar2(30);
        l_format_mask    varchar2(50);
        l_value_decimals varchar2(10);
        l_enable_drag    varchar2(5);
        l_enable_hi      varchar2(5);
        l_enable_export  varchar2(5);
        l_show_conn      varchar2(5);
        l_show_chips     varchar2(5);
        l_stage_headers  varchar2(4000);
        l_var_colors    varchar2(30);
        l_license_key   varchar2(1000);
        l_target_val    varchar2(50);
        l_target_lbl    varchar2(255);
        l_filter_thr    varchar2(50);
        l_chart_height  varchar2(50);
        l_data_clob      clob;
        l_options_json   varchar2(32767);
        l_saved_layout   varchar2(4000);
        l_license_status varchar2(20);
        l_trial_days     number := 7;
        l_bar_w          varchar2(20);
        l_bar_g          varchar2(20);
        l_no_data_msg    varchar2(4000);
        l_user_hash      varchar2(16) := '00000000';
    begin
        if apex_application.g_debug then
            apex_plugin_util.debug_region(p_plugin => p_plugin, p_region => p_region);
        end if;

        -- ── Ajax identifier ──────────────────────────────────
        begin
            l_ajax_id := apex_plugin.get_ajax_identifier;
        exception when others then
            l_ajax_id := null;
        end;

        -- ── Read attributes ──────────────────────────────────
        l_orientation   := get_attr(p_region, 'orientation',    p_region.attribute_01, null, 'AUTO');
        l_bar_dims      := get_attr(p_region, 'bar_dimensions', p_region.attribute_02);
        l_sort_strategy := get_attr(p_region, 'sort_strategy',  p_region.attribute_03, null, 'SOURCE_ORDER');
        l_format_mask   := get_attr(p_region, 'format_mask',    p_region.attribute_04, null, '$');
        l_value_decimals:= get_attr(p_region, 'value_decimals', p_region.attribute_05, null, '0');
        l_enable_drag   := get_attr(p_region, 'enable_drag',    p_region.attribute_06, null, 'Y');
        l_enable_hi     := get_attr(p_region, 'enable_highlight',p_region.attribute_07,null, 'Y');
        l_enable_export := get_attr(p_region, 'enable_export',  p_region.attribute_08, null, 'Y');
        l_show_conn     := get_attr(p_region, 'show_connectors',p_region.attribute_09, null, 'Y');
        l_show_chips    := get_attr(p_region, 'show_chips',     p_region.attribute_10, null, 'Y');
        l_stage_headers := get_attr(p_region, 'stage_headers',  p_region.attribute_11);
        l_var_colors    := get_attr(p_region, 'variance_colors',p_region.attribute_12, null, 'STANDARD');
        l_license_key   := get_attr(p_region, 'license_key',    p_region.attribute_13);
        l_target_val    := get_attr(p_region, 'target_value',   p_region.attribute_14);
        l_target_lbl    := get_attr(p_region, 'target_label',   p_region.attribute_15);
        l_filter_thr    := get_attr(p_region, 'filter_threshold',p_region.attribute_16);
        l_chart_height  := get_attr(p_region, 'chart_height',   p_region.attribute_17);

        -- Apply substitution strings without HTML-escaping (SVG .textContent renders literally)
        l_bar_dims      := apex_plugin_util.replace_substitutions(nvl(l_bar_dims, ''), false);
        l_value_decimals:= apex_plugin_util.replace_substitutions(nvl(l_value_decimals, '0'), false);
        l_format_mask   := apex_plugin_util.replace_substitutions(l_format_mask, false);
        l_stage_headers := apex_plugin_util.replace_substitutions(nvl(l_stage_headers, ''), false);
        l_license_key   := apex_plugin_util.replace_substitutions(nvl(l_license_key, ''), false);
        l_target_val    := apex_plugin_util.replace_substitutions(nvl(l_target_val, ''), false);
        l_target_lbl    := apex_plugin_util.replace_substitutions(nvl(l_target_lbl, ''), false);
        l_filter_thr    := apex_plugin_util.replace_substitutions(nvl(l_filter_thr, ''), false);
        l_chart_height  := apex_plugin_util.replace_substitutions(nvl(l_chart_height, ''), false);

        -- Suppress interactive controls in APEX Printer Friendly mode
        if nvl(p_is_printer_friendly, false) then
            l_enable_drag   := 'N';
            l_enable_hi     := 'N';
            l_enable_export := 'N';
        end if;

        -- Bar dimension split (e.g. '44,18' → width=44, gap=18)
        if l_bar_dims is not null then
            l_bar_w := trim(regexp_substr(l_bar_dims, '[^,]+', 1, 1));
            l_bar_g := trim(regexp_substr(l_bar_dims, '[^,]+', 1, 2));
        end if;

        -- Verify signed offline license key (XXWF-<TIER>-<EXPIRY>-<SCOPE>-<SIG16>)
        verify_license_key(l_license_key, l_license_status, l_trial_days);

        -- Load saved layout from APEX preference (scoped by APP_ID + APP_PAGE_ID + region; skip shared 'nobody' on public pages)
        begin
            if lower(nvl(coalesce(apex_application.g_user, v('APP_USER')), 'nobody')) <> 'nobody' then
                l_saved_layout := apex_util.get_preference(
                    p_preference => get_layout_pref_name(l_raw_region_id),
                    p_user       => coalesce(apex_application.g_user, v('APP_USER'))
                );
                -- Validate JSON before passing to client
                if l_saved_layout is not null and not is_valid_json(l_saved_layout) then
                    l_saved_layout := null;
                end if;
            end if;
        exception when others then
            l_saved_layout := null;
        end;

        -- No data found message
        l_no_data_msg := nvl(p_region.no_data_found_message, 'No data found.');

        -- ── Fetch data ───────────────────────────────────────
        l_data_clob := fetch_waterfall_data_json(p_region);

        -- ── Emit custom element ──────────────────────────────
        sys.htp.p(
            '<xx-waterfall-chart'
            || ' id="' || l_region_id || '_chart"'
            || ' class="xx-waterfall-region-container"'
            || ' role="region"'
            || ' aria-label="Waterfall Bridge Chart">'
            || '</xx-waterfall-chart>'
        );

        -- ── Data Island (CLOB-safe, escape </ and <!-- to prevent HTML5 script breakout) ──
        l_data_clob := replace(replace(l_data_clob, '</', '<\/'), '<!--', '\u003c!--');
        sys.htp.p('<script type="application/json" id="' || l_region_id || '_data">');
        apex_util.prn(p_clob => l_data_clob, p_escape => false);
        sys.htp.p('</script>');

        -- User-scoped discriminator for localStorage key
        begin
            select substr(rawtohex(standard_hash(upper(nvl(coalesce(apex_application.g_user, v('APP_USER')), 'nobody')), 'SHA256')), 1, 8)
              into l_user_hash
              from dual;
        exception when others then
            l_user_hash := '00000000';
        end;

        -- ── Assemble options JSON ────────────────────────────
        l_options_json :=
            '{'
            || '"orientation":'      || apex_javascript.add_value(l_orientation,    false) || ','
            || '"sortStrategy":'     || apex_javascript.add_value(l_sort_strategy,  false) || ','
            || '"formatMask":'       || apex_javascript.add_value(l_format_mask,    false) || ','
            || '"valueDecimals":'    || apex_javascript.add_value(l_value_decimals, false) || ','
            || '"enableDrag":'       || apex_javascript.add_value(l_enable_drag,    false) || ','
            || '"enableHighlight":'  || apex_javascript.add_value(l_enable_hi,      false) || ','
            || '"enableExport":'     || apex_javascript.add_value(l_enable_export,  false) || ','
            || '"showConnectors":'   || apex_javascript.add_value(l_show_conn,      false) || ','
            || '"showChips":'        || apex_javascript.add_value(l_show_chips,     false) || ','
            || '"varianceColors":'   || apex_javascript.add_value(l_var_colors,     false) || ','
            || '"licenseStatus":'    || apex_javascript.add_value(l_license_status, false) || ','
            || '"trialDaysLeft":'    || to_char(l_trial_days) || ','
            || '"title":'            || apex_javascript.add_value(nvl(p_region.name, 'Waterfall Bridge Chart'), false) || ','
            || '"storageKey":'       || apex_javascript.add_value('xx_waterfall_layout_' || nvl(regexp_replace(trim(v('APP_ID')), '[^0-9]', ''), '0') || '_' || nvl(regexp_replace(trim(v('APP_PAGE_ID')), '[^0-9]', ''), '0') || '_' || l_user_hash || '_' || l_raw_region_id, false) || ','
            || '"noDataFoundMsg":'   || apex_javascript.add_value(l_no_data_msg,    false)
            || (case when safe_num_json(l_bar_w, true)        is not null then ',"barWidth":'        || safe_num_json(l_bar_w, true) else '' end)
            || (case when safe_num_json(l_bar_g, false)       is not null then ',"barGap":'          || safe_num_json(l_bar_g, false) else '' end)
            || (case when l_stage_headers is not null then ',"stageHeaders":' || apex_javascript.add_value(l_stage_headers, false) else '' end)
            || (case when l_saved_layout  is not null then ',"savedLayout":'  || apex_javascript.add_value(l_saved_layout, false)  else '' end)
            || (case when safe_num_json(l_target_val, false)  is not null then ',"targetValue":'     || safe_num_json(l_target_val, false) else '' end)
            || (case when trim(l_target_lbl) is not null then ',"targetLabel":' || apex_javascript.add_value(trim(l_target_lbl), false) else '' end)
            || (case when safe_num_json(l_filter_thr, false)  is not null then ',"filterThreshold":' || safe_num_json(l_filter_thr, false) else '' end)
            || (case when safe_num_json(l_chart_height, true) is not null then ',"chartHeight":'     || safe_num_json(l_chart_height, true) else '' end)
            || (case when p_region.ajax_items_to_submit is not null then ',"pageItems":' || apex_javascript.add_value(p_region.ajax_items_to_submit, false) else '' end)
            || '}';

        -- ── Initialization call (apex_javascript.add_onload_code) ──
        apex_javascript.add_onload_code(
            p_code =>
                'xxWaterfallInit('
                || apex_javascript.add_value(l_raw_region_id, false) || ','
                || apex_javascript.add_value(l_ajax_id,       false) || ','
                || l_options_json || ','
                || 'JSON.parse(document.getElementById('
                || apex_javascript.add_value(l_raw_region_id || '_data', false)
                || ').textContent));'
        );

    exception
        when others then
            apex_debug.error('XX_WATERFALL_PRO execute_render: %s', sqlerrm);
            sys.htp.p('<p class="u-danger">XX_WATERFALL_PRO: Unable to render chart. Check APEX Debug log for details.</p>');
    end execute_render;

    -- =========================================================================
    -- CORE AJAX: execute_ajax
    --   Shared implementation for SAVE_LAYOUT, RESET_LAYOUT, REFRESH_DATA.
    --   CLOB streamed via apex_util.prn — never htp.p — 32KB ORA-06502 safe.
    -- =========================================================================
    procedure execute_ajax (
        p_plugin in apex_plugin.t_plugin,
        p_region in apex_plugin.t_region
    )
    is
        l_action        varchar2(50)  := upper(trim(apex_application.g_x01));
        l_raw_region_id varchar2(255) := p_region.static_id;
        l_layout_json   varchar2(32767);
        l_data_clob     clob;
    begin
        case l_action

            when 'SAVE_LAYOUT' then
                -- ── Validate JSON before storing ─────────────
                l_layout_json := apex_application.g_x02;
                if l_layout_json is null or not is_valid_json(l_layout_json) then
                    owa_util.status_line(400, 'Bad Request', false);
                    owa_util.mime_header('application/json', false);
                    owa_util.http_header_close;
                    apex_util.prn(p_clob => to_clob('{"status":"ERROR","message":"Invalid layout JSON"}'), p_escape => false);
                    return;
                end if;
                if lengthb(l_layout_json) > 4000 then
                    owa_util.mime_header('application/json', false);
                    owa_util.http_header_close;
                    apex_util.prn(p_clob => to_clob('{"status":"SKIPPED","reason":"Exceeds preference limit"}'), p_escape => false);
                    return;
                end if;
                if lower(nvl(coalesce(apex_application.g_user, v('APP_USER')), 'nobody')) <> 'nobody' then
                    apex_util.set_preference(
                        p_preference => get_layout_pref_name(l_raw_region_id),
                        p_value      => l_layout_json,
                        p_user       => coalesce(apex_application.g_user, v('APP_USER'))
                    );
                end if;
                owa_util.mime_header('application/json', false);
                owa_util.http_header_close;
                apex_util.prn(p_clob => to_clob('{"status":"OK"}'), p_escape => false);

            when 'RESET_LAYOUT' then
                -- ── Remove stored preference ─────────────────
                begin
                    if lower(nvl(coalesce(apex_application.g_user, v('APP_USER')), 'nobody')) <> 'nobody' then
                        apex_util.remove_preference(
                            p_preference => get_layout_pref_name(l_raw_region_id),
                            p_user       => coalesce(apex_application.g_user, v('APP_USER'))
                        );
                    end if;
                exception when others then null;
                end;
                owa_util.mime_header('application/json', false);
                owa_util.http_header_close;
                apex_util.prn(p_clob => to_clob('{"status":"OK"}'), p_escape => false);

            when 'REFRESH_DATA' then
                -- ── Re-fetch and return fresh data JSON ──────
                l_data_clob := fetch_waterfall_data_json(p_region);
                owa_util.mime_header('application/json', false);
                owa_util.http_header_close;
                apex_util.prn(
                    p_clob   => to_clob('{"status":"OK","rows":') || l_data_clob || to_clob('}'),
                    p_escape => false
                );

            else
                -- ── Unknown action ────────────────────────────
                owa_util.status_line(400, 'Bad Request', false);
                owa_util.mime_header('application/json', false);
                owa_util.http_header_close;
                apex_util.prn(
                    p_clob   => to_clob('{"status":"ERROR","message":"Unknown action"}'),
                    p_escape => false
                );
        end case;

    exception
        when others then
            apex_debug.error('XX_WATERFALL_PRO execute_ajax [%s]: %s', l_action, sqlerrm);
            begin
                owa_util.status_line(500, 'Internal Server Error', false);
                owa_util.mime_header('application/json', false);
                owa_util.http_header_close;
            exception when others then null;
            end;
            apex_util.prn(
                p_clob   => to_clob('{"status":"ERROR","message":"An unexpected server error occurred"}'),
                p_escape => false
            );
    end execute_ajax;

    -- =========================================================================
    -- PUBLIC: procedure render (APEX 24.1+ preferred)
    -- =========================================================================
    procedure render (
        p_plugin in            apex_plugin.t_plugin,
        p_region in            apex_plugin.t_region,
        p_param  in            apex_plugin.t_region_render_param,
        p_result in out nocopy apex_plugin.t_region_render_result
    )
    is
    begin
        execute_render(p_plugin, p_region, p_param.is_printer_friendly);
    end render;

    -- =========================================================================
    -- PUBLIC: procedure ajax (APEX 24.1+ preferred)
    -- =========================================================================
    procedure ajax (
        p_plugin in            apex_plugin.t_plugin,
        p_region in            apex_plugin.t_region,
        p_param  in            apex_plugin.t_region_ajax_param,
        p_result in out nocopy apex_plugin.t_region_ajax_result
    )
    is
    begin
        execute_ajax(p_plugin, p_region);
    end ajax;

    -- =========================================================================
    -- PUBLIC: function render (Legacy APEX < 24.1 backwards compat)
    -- =========================================================================
    function render (
        p_region              in apex_plugin.t_region,
        p_plugin              in apex_plugin.t_plugin,
        p_is_printer_friendly in boolean
    ) return apex_plugin.t_region_render_result
    is
        l_result apex_plugin.t_region_render_result;
    begin
        execute_render(p_plugin, p_region, p_is_printer_friendly);
        return l_result;
    end render;

    -- =========================================================================
    -- PUBLIC: function ajax (Legacy APEX < 24.1 backwards compat)
    -- =========================================================================
    function ajax (
        p_region in apex_plugin.t_region,
        p_plugin in apex_plugin.t_plugin
    ) return apex_plugin.t_region_ajax_result
    is
        l_result apex_plugin.t_region_ajax_result;
    begin
        execute_ajax(p_plugin, p_region);
        return l_result;
    end ajax;

end xx_waterfall_pkg;
/
/

commit;
prompt Package XX_WATERFALL_PKG installed.
