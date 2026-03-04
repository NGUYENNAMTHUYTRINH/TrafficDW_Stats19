-- Delete 
delete from Dim_Location;
delete from Dim_ONS_District;
delete from Dim_Date;
delete from Dim_Time;
delete from Dim_RoadConditions;
delete from Fact_Accident;
delete from Fact_Casualty;

-- Load to Dim location 

-- Load to Dim_Coordinate
INSERT INTO Dim_Coordinate (Longitude, Latitude)
SELECT DISTINCT 
    longitude,
    latitude
FROM Staging_Collision
WHERE longitude IS NOT NULL 
    AND latitude IS NOT NULL
    AND NOT EXISTS (
        SELECT 1 FROM Dim_Coordinate dc
        WHERE dc.Longitude = Staging_Collision.longitude
            AND dc.Latitude = Staging_Collision.latitude
    );

-- Load to Dim location 
INSERT INTO Dim_ONS_District (ONS_DistrictID, DistrictName)
SELECT DISTINCT 
    local_authority_ons_district,
    'Unknown'
FROM Staging_Collision
WHERE local_authority_ons_district IS NOT NULL
    AND local_authority_ons_district NOT IN (SELECT ONS_DistrictID FROM Dim_ONS_District);

-- Load to Dim_Location
INSERT INTO Dim_Location (ONS_DistrictID, CoordinateKey)
SELECT DISTINCT 
    sc.local_authority_ons_district,
    dc.CoordinateKey
FROM Staging_Collision sc
    INNER JOIN Dim_Coordinate dc ON (
        dc.Longitude = sc.longitude
        AND dc.Latitude = sc.latitude
    )
WHERE sc.local_authority_ons_district IS NOT NULL
    AND sc.longitude IS NOT NULL
    AND sc.latitude IS NOT NULL
    AND NOT EXISTS (
        SELECT 1 FROM Dim_Location dl
        WHERE dl.ONS_DistrictID = sc.local_authority_ons_district
            AND dl.CoordinateKey = dc.CoordinateKey
    );

select * from Dim_Location;


-- Load to Dim Date
INSERT INTO Dim_Date (
    DateID, [Date], [Day], DayOfWeek, DayName, WeekOfYear,
    [Month], MonthName, [Quarter], [Year], IsWeekend
)
SELECT DISTINCT 
    CAST(FORMAT([date], 'yyyyMMdd') AS INT) AS DateID,
    [date],
    DAY([date]) AS [Day],
    DATEPART(WEEKDAY, [date]) AS DayOfWeek,
    DATENAME(WEEKDAY, [date]) AS DayName,
    DATEPART(WEEK, [date]) AS WeekOfYear,
    MONTH([date]) AS [Month],
    DATENAME(MONTH, [date]) AS MonthName,
    CASE 
        WHEN MONTH([date]) IN (1,2,3) THEN 1
        WHEN MONTH([date]) IN (4,5,6) THEN 2
        WHEN MONTH([date]) IN (7,8,9) THEN 3
        ELSE 4
    END AS Quarter,
    YEAR([date]) AS [Year],
    CASE 
        WHEN DATEPART(WEEKDAY, [date]) IN (1,7) THEN 1  -- Sunday (1) or Saturday (7)
        ELSE 0
    END AS IsWeekend
FROM Staging_Collision sc
WHERE [date] IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 
      FROM Dim_Date d
      WHERE d.[Date] = sc.[date]
  );


-- Load to dim Time 
INSERT INTO Dim_Time (TimeID, [Time], [Hour], [Minute], TimePeriod)
SELECT DISTINCT 
    DATEPART(HOUR, [time]) * 100 + DATEPART(MINUTE, [time]) AS TimeID,
    [time],
    DATEPART(HOUR, [time]) AS [Hour],
    DATEPART(MINUTE, [time]) AS [Minute],
    CASE 
        WHEN DATEPART(HOUR, [time]) BETWEEN 6 AND 11 THEN 'Morning'
        WHEN DATEPART(HOUR, [time]) BETWEEN 12 AND 17 THEN 'Afternoon'
        WHEN DATEPART(HOUR, [time]) BETWEEN 18 AND 21 THEN 'Evening'
        ELSE 'Night'
    END AS TimePeriod
FROM Staging_Collision sc
WHERE [time] IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM Dim_Time dt WHERE dt.[Time] = sc.[time]
  );

 

