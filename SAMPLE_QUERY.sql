-- Ready-to-run Sample SQL Query (Executive P&L Bridge)
-- Paste directly into your XX_WATERFALL_PRO Region Source -> SQL Query
-- No database tables required.

select 'Beginning Revenue' as step_label, 125000000 as step_value, 'START'    as step_type, 'REVENUE' as stage_group, 1  as step_id from dual union all
select 'New Contracts',                   32000000,               'INCREASE',              'REVENUE',               2             from dual union all
select 'Upsell Expansion',                18000000,               'INCREASE',              'REVENUE',               3             from dual union all
select 'Churn Loss',                      -9800000,               'DECREASE',              'REVENUE',               4             from dual union all
select 'Price Changes',                    4200000,               'INCREASE',              'REVENUE',               5             from dual union all
select 'Gross Revenue',                          0,               'SUBTOTAL',              'REVENUE',               6             from dual union all
select 'COGS',                           -42000000,               'DECREASE',              'COST',                  7             from dual union all
select 'Gross Profit',                           0,               'SUBTOTAL',              'PROFIT',                8             from dual union all
select 'R&D Expense',                    -18500000,               'DECREASE',              'OPEX',                  9             from dual union all
select 'Sales & Marketing',              -24000000,               'DECREASE',              'OPEX',                  10            from dual union all
select 'G&A',                             -9200000,               'DECREASE',              'OPEX',                  11            from dual union all
select 'Operating Income',                       0,               'SUBTOTAL',              'EBIT',                  12            from dual union all
select 'Interest & Other',                -3100000,               'DECREASE',              'BELOW',                 13            from dual union all
select 'Tax Expense',                     -5600000,               'DECREASE',              'BELOW',                 14            from dual union all
select 'Net Income',                             0,               'TOTAL',                 'RESULT',                15            from dual
