-- Data Verification
--How many extra rows do I have?
SELECT COUNT(*) FROM treatment_information
WHERE record_ID = '';

--Delete extra rows
DELETE from treatment_information WHERE record_ID = '';

--How is Age stored?
SELECT typeof(Age) FROM patient_information
LIMIT 5;

--Verify Date Type
SELECT visit_date FROM visit_information
LIMIT 5;

-- Exploratory Queries
--Exploratory Question: How many children visited the hospital in Q2 of 2023?
SELECT visit_information.visit_date FROM visit_information
JOIN patient_information ON visit_information.Record_ID = patient_information.Record_ID
WHERE SUBSTR(visit_information.Visit_Date,7,4) = '2023' AND SUBSTR(visit_information.Visit_Date,1,2) BETWEEN '04' AND '06'
AND patient_information.Age_Range = 'Child'
ORDER BY visit_information.Record_ID ASC;

--Exploratory Question: How many child visits occurred in Q4 of 2023?
SELECT visit_information.visit_date FROM visit_information
JOIN patient_information ON visit_information.Record_ID = patient_information.Record_ID
WHERE SUBSTR(visit_information.Visit_Date,7,4) = '2023' AND SUBSTR(visit_information.Visit_Date,1,2) BETWEEN '10' AND '12'
AND patient_information.Age_Range = 'Child'
ORDER BY visit_information.Record_ID ASC;

--Exploratory Question: How many child visits occurred in Q2 of 2024?
SELECT visit_information.visit_date FROM visit_information
JOIN patient_information ON visit_information.Record_ID = patient_information.Record_ID
WHERE SUBSTR(visit_information.Visit_Date,7,4) = '2024' AND SUBSTR(visit_information.Visit_Date,1,2) BETWEEN '04' AND '06'
AND patient_information.Age_Range = 'Child'
ORDER BY visit_information.Record_ID ASC;

--Exploratory Question: How many teen visits occurred in Q2 of 2023?
SELECT visit_information.visit_date FROM visit_information
JOIN patient_information ON visit_information.Record_ID = patient_information.Record_ID
WHERE SUBSTR(visit_information.Visit_Date,7,4) = '2023' AND SUBSTR(visit_information.Visit_Date,1,2) BETWEEN '04' AND '06'
AND patient_information.Age_Range = 'Teen'
ORDER BY visit_information.Record_ID ASC;

--Exploratory Question: Which were the shortest and longest stays in each department?
--1)Find relevant fields
SELECT Record_ID,Length_of_Stay,Department FROM visit_information
GROUP BY Department;
--2)Find minimum for each department
SELECT MIN(LENGTH_of_Stay),Record_ID,Length_of_Stay,Department FROM visit_information
WHERE TRIM(Length_of_Stay) <> ''
GROUP BY (Department);

--Data Cleaning: Fix Capitalization Problem
UPDATE visit_information SET Department = UPPER(TRIM(Department));
UPDATE treatment_information SET Department = UPPER(TRIM(Department));

--2)Find maximum for each department
SELECT record_ID,MAX (Length_of_Stay),Department FROM visit_information
WHERE TRIM(Length_of_Stay) <> ''
GROUP BY (Department);

--Exploratory Question: How many patients came to the cardiology and neurology departments and how do their ages differ?
--1) Total number of Cardiology and Neurology patients
SELECT Department,COUNT(Department) FROM visit_information
WHERE Department LIKE 'CARD%' OR Department LIKE 'NEURO%'
GROUP BY Department;
--2) Average age of Cardiology and Neurology comparison
SELECT visit_information.Record_ID,visit_information.Department,COUNT(visit_information.Department),AVG(patient_information.Age) FROM visit_information
JOIN patient_information ON patient_information.Record_ID = visit_information.record_ID
WHERE Department LIKE 'CARD%' OR Department LIKE 'NEURO%'
GROUP BY Department;

-- Business Queries
--Business Question 1: How did the average length of stays differ across age groups when a bed was required, in 2024?
--1)Find the visits where a bed was required and categorize it by age range
SELECT patient_information.Record_ID,patient_information.Visit_Date,treatment_information.Bed_Required,patient_information.Age_Range,patient_information.Length_of_Stay FROM patient_information
JOIN treatment_information ON treatment_information.Record_ID = patient_information.Record_ID
WHERE Bed_Required = 'Yes'
GROUP BY patient_information.Age_Range
LIMIT 5;

--2)Filter for 2024 only and find the average length of these visits based on age categories for comparison
SELECT patient_information.Record_ID,treatment_information.Bed_Required,patient_information.Age_Range,AVG(patient_information.Length_of_Stay) FROM patient_information
JOIN treatment_information ON treatment_information.Record_ID = patient_information.Record_ID
WHERE Bed_Required = 'Yes'
AND SUBSTR(patient_information.Visit_Date,7,4) = '2024'
GROUP BY patient_information.Age_Range;

--3)Order it by age, with blank Ages on the bottom
SELECT patient_information.Record_ID,treatment_information.Bed_Required,patient_information.Age_Range,AVG(patient_information.Length_of_Stay) FROM patient_information
JOIN treatment_information ON treatment_information.Record_ID = patient_information.Record_ID
WHERE Bed_Required = 'Yes'
AND SUBSTR(patient_information.Visit_Date,7,4) = '2024'
GROUP BY patient_information.Age_Range
ORDER BY CASE patient_information.Age_Range
WHEN 'Child' THEN 1
WHEN 'Teen' THEN 2
WHEN 'Adult' THEN 3
WHEN 'Senior' THEN 4
ELSE 5 END;

--Business Question 2: How many ventilators were required during monsoon season (July, August and September) compared to the non-monsoon season quarterly average?
--Test my hypothesis that ventilators are used less than oxygen
SELECT COUNT(CASE WHEN Ventilator_Required = 'Yes' THEN 1 END) AS 'VENTILATOR USED',COUNT(CASE WHEN Oxygen_Required = 'Yes' THEN 2 END) AS 'OXYGEN USED'
FROM treatment_information;

--1)Organize my table
SELECT Ventilator_Required,visit_date FROM treatment_information
LIMIT 5;

--2)Find the the instances where ventilators were required and during the monsoon season
SELECT Ventilator_Required,visit_date FROM treatment_information
WHERE Ventilator_Required = 'Yes' AND SUBSTR(visit_date,1,2) BETWEEN '07' AND '09';

--3)Find the ventilators used compared with total visits
SELECT CASE WHEN SUBSTR(visit_date,1,2) BETWEEN '07' AND '09'
     THEN 'Monsoon'
     ELSE 'Non-Monsoon' END AS Season,
COUNT(*) AS 'Total Visits',
COUNT(CASE WHEN Ventilator_Required = 'Yes'
    THEN 1 END) AS 'Ventilators Required',
100.0 * COUNT(CASE WHEN Ventilator_Required = 'Yes'
    THEN 1 END)/COUNT(*) AS "Percentage of Ventilators to Total Visits"
FROM treatment_information
GROUP BY SEASON;

--Business Question 3: Oxygen Cost estimation for the next two years (2025 and 2026) based on 2023 and 2024 usage trajectories, at low, medium and high oxygen cost assumptions.
--1) How much oxygen was used in 2023 and 2024?
SELECT SUM(Oxygen_Units_Used),SUBSTR(Visit_Date,7,4) AS 'Year'
FROM treatment_information
GROUP BY Year;

--2)Business Question:How much oxygen can we assume will be needed in 2025 and 2026 (with a 20% reserve volume)?
--2a)What is the multiple to get from Oxygen_Units_Used in 2023 to 2024, and what is 120% of that number?
SELECT SUM(CASE WHEN SUBSTR(Visit_Date,7,4) = '2023' THEN Oxygen_Units_Used END) AS 'Oxygen Required in 2023',
SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END) AS 'Oxygen Required in 2024',
1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END) AS 'Quotient from 2023 to 2024',
1.2*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END) AS 'For 2025 Calculation'
FROM treatment_information;

--2b)Use the multiple to estimate the amount that will be used in 2025 and 2026
SELECT SUM(CASE WHEN SUBSTR(Visit_Date,7,4) = '2023' THEN Oxygen_Units_Used END) AS 'Oxygen Required in 2023',
SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END) AS 'Oxygen Required in 2024',
SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS'Oxygen Required in 2025',
SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS'Oxygen Required in 2026',
1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END) AS 'Multiplier'
FROM treatment_information;

--2c) Add in a "Safe Reserve" amount needed (20% more) for the hospital for 2025 and 2026
SELECT SUM(CASE WHEN SUBSTR(Visit_Date,7,4) = '2023' THEN Oxygen_Units_Used END)
AS 'Oxygen Required in 2023',
SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END) AS 'Oxygen Required in 2024',
SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS'Oxygen Required in 2025',
SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS'Oxygen Required in 2026',
1.2*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS '2025 Oxygen Purchase Recommendation',
1.2*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS '2026 Oxygen Purchase Recommendation'
FROM treatment_information;

--3) How much would this cost at a low($0.2), medium($1.0) and high($10.0) cost-per-unit estimate?
WITH prices(scenario,price_per_unit) AS (VALUES('low',0.2),('medium',1.0),('high',10.0)),
forecast AS(
SELECT 1.2*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS '2025 Oxygen Purchase Recommendation (In Units)',
1.2*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)*1.0*SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2024' THEN Oxygen_Units_Used END)/SUM(CASE WHEN SUBSTR(Visit_Date,7,4)='2023' THEN Oxygen_Units_Used END)
AS '2026 Oxygen Purchase Recommendation (In Units)'
FROM treatment_information)
SELECT *,"price_per_unit"*"2025 Oxygen Purchase Recommendation (In Units)" AS '2025 Total Price (In Dollars)',
"price_per_unit"*"2026 Oxygen Purchase Recommendation (In Units)" AS '2026 Total Price (In Dollars)'
FROM prices CROSS JOIN forecast;