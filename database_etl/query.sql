select * from Dim_AgeBand
select * from Dim_CasualtyClass
select * from Dim_CasualtySeverity
select * from Dim_Date
select * from Dim_Gender
select * from Dim_JunctionDetail
select * from Dim_Location
select * from Dim_ONS_District
select * from Dim_RoadConditions
select * from Dim_RoadSurfaceCondition
select * from Dim_RoadType
select * from Dim_Time
select * from Dim_Vehicle
select * from Dim_WeatherConditions
select * from Fact_Accident;
select * from Fact_Casualty;
select * from Staging_Casualty;
select * from Staging_Collision;
select * from Staging_Vehicle;


select  count(AccidentIndex) from Fact_Casualty;

select count(AccidentIndex) from Fact_Accident;

