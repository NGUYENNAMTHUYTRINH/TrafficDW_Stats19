# UK Accident Data Warehouse Project

## Overview

This project implements a comprehensive **UK Road Accident Data Warehouse** designed to analyze and report on UK road safety statistics. The system integrates data from the UK Department for Transport's STATS19 road casualty dataset, providing multi-dimensional analysis capabilities for collision, casualty, and vehicle data across 2023.

The data warehouse employs a **snowflake schema architecture** optimized for analytical queries and reporting, enabling stakeholders to derive insights into road safety patterns, accident trends, and risk factors across different dimensions such as time, location, weather conditions, and vehicle types.

## Architecture & Design



### Data Warehouse Schema

The project implements a **snowflake schema** with the following components:

#### Fact Tables
- **`Fact_Accident`** - Primary fact table containing accident-level metrics
  - Accident details, casualty counts by severity
  - Calculated measures: severity scores, casualties per vehicle
- **`Fact_Casualty`** - Detailed casualty information linked to accidents
  - Individual casualty records with demographic and severity data
  - Risk scoring and age-based analysis metrics

#### Dimension Tables
- **`Dim_Date`** - Temporal dimension with hierarchical date attributes
- **`Dim_Time`** - Time-of-day dimension with period classifications
- **`Dim_Location`** - Geographic hierarchy linking coordinates to ONS districts
- **`Dim_Coordinate`** - Precise latitude/longitude positioning
- **`Dim_ONS_District`** - UK Office for National Statistics district codes
- **`Dim_WeatherConditions`** - Weather and environmental conditions
- **`Dim_RoadConditions`** - Composite road infrastructure attributes
- **`Dim_RoadType`** - Road classification and types
- **`Dim_RoadSurfaceCondition`** - Surface conditions (dry, wet, ice, etc.)
- **`Dim_JunctionDetail`** - Junction and intersection details
- **`Dim_Vehicle`** - Vehicle types and classifications
- **`Dim_CasualtyClass`** - Casualty role (driver, passenger, pedestrian)
- **`Dim_Gender`** - Gender demographics
- **`Dim_AgeBand`** - Age group classifications
- **`Dim_CasualtySeverity`** - Severity levels (fatal, serious, slight)

### Entity Relationship Diagram
The complete schema diagram is available at `docs/Schema.png`

## Technology Stack

- **Database Platform**: Microsoft SQL Server
- **ETL Processing**: SQL Server Integration Services (SSIS)
- **Analytics Engine**: SQL Server Analysis Services (SSAS)
- **Reporting**: Power BI Desktop
- **Query Language**: MDX (Multidimensional Expressions)
- **Development Environment**: Visual Studio with SQL Server Data Tools (SSDT)

## Project Structure

```
uk_accident_dw/
├── analysis/                           # Analytical components
│   ├── mdx/                           # MDX queries and SSAS definitions
│   │   ├── mdxquery.mdx              # Complex analytical queries
│   │   └── uk_accident_dwh.xmla      # SSAS data source definition
│   └── powerbi/                      # Business Intelligence reports
│       └── report.pbix               # Power BI dashboard
├── data/                             # Source data files
│   ├── casualty-2023.csv            # UK casualty statistics 2023
│   ├── collision-2023.csv           # UK collision data 2023
│   ├── vehicle-2023.csv             # UK vehicle data 2023
│   ├── uk_onscode.xlsx              # ONS district mapping
│   ├── stats19.pdf                  # Data specification document
│   ├── jan-feb/                     # Subset data for testing
│   └── raw/                         # Original unprocessed files
├── database_etl/                    # Database and ETL scripts
│   ├── database.sql                 # Database schema creation
│   ├── etl-ssis.sql                 # Manual ETL procedures
│   └── query.sql                    # Data validation queries
├── docs/                            # Documentation
│   ├── Schema.png                   # Entity relationship diagram
│   ├── Nhom2_BaoCaoCuoiKi_DTWH.docx # Final project report (Vietnamese)
│   └── stats19.pdf                  # UK STATS19 data specification
├── ssas/                            # SQL Server Analysis Services
│   ├── ssas.dwproj                  # SSAS project file
│   ├── UkAccidentDwh.cube          # OLAP cube definition
│   ├── Uk Accident Dwh.ds          # Data source connection
│   ├── Uk Accident Dwh.dsv         # Data source view
│   ├── Dim*.dim                     # Dimension definitions
│   └── bin/                         # Compiled SSAS database
└── ssis/                            # SQL Server Integration Services
    ├── ssis.dtproj                  # SSIS project file
    ├── LoadDataToDW.dtsx            # Main ETL package
    ├── LoadDataToStaging.dtsx       # Staging area ETL
    ├── Project.params               # Project parameters
    └── bin/                         # Compiled SSIS packages
```

## ETL Process Flow

