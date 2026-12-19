/*
===============================================================================
DDL Script: Create Gold Views
===============================================================================
Script Purpose:
    This script creates views for the Gold layer in the data warehouse.
    The Gold layer represents the final dimension and fact tables (Star Schema)

    Each view performs transformations and combines data from the Silver layer
    to produce a clean, enriched, and business-ready dataset.

Usage:
    - These views can be queried directly for analytics and reporting.
===============================================================================
*/
print'======================================'
print' create dimension table: gold.dim_customers'
print'======================================'
go
if object_id('gold.dim_customers','v') is not null
    drop view gold.dim_customers;
go

create view gold.dim_customers as 
select
row_number() over(order by cst_id) as customer_key,
ci.cst_id as customer_id,
ci.cst_key as customer_number,
ci.cst_firstname as first_name,
ci.cst_lastname as last_name,
lo.cntry as country,
ci.cst_material_status as marital_status,
case when ci.cst_gndr<> 'n/a' then ci.cst_gndr --crm is the master for gender information
	else coalesce(ca.gen,'n/a')
end as gender,
ci.cst_create_date as create_date,
ca.bdate as birthdate
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
on ci.cst_key=ca.cid
left join silver.erp_loc_a101 lo
on ci.cst_key=lo.cid;
go

print '======================================'
print ' create dimension table: gold.dim_products'
print '======================================'
go
if object_id('gold.dim_products','v') is not null
    drop view gold.dim_products;
go

create view gold.dim_products as 
select 
row_number() over(order by pr.prd_start_dt,pr.prd_key) as product_key,
pr.prd_id as product_id,
pr.prd_key as product_number,
pr.prd_nm as product_name,
pr.cat_id as categor_id,
px.cat as category,
px.subcat as subcategory,
px.maintenance ,
pr.prd_cost as cost,
pr.prd_line as product_line,
pr.prd_start_dt as start_date
from silver.crm_prd_info as pr
left join silver.erp_px_cat_g1v2 px
 on pr.cat_id=px.id
where prd_end_dt is null;
go

print'======================================'
print' create fact table: gold.fact_sales'
print'======================================'
go
if object_id('gold.fact_sales','v') is not null
    drop view gold.fact_sales;
go

create view gold.fact_sales as 
select
sd.sls_ord_num as ordernumber,
pr.product_key,
cu.customer_key,
sd.sls_order_dt as order_date,
sd.sls_ship_date as shipping_date,
sd.sls_due_date as due_date ,
sd.sls_sales as sales_dates,
sd.sls_quantity as quantity,
sd.sls_price as price
from silver.crm_sales_details as sd
left join gold.dim_products pr
on sd.sls_prd_key=pr.product_number
left join gold.dim_customers cu
on sd.sls_cust_id=cu.customer_id