-- Load to dim Road
INSERT INTO Dim_RoadSurfaceCondition (RoadSurfaceConditionID, RoadSurfaceConditionDescription)
SELECT DISTINCT 
    road_surface_conditions,
    'Unknown'
FROM Staging_Collision
WHERE road_surface_conditions IS NOT NULL
    AND road_surface_conditions NOT IN (SELECT RoadSurfaceConditionID FROM Dim_RoadSurfaceCondition);

INSERT INTO Dim_JunctionDetail (JunctionDetailID, JunctionDetailDescription)
SELECT DISTINCT 
    junction_detail,
    'Unknown'
FROM Staging_Collision
WHERE junction_detail IS NOT NULL
    AND junction_detail NOT IN (SELECT JunctionDetailID FROM Dim_JunctionDetail);


INSERT INTO Dim_RoadConditions (RoadTypeID, RoadSurfaceConditionID, JunctionDetailID)
SELECT DISTINCT 
    sc.road_type,
    sc.road_surface_conditions,
    sc.junction_detail
FROM Staging_Collision sc
WHERE sc.road_type IS NOT NULL
    AND sc.road_surface_conditions IS NOT NULL
    AND sc.junction_detail IS NOT NULL
    AND NOT EXISTS (
        SELECT 1 FROM Dim_RoadConditions drc
        WHERE drc.RoadTypeID = sc.road_type
            AND drc.RoadSurfaceConditionID = sc.road_surface_conditions
            AND drc.JunctionDetailID = sc.junction_detail
    );
-- Load to Fact accident
INSERT INTO Fact_Accident (
    AccidentIndex,
    DateID,
    TimeID,
    LocationID,
    WeatherConditionID,
    RoadConditionID,
    NumberOfVehicles,
    TotalCasualties,
    FatalCasualties,
    SeriousCasualties,
    SlightCasualties,
    CasualtySeverityScore,
    AvgCasualtiesPerVehicle
)
SELECT 
    deduped_sc.accident_index,
    dd.DateID,
    dt.TimeID,
    loc.LocationID,
    deduped_sc.weather_conditions,
    drc.RoadConditionID,
    deduped_sc.number_of_vehicles,
    0 as TotalCasualties,        -- Will be updated later
    0 as FatalCasualties,        -- Will be updated later
    0 as SeriousCasualties,      -- Will be updated later
    0 as SlightCasualties,       -- Will be updated later
    0 as CasualtySeverityScore,  -- Will be updated later
    0 as AvgCasualtiesPerVehicle -- Will be updated later
FROM (
    -- Deduplicate staging collision data
    SELECT 
        accident_index,
        [date],
        [time],
        number_of_vehicles,
        weather_conditions,
        road_type,
        road_surface_conditions,
        junction_detail,
        local_authority_ons_district,
        longitude,
        latitude,
        ROW_NUMBER() OVER (
            PARTITION BY accident_index 
            ORDER BY 
                CASE WHEN [date] IS NOT NULL THEN 0 ELSE 1 END,  -- Prefer non-null dates
                CASE WHEN [time] IS NOT NULL THEN 0 ELSE 1 END,  -- Prefer non-null times
                CASE WHEN number_of_vehicles IS NOT NULL THEN 0 ELSE 1 END, -- Prefer non-null vehicle counts
                accident_index
        ) as rn
    FROM Staging_Collision
    WHERE accident_index IS NOT NULL
) deduped_sc
    INNER JOIN Dim_Date dd ON dd.[Date] = deduped_sc.[date]
    INNER JOIN Dim_Time dt ON dt.[Time] = deduped_sc.[time]
    INNER JOIN Dim_Coordinate dc ON (
        dc.Longitude = deduped_sc.longitude
        AND dc.Latitude = deduped_sc.latitude
    )
    INNER JOIN Dim_Location loc ON (
        loc.ONS_DistrictID = deduped_sc.local_authority_ons_district
        AND loc.CoordinateKey = dc.CoordinateKey
    )
    INNER JOIN Dim_RoadConditions drc ON (
        drc.RoadTypeID = deduped_sc.road_type
        AND drc.RoadSurfaceConditionID = deduped_sc.road_surface_conditions
        AND drc.JunctionDetailID = deduped_sc.junction_detail
    )
WHERE deduped_sc.rn = 1  -- Only take first occurrence of each accident
    AND deduped_sc.accident_index NOT IN (SELECT AccidentIndex FROM Fact_Accident);

-- Load to Fact Casulty


INSERT INTO Fact_Casualty (
    AccidentIndex,
    CasualtyReference,
    VehicleTypeID,
    CasualtyClassID,
    GenderID,
    AgeBandID,
    CasualtySeverityID,
    AgeOfCasualty,
    SeverityWeight,
    AgeRiskScore
)
SELECT 
    deduped_cas.accident_index,
    deduped_cas.casualty_reference,
    COALESCE(valid_veh.vehicle_type, 
             (SELECT MIN(VehicleTypeID) FROM Dim_Vehicle WHERE VehicleTypeID >= 90), -- Use default unknown vehicle
             99) as VehicleTypeID,
    deduped_cas.casualty_class,
    CASE 
        WHEN deduped_cas.sex_of_casualty IN (1, 2) THEN deduped_cas.sex_of_casualty
        ELSE -1  -- Unknown gender
    END as GenderID,
    CASE 
        WHEN deduped_cas.age_band_of_casualty BETWEEN 1 AND 11 THEN deduped_cas.age_band_of_casualty
        ELSE -1  -- Unknown age band
    END as AgeBandID,
    deduped_cas.casualty_severity,
    ISNULL(deduped_cas.age_of_casualty, 0) as AgeOfCasualty,
    -- Severity weight (Fatal=3, Serious=2, Slight=1)
    CASE deduped_cas.casualty_severity
        WHEN 1 THEN 3  -- Fatal
        WHEN 2 THEN 2  -- Serious
        WHEN 3 THEN 1  -- Slight
        ELSE 1
    END as SeverityWeight,
    0 as AgeRiskScore
FROM (
    -- Properly deduplicate casualties first
    SELECT 
        accident_index,
        casualty_reference,
        casualty_class,
        sex_of_casualty,
        age_band_of_casualty,
        casualty_severity,
        age_of_casualty,
        ROW_NUMBER() OVER (
            PARTITION BY accident_index, casualty_reference 
            ORDER BY 
                CASE WHEN casualty_severity IS NOT NULL THEN 0 ELSE 1 END,  -- Prefer non-null severity
                CASE WHEN age_of_casualty IS NOT NULL THEN 0 ELSE 1 END,    -- Prefer non-null age
                CASE WHEN sex_of_casualty IS NOT NULL THEN 0 ELSE 1 END,    -- Prefer non-null gender
                accident_index, 
                casualty_reference
        ) as rn
    FROM Staging_Casualty
    WHERE accident_index IS NOT NULL AND casualty_reference IS NOT NULL
) deduped_cas
    INNER JOIN Fact_Accident fa ON fa.AccidentIndex = deduped_cas.accident_index  -- Only process casualties for loaded accidents
    LEFT JOIN (
        -- Get vehicles with valid VehicleTypeID that exist in Dim_Vehicle
        SELECT DISTINCT 
            sv.accident_index,
            sv.vehicle_reference,
            sv.vehicle_type
        FROM Staging_Vehicle sv
        INNER JOIN Dim_Vehicle dv ON dv.VehicleTypeID = sv.vehicle_type  -- Only valid vehicle types
        WHERE sv.accident_index IS NOT NULL AND sv.vehicle_reference IS NOT NULL
    ) valid_veh ON (
        valid_veh.accident_index = deduped_cas.accident_index
        AND valid_veh.vehicle_reference = deduped_cas.casualty_reference
    )
WHERE deduped_cas.rn = 1  -- Only take first occurrence of each casualty
    AND NOT EXISTS (
        SELECT 1 FROM Fact_Casualty fc
        WHERE fc.AccidentIndex = deduped_cas.accident_index
            AND fc.CasualtyReference = deduped_cas.casualty_reference
    )
    -- Only insert if we have a valid VehicleTypeID
    AND (valid_veh.vehicle_type IS NOT NULL 
         OR EXISTS (SELECT 1 FROM Dim_Vehicle WHERE VehicleTypeID >= 90));