### 1. Data Extraction
- **Source Systems**: UK STATS19 CSV files (collision, casualty, vehicle)
- **Reference Data**: ONS district codes from Excel workbook
- **Data Volume**: 100,000+ collision records, 150,000+ casualty records

### 2. Data Transformation
- **Data Quality**: Deduplication, null value handling, data type conversions
- **Business Rules**: Calculated measures, risk scoring algorithms
- **Dimension Processing**: Hierarchical attribute creation, surrogate key generation
- **Data Validation**: Referential integrity checks, business rule validation

### 3. Data Loading
- **Staging Area**: Temporary storage for data cleansing and validation
- **Dimension Loading**: Type 1 slowly changing dimensions
- **Fact Loading**: Incremental loading with measure calculations
- **Index Optimization**: Performance optimization for analytical queries

### ETL Package Details
- **`LoadDataToStaging.dtsx`**: Extracts raw data into staging tables
- **`LoadDataToDW.dtsx`**: Transforms and loads data into snowflake schema

## Analytical Capabilities

### SSAS Cube Features
- **Multi-dimensional Analysis**: Cross-tabular reporting across all dimensions
- **Calculated Measures**: Risk scores, rates, percentages, growth metrics
- **Time Intelligence**: Year-over-year analysis, moving averages, trend analysis
- **Hierarchical Drilling**: Date hierarchies, geographic hierarchies

```

### Key Performance Indicators (KPIs)
- **Total Casualties**: Aggregate casualty counts across all severity levels
- **Fatality Rate**: Percentage of fatal casualties by geographic region
- **Accident Density**: Accidents per capita by district
- **Seasonal Trends**: Monthly and quarterly accident patterns
- **Peak Hour Analysis**: Rush hour vs off-peak accident comparison
- **Weather Impact**: Correlation between weather conditions and accident severity

## Setup & Installation

### Prerequisites
- Microsoft SQL Server 2019 or later
- SQL Server Integration Services (SSIS)
- SQL Server Analysis Services (SSAS) 
- Visual Studio 2019+ with SQL Server Data Tools (SSDT)
- Power BI Desktop (optional, for reports)

### Installation Steps

1. **Database Setup**
   ```powershell
   # Execute database creation script
   sqlcmd -S <server_name> -i "database_etl/database.sql"
   ```

2. **Configure SSIS Project**
   - Open `ssis/ssis.sln` in Visual Studio
   - Update connection strings in `Project.params`
   - Set `InputFilePath` parameter to your data directory

3. **Execute ETL Process**
   - Deploy SSIS project to SQL Server
   - Execute `LoadDataToStaging.dtsx` first
   - Then execute `LoadDataToDW.dtsx`

4. **Deploy SSAS Cube**
   - Open `ssas/ssas.sln` in Visual Studio
   - Configure data source connection in `Uk Accident Dwh.ds`
   - Deploy and process the cube

5. **Validate Installation**
   ```sql
   -- Check data load results
   SELECT 
       'Accidents' as TableName, COUNT(*) as RecordCount 
   FROM Fact_Accident
   UNION ALL
   SELECT 
       'Casualties', COUNT(*) 
   FROM Fact_Casualty;
   ```

### Configuration Parameters
- **Data Path**: Update `InputFilePath` in SSIS project parameters
- **Database Connection**: Configure server and database names
- **SSAS Server**: Set Analysis Services deployment target

## Data Sources & Specifications

### Primary Data Sources
- **UK STATS19 Data**: Department for Transport road casualty statistics
- **ONS Geographic Codes**: Office for National Statistics district mapping
- **Coverage Period**: Calendar year 2023
- **Geographic Scope**: England, Scotland, Wales

### Data Quality Metrics
- **Completeness**: >95% for core attributes
- **Accuracy**: Validated against source system totals
- **Consistency**: Standardized coding across all dimensions
- **Timeliness**: Monthly data refresh capability

## Performance Optimization

### Database Optimization
- **Indexing Strategy**: Clustered indexes on fact table keys
- **Partitioning**: Date-based partitioning for large fact tables
- **Compression**: Page compression on historical data
- **Statistics**: Auto-update statistics enabled

### SSAS Optimization
- **Aggregation Design**: Automated aggregation optimization
- **Partition Strategy**: Monthly partitions for fact data
- **Processing**: Incremental processing for dimension updates
- **Memory Management**: Optimized for multi-user access

## Documentation

- **Technical Documentation**: Complete schema documentation in `docs/`
- **User Guide**: Business user guide for analytical queries
- **MDX Reference**: Sample queries with explanations
- **Deployment Guide**: Step-by-step installation instructions

## Contributing

This is an academic project for the Data Warehouse course at University. For questions or clarifications, please refer to the project documentation or contact the development team.

## License

This project is developed for educational purposes as part of a university Data Warehouse course. All data sources are publicly available UK government datasets.

---

**Project Team**: Group 2 - Data Warehouse Course HK6
**Institution**: University Data Warehouse Program
**Academic Year**: 2024-2025 