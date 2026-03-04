-- Create and initialize UK Accident Data Warehouse


CREATE DATABASE uk_accident_dwh;
GO
USE uk_accident_dwh;
GO

-- =============================
-- Dimension Tables
-- =============================
CREATE TABLE Dim_Date (
    DateID INT PRIMARY KEY, 
    [Date] DATE NOT NULL,
    [Day] INT NOT NULL,
    DayOfWeek INT NOT NULL,
    DayName VARCHAR(10) NOT NULL,
    WeekOfYear INT NOT NULL,
    [Month] INT NOT NULL,
    MonthName VARCHAR(10) NOT NULL,
    [Quarter] INT NOT NULL,
    [Year] SMALLINT NOT NULL,
    IsWeekend BIT NOT NULL
);

-- Time dimension
CREATE TABLE Dim_Time (
    TimeID INT PRIMARY KEY,
    [Time] TIME NOT NULL,
    [Hour] INT NOT NULL,
	[Minute] INT NOT NULL,
    TimePeriod VARCHAR(20) NOT NULL 
);

CREATE TABLE Dim_ONS_District (
    ONS_DistrictID VARCHAR(20) PRIMARY KEY,
    DistrictName VARCHAR(255) 
);

CREATE TABLE Dim_Coordinate (
    CoordinateKey    INT IDENTITY(1,1) PRIMARY KEY,
    Longitude        FLOAT   NOT NULL,
    Latitude         FLOAT   NOT NULL,
);

CREATE TABLE Dim_Location (
    LocationID       INT IDENTITY(1,1) PRIMARY KEY,
    ONS_DistrictID   VARCHAR(20) NOT NULL
      FOREIGN KEY REFERENCES Dim_ONS_District(ONS_DistrictID),
    CoordinateKey    INT NOT NULL
      FOREIGN KEY REFERENCES Dim_Coordinate(CoordinateKey)
);


-- Weather conditions dimension
CREATE TABLE Dim_WeatherConditions (
    WeatherConditionID INT PRIMARY KEY,
    WeatherConditionDescription VARCHAR(100) NOT NULL
);

-- Road type dimension
CREATE TABLE Dim_RoadType (
    RoadTypeID INT PRIMARY KEY,
    RoadTypeDescription VARCHAR(100) NOT NULL
);

-- Road surface conditions dimension
CREATE TABLE Dim_RoadSurfaceCondition (
    RoadSurfaceConditionID INT PRIMARY KEY,
    RoadSurfaceConditionDescription VARCHAR(100) NOT NULL
);

-- Junction detail dimension
CREATE TABLE Dim_JunctionDetail (
    JunctionDetailID INT PRIMARY KEY,
    JunctionDetailDescription VARCHAR(100) NOT NULL
);

-- Road conditions (combination) dimension
CREATE TABLE Dim_RoadConditions (
    RoadConditionID INT IDENTITY(1,1) PRIMARY KEY,
    RoadTypeID INT NOT NULL,
    RoadSurfaceConditionID INT NOT NULL,
    JunctionDetailID INT NOT NULL,
    CONSTRAINT FK_RdCond_RdType FOREIGN KEY (RoadTypeID) REFERENCES Dim_RoadType(RoadTypeID),
    CONSTRAINT FK_RdCond_Surface FOREIGN KEY (RoadSurfaceConditionID) REFERENCES Dim_RoadSurfaceCondition(RoadSurfaceConditionID),
    CONSTRAINT FK_RdCond_Junc FOREIGN KEY (JunctionDetailID) REFERENCES Dim_JunctionDetail(JunctionDetailID)
);

-- Vehicle dimension
CREATE TABLE Dim_Vehicle (
    VehicleTypeID INT PRIMARY KEY,
    VehicleTypeDescription VARCHAR(100) NOT NULL,
);

-- Casualty class dimension
CREATE TABLE Dim_CasualtyClass (
    CasualtyClassID INT PRIMARY KEY,
    CasualtyClassDescription VARCHAR(50) NOT NULL
);

-- Gender dimension
CREATE TABLE Dim_Gender (
    GenderID INT PRIMARY KEY,
    GenderDescription VARCHAR(20) NOT NULL
);