-- Update fact accident 
UPDATE fa
SET 
    TotalCasualties = ISNULL(casualty_stats.total_casualties, 0),
    FatalCasualties = ISNULL(casualty_stats.fatal_count, 0),
    SeriousCasualties = ISNULL(casualty_stats.serious_count, 0),
    SlightCasualties = ISNULL(casualty_stats.slight_count, 0),
    CasualtySeverityScore = (ISNULL(casualty_stats.fatal_count, 0) * 3 + ISNULL(casualty_stats.serious_count, 0) * 2 + ISNULL(casualty_stats.slight_count, 0) * 1),
    AvgCasualtiesPerVehicle = CASE 
        WHEN fa.NumberOfVehicles > 0 THEN CAST(ISNULL(casualty_stats.total_casualties, 0) AS DECIMAL(5,2)) / fa.NumberOfVehicles
        ELSE 0
    END
FROM Fact_Accident fa
    LEFT JOIN (
        -- Count casualties from the properly deduplicated Fact_Casualty table
        SELECT 
            AccidentIndex,
            COUNT(*) as total_casualties,
            SUM(CASE WHEN CasualtySeverityID = 1 THEN 1 ELSE 0 END) as fatal_count,
            SUM(CASE WHEN CasualtySeverityID = 2 THEN 1 ELSE 0 END) as serious_count,
            SUM(CASE WHEN CasualtySeverityID = 3 THEN 1 ELSE 0 END) as slight_count
        FROM Fact_Casualty
        GROUP BY AccidentIndex
    ) casualty_stats ON casualty_stats.AccidentIndex = fa.AccidentIndex;


-- Update Age Risk Score trong fact casualty 
WITH SeverityStats AS (
    SELECT 
        AgeBandID,
        COUNT(*) AS Total_Cases,
        SUM(CASE WHEN CasualtySeverityID = 1 THEN 1 ELSE 0 END) AS Fatal_Count,
        SUM(CASE WHEN CasualtySeverityID = 2 THEN 1 ELSE 0 END) AS Serious_Count,
        SUM(CASE WHEN CasualtySeverityID = 3 THEN 1 ELSE 0 END) AS Slight_Count
    FROM Fact_Casualty
    GROUP BY AgeBandID
)
, Rates AS (
    SELECT
        AgeBandID,
        Total_Cases,
        Fatal_Count,
        Serious_Count,
        Slight_Count,
        -- tỷ lệ %
        CAST(Fatal_Count * 100.0 / NULLIF(Total_Cases,0) AS DECIMAL(10,3))   AS Fatal_Rate,
        CAST(Serious_Count * 100.0 / NULLIF(Total_Cases,0) AS DECIMAL(10,3)) AS Serious_Rate,
        CAST((Fatal_Count + Serious_Count) * 100.0 / NULLIF(Total_Cases,0) AS DECIMAL(10,3)) AS Severe_Rate,
        -- weighted raw score
        CAST((Fatal_Count * 3.0 + Serious_Count * 2.0 + Slight_Count * 1.0) / NULLIF(Total_Cases,0) AS DECIMAL(10,4)) AS Weighted_Score,
        -- fatal-focused raw weight
        CAST(Fatal_Count * 100.0 / NULLIF(Total_Cases,0) * 2 + Serious_Count * 100.0 / NULLIF(Total_Cases,0) AS DECIMAL(10,3)) AS Fatal_Weight
    FROM SeverityStats
)
, MaxValues AS (
    SELECT
        MAX(Severe_Rate)        AS Max_Severe_Rate,
        MAX(Weighted_Score)     AS Max_Weighted_Score,
        MAX(Fatal_Weight)       AS Max_Fatal_Weight
    FROM Rates
)
, FinalScores AS (
    SELECT
        r.AgeBandID,
        -- 3 loại Danger Score, làm tròn 1 chữ số thập phân
        ROUND(r.Severe_Rate   / m.Max_Severe_Rate   * 100, 1) AS Danger_Score_Basic,
        ROUND(r.Weighted_Score/ m.Max_Weighted_Score* 100, 1) AS Danger_Score_Weighted,
        ROUND(r.Fatal_Weight  / m.Max_Fatal_Weight  * 100, 1) AS Danger_Score_Fatal_Focus
    FROM Rates r
    CROSS JOIN MaxValues m
)
-- 5. Cập nhật lại AgeRiskScore trong Fact_Casualty
UPDATE fc
SET fc.AgeRiskScore = fs.Danger_Score_Basic
FROM Fact_Casualty fc
INNER JOIN FinalScores fs
    ON fc.AgeBandID = fs.AgeBandID;