-- Age band dimension
CREATE TABLE Dim_AgeBand (
    AgeBandID INT PRIMARY KEY,
    AgeBandDescription VARCHAR(50) NOT NULL
);

-- Casualty severity dimension
CREATE TABLE Dim_CasualtySeverity (
    CasualtySeverityID INT PRIMARY KEY,
    CasualtySeverityDescription VARCHAR(50) NOT NULL
);

-- =============================
-- Fact Tables
-- =============================

-- Accident fact
CREATE TABLE Fact_Accident (
    AccidentIndex VARCHAR(13) PRIMARY KEY,
    DateID INT NOT NULL,
    TimeID INT NOT NULL,
	LocationID INT NOT NULL,
    WeatherConditionID INT NOT NULL,
    RoadConditionID INT NOT NULL,
    NumberOfVehicles INT NOT NULL,
    TotalCasualties SMALLINT NOT NULL,
    FatalCasualties SMALLINT NOT NULL,
    SeriousCasualties SMALLINT NOT NULL,
    SlightCasualties SMALLINT NOT NULL,
    -- Calculated metrics
    CasualtySeverityScore INT NOT NULL,
    AvgCasualtiesPerVehicle DECIMAL(5,2) NOT NULL,
	FOREIGN KEY (LocationID) REFERENCES Dim_Location(LocationID),
    CONSTRAINT FK_Acc_Date FOREIGN KEY (DateID) REFERENCES Dim_Date(DateID),
    CONSTRAINT FK_Acc_Time FOREIGN KEY (TimeID) REFERENCES Dim_Time(TimeID),
    CONSTRAINT FK_Acc_Weather FOREIGN KEY (WeatherConditionID) REFERENCES Dim_WeatherConditions(WeatherConditionID),
    CONSTRAINT FK_Acc_RdCond FOREIGN KEY (RoadConditionID) REFERENCES Dim_RoadConditions(RoadConditionID)
);

-- Casualty fact
CREATE TABLE Fact_Casualty (
    AccidentIndex VARCHAR(13) NOT NULL,
    CasualtyReference INT NOT NULL,
    VehicleTypeID INT NOT NULL,
    CasualtyClassID INT NOT NULL,
    GenderID INT NOT NULL,
    AgeBandID INT NOT NULL,
    CasualtySeverityID INT NOT NULL,
    AgeOfCasualty SMALLINT NOT NULL,
    SeverityWeight INT NOT NULL,
    AgeRiskScore DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (AccidentIndex, CasualtyReference),
    CONSTRAINT FK_Cas_Acc FOREIGN KEY (AccidentIndex) REFERENCES Fact_Accident(AccidentIndex),
    CONSTRAINT FK_Cas_Vehicle FOREIGN KEY (VehicleTypeID) REFERENCES Dim_Vehicle(VehicleTypeID),
    CONSTRAINT FK_Cas_Class FOREIGN KEY (CasualtyClassID) REFERENCES Dim_CasualtyClass(CasualtyClassID),
    CONSTRAINT FK_Cas_Gender FOREIGN KEY (GenderID) REFERENCES Dim_Gender(GenderID),
    CONSTRAINT FK_Cas_AgeBand FOREIGN KEY (AgeBandID) REFERENCES Dim_AgeBand(AgeBandID),
    CONSTRAINT FK_Cas_Sev FOREIGN KEY (CasualtySeverityID) REFERENCES Dim_CasualtySeverity(CasualtySeverityID)
);


-- Insert sample dimension data
INSERT INTO Dim_RoadType (RoadTypeID, RoadTypeDescription) VALUES
(1, 'Roundabout'),
(2, 'One way street'),
(3, 'Dual carriageway'),
(6, 'Single carriageway'),
(7, 'Slip road'),
(9, 'Unknown');


INSERT INTO Dim_WeatherConditions (WeatherConditionID, WeatherConditionDescription) VALUES
(1, 'Fine without high winds'),
(2, 'Raining without high winds'),
(3, 'Snowing without high winds'),
(4, 'Fine with high winds'),
(5, 'Raining with high winds'),
(6, 'Snowing with high winds'),
(7, 'Fog or mist — if hazard'),
(8, 'Other'),
(9, 'Unknown');

-- Road Surface Conditions (from raw codes)
INSERT INTO Dim_RoadSurfaceCondition (RoadSurfaceConditionID, RoadSurfaceConditionDescription) VALUES
(1, 'Dry'),
(2, 'Wet / Damp'),
(3, 'Snow'),
(4, 'Frost / Ice'),
(5, 'Flood (surface water over 3cm deep)'),
(-1, 'Unknown');

INSERT INTO Dim_JunctionDetail (JunctionDetailID, JunctionDetailDescription) VALUES
(0, 'Not at or within 20 metres of junction'),
(1, 'Roundabout'),
(2, 'Mini roundabout'),
(3, 'T or staggered junction'),
(5, 'Slip road'),
(6, 'Crossroads'),
(7, 'Junction more than four arms (not RAB)'),
(8, 'Using private drive or entrance'),
(9, 'Other junction');


-- Vehicle Types
INSERT INTO Dim_Vehicle (VehicleTypeID, VehicleTypeDescription) VALUES
(1, 'Pedal cycle'),
(2, 'M/cycle 50cc and under'),
(3, 'M/cycle over 50cc and up to 125cc'),
(4, 'M/cycle over 125cc and up to 500cc'),
(5, 'Motorcycle over 500cc'),
(8, 'Taxi / Private hire car'),
(9, 'Car'),
(10, 'Minibus (8-16 passenger seats)'),
(11, 'Bus or coach (17 or more passenger seats)'),
(17, 'Agricultural vehicle'),
(19, 'Van - Goods vehicle 3.5 tonnes mgw and under'),
(20, 'Goods vehicle over 3.5 tonnes mgw and under 7.5 tonnes mgw'),
(21, 'Goods vehicle 7.5 tonnes mgw & over'),
(97, 'Motorcycle - cc unknown'),
(98, 'Goods vehicle - unknown weight');

-- Casualty Class
INSERT INTO Dim_CasualtyClass (CasualtyClassID, CasualtyClassDescription) VALUES
(1, 'Driver/Rider'),
(2, 'Veh./pillion Passenger'),
(3, 'Pedestrian');

-- Casualty Severity
INSERT INTO Dim_CasualtySeverity (CasualtySeverityID, CasualtySeverityDescription) VALUES
(1, 'Fatal'),
(2, 'Serious'),
(3, 'Slight');

-- Gender
INSERT INTO Dim_Gender (GenderID, GenderDescription) VALUES
(1, 'Male'),
(2, 'Female'),
(-1, 'Unknown');

-- Age Band
INSERT INTO Dim_AgeBand (AgeBandID, AgeBandDescription) VALUES
(1, '0 - 5'),
(2, '6 - 10'),
(3, '11 - 15'),
(4, '16 - 20'),
(5, '21 - 25'),
(6, '26 - 35'),
(7, '36 - 45'),
(8, '46 - 55'),
(9, '56 - 65'),
(10, '66 - 75'),
(11, 'Over 75'),
(-1, 'Unknown');

-- Staging table for collision data
CREATE TABLE Staging_Collision (
    accident_index VARCHAR(13) NOT NULL,
    [date] DATE,
    [time] TIME,
    number_of_vehicles SMALLINT,
    number_of_casualties SMALLINT,
    weather_conditions SMALLINT,
    road_type SMALLINT,
    road_surface_conditions SMALLINT,
    junction_detail SMALLINT,
	local_authority_ons_district VARCHAR(20),
    longitude FLOAT,
    latitude FLOAT,
);

-- Staging table for casualty data
CREATE TABLE Staging_Casualty (
    accident_index VARCHAR(13) NOT NULL,
    casualty_reference INT,
    casualty_class INT,
    sex_of_casualty SMALLINT,
    age_of_casualty SMALLINT,
    age_band_of_casualty SMALLINT,
    casualty_severity SMALLINT 
);

-- Staging table for vehicle data (minimal - only for casualty vehicle type lookup)
CREATE TABLE Staging_Vehicle (
    accident_index VARCHAR(13) NOT NULL,
    vehicle_reference INT,
    vehicle_type SMALLINT 
);


