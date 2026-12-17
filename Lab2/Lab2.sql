-- =====================================================================
--  Regional Airline Operations - MySQL Installation Script
--  Database Fundamentals Course - SQL Lab (Airline Schema)
-- =====================================================================
--  This script creates the full schema (tables, primary keys, foreign
--  keys, and check constraints) and loads a realistic, non-trivial
--  volume of sample data so students can practice all exercises in the
--  SQL Lab documents (Day 1, Day 2, Part 2 Faulty Query Correction, and
--  Part 3 Business Logic Validation) on their own machines.
--
--  HOW TO INSTALL
--  1. Open MySQL Workbench, DBeaver, or the mysql command-line client.
--  2. Run this entire script once, from top to bottom, on a fresh
--     connection (it creates its own database and switches to it).
--     Command line example:
--         mysql -u root -p < regional_airline_operations.sql
--  3. Requires MySQL 8.0.16 or later (needed for CHECK constraints to
--     be enforced, not just parsed). Everything else works on any
--     MySQL 5.7+ / 8.x installation.
--
--  DATA VOLUME NOTE
--  The dataset is split into two clearly labeled blocks:
--    - CORE DATA: identical to the small dataset already documented in
--      the SQL Lab answer keys (Day 1, Day 2, Part 2, Part 3). Do not
--      edit these rows if you want the published answer keys to match
--      exactly.
--    - EXTENDED DATA: a larger set of additional departments,
--      employees, flights, flight assignments, and family members,
--      added purely to give students a realistically sized database
--      to practice on. Extended rows use separate ID ranges and new
--      flight destinations so they do not change any of the counts,
--      totals, or "zero match" cases already documented for the core
--      dataset.
--  Final row counts: Department = 8, Employee = 48, Flight = 27,
--  FlightAssignment = 49, CrewFamilyMember = 22.
-- =====================================================================

DROP DATABASE IF EXISTS RegionalAirlineOperations;
CREATE DATABASE RegionalAirlineOperations
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE RegionalAirlineOperations;

-- =====================================================================
-- SECTION 1: TABLE CREATION
-- =====================================================================
-- Employee and Department reference each other (Employee.DeptID points
-- to Department, and Department.MgrEmpID points back to Employee). This
-- circular dependency is resolved by:
--   1) Creating Department first, without the MgrEmpID foreign key.
--   2) Creating Employee, which can safely reference Department.
--   3) Adding the Department -> Employee foreign key afterwards with
--      ALTER TABLE, once both tables exist.
-- Employee.SuperEmpID is a self-referencing foreign key and can be
-- declared directly inside CREATE TABLE, because MySQL resolves
-- self-references against the table being defined in the same
-- statement.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Department (foreign key to Employee added later, see Section 1b)
-- ---------------------------------------------------------------------
CREATE TABLE Department (
    DeptID          INT             NOT NULL,
    DeptName        VARCHAR(100)    NOT NULL,
    MgrEmpID        INT             NULL,
    MgrStartDate    DATE            NULL,
    CONSTRAINT pk_department PRIMARY KEY (DeptID),
    CONSTRAINT uq_department_name UNIQUE (DeptName)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Employee (self-referencing supervisor + reference to Department)
-- ---------------------------------------------------------------------
CREATE TABLE Employee (
    EmpID           INT             NOT NULL,
    FName           VARCHAR(50)     NOT NULL,
    LName           VARCHAR(50)     NOT NULL,
    BDate           DATE            NULL,
    Address         VARCHAR(150)    NULL,
    Sex             CHAR(1)         NULL,
    Salary          DECIMAL(10,2)   NULL,
    SuperEmpID      INT             NULL,
    DeptID          INT             NULL,
    CONSTRAINT pk_employee PRIMARY KEY (EmpID),
    CONSTRAINT chk_employee_sex CHECK (Sex IN ('M','F')),
    CONSTRAINT chk_employee_salary CHECK (Salary IS NULL OR Salary >= 0),
    CONSTRAINT fk_employee_supervisor
        FOREIGN KEY (SuperEmpID) REFERENCES Employee (EmpID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_employee_department
        FOREIGN KEY (DeptID) REFERENCES Department (DeptID)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- SECTION 1b: Add the deferred Department -> Employee foreign key
-- ---------------------------------------------------------------------
ALTER TABLE Department
    ADD CONSTRAINT fk_department_manager
        FOREIGN KEY (MgrEmpID) REFERENCES Employee (EmpID)
        ON DELETE RESTRICT ON UPDATE CASCADE;

-- ---------------------------------------------------------------------
-- Flight (each flight is controlled by one department)
-- ---------------------------------------------------------------------
CREATE TABLE Flight (
    FlightNo        INT             NOT NULL,
    FlightName      VARCHAR(100)    NOT NULL,
    Origin          VARCHAR(100)    NOT NULL,
    Destination     VARCHAR(100)    NOT NULL,
    DeptID          INT             NOT NULL,
    CONSTRAINT pk_flight PRIMARY KEY (FlightNo),
    CONSTRAINT uq_flight_name UNIQUE (FlightName),
    CONSTRAINT chk_flight_route CHECK (Origin <> Destination),
    CONSTRAINT fk_flight_department
        FOREIGN KEY (DeptID) REFERENCES Department (DeptID)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- FlightAssignment (associative entity: Employee <-> Flight, with the
-- relationship attribute HoursPerWeek)
-- ---------------------------------------------------------------------
CREATE TABLE FlightAssignment (
    EmpID           INT             NOT NULL,
    FlightNo        INT             NOT NULL,
    HoursPerWeek    DECIMAL(5,2)    NOT NULL,
    CONSTRAINT pk_flightassignment PRIMARY KEY (EmpID, FlightNo),
    CONSTRAINT chk_flightassignment_hours CHECK (HoursPerWeek > 0),
    CONSTRAINT fk_flightassignment_employee
        FOREIGN KEY (EmpID) REFERENCES Employee (EmpID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_flightassignment_flight
        FOREIGN KEY (FlightNo) REFERENCES Flight (FlightNo)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- CrewFamilyMember (one-to-many: Employee -> CrewFamilyMember)
-- ---------------------------------------------------------------------
CREATE TABLE CrewFamilyMember (
    FamilyMemberID  INT             NOT NULL AUTO_INCREMENT,
    EmpID           INT             NOT NULL,
    MemberName      VARCHAR(100)    NOT NULL,
    Sex             CHAR(1)         NULL,
    BDate           DATE            NULL,
    CONSTRAINT pk_crewfamilymember PRIMARY KEY (FamilyMemberID),
    CONSTRAINT chk_crewfamilymember_sex CHECK (Sex IN ('M','F')),
    CONSTRAINT fk_crewfamilymember_employee
        FOREIGN KEY (EmpID) REFERENCES Employee (EmpID)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- =====================================================================
-- SECTION 2: CORE DATA
-- (Identical to the dataset already documented in the SQL Lab answer
--  keys. Do not modify these rows.)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 2.1 Departments (core: Operations, Customer Service, Maintenance)
-- MgrEmpID is left NULL for now; it is set after Employee is populated.
-- ---------------------------------------------------------------------
INSERT INTO Department (DeptID, DeptName, MgrEmpID, MgrStartDate) VALUES
    (10, 'Operations',       NULL, NULL),
    (20, 'Customer Service', NULL, NULL),
    (30, 'Maintenance',      NULL, NULL);

-- ---------------------------------------------------------------------
-- 2.2 Employees (core: 8 employees)
-- Inserted in hierarchical order (general manager first) so that every
-- SuperEmpID reference already exists at insert time.
-- ---------------------------------------------------------------------
INSERT INTO Employee (EmpID, FName, LName, BDate, Address, Sex, Salary, SuperEmpID, DeptID) VALUES
    (100201, 'Yasser',  'Adel',    '1968-03-05', '12 Talaat Harb St, Cairo',        'M', 3200.00, NULL,   NULL),
    (100305, 'Mostafa', 'Hassan',  '1975-07-14', '9 Gomhouria St, Giza',            'M', 2400.00, 100201, 10),
    (100420, 'Heba',    'Younis',  '1988-11-02', '27 Al-Nasr Rd, Cairo',            'F', 1500.00, 100305, 10),
    (100512, 'Dalia',   'Kamal',   '1980-09-20', '5 Corniche St, Alexandria',       'F', 2100.00, 100201, 20),
    (100633, 'Ramy',    'Adel',    '1992-04-08', '31 Abu Qir St, Alexandria',       'M', 1200.00, 100512, 20),
    (100714, 'Sherif',  'Naguib',  '1972-01-17', '44 El-Nasr St, Hurghada',         'M', 2600.00, 100201, 30),
    (100825, 'Mona',    'Farouk',  '1990-06-25', '3 Sheraton Rd, Hurghada',         'F', 1400.00, 100714, 30),
    (100936, 'Tarek',   'Samir',   '1985-12-12', '16 El-Salam St, Cairo',           'M', 1350.00, 100714, 30);

-- ---------------------------------------------------------------------
-- 2.3 Set core department managers now that the employees exist
-- ---------------------------------------------------------------------
UPDATE Department SET MgrEmpID = 100305, MgrStartDate = '2015-01-01' WHERE DeptID = 10;
UPDATE Department SET MgrEmpID = 100512, MgrStartDate = '2016-03-01' WHERE DeptID = 20;
UPDATE Department SET MgrEmpID = 100714, MgrStartDate = '2016-06-01' WHERE DeptID = 30;

-- ---------------------------------------------------------------------
-- 2.4 Flights (core: 7 flights)
-- ---------------------------------------------------------------------
INSERT INTO Flight (FlightNo, FlightName, Origin, Destination, DeptID) VALUES
    (100, 'Nile Explorer',    'Cairo',      'Luxor',            10),
    (200, 'Red Sea Link',     'Cairo',      'Hurghada',         10),
    (300, 'Delta Connector',  'Alexandria', 'Cairo',            10),
    (400, 'Oasis Route',      'Cairo',      'Aswan',            20),
    (500, 'Coastal Hop',      'Alexandria', 'Marsa Matrouh',    30),
    (600, 'Sinai Shuttle',    'Cairo',      'Sharm El Sheikh',  30),
    (700, 'Southern Cross',   'Cairo',      'Aswan',            20);

-- ---------------------------------------------------------------------
-- 2.5 Flight assignments (core: 17 rows)
-- ---------------------------------------------------------------------
INSERT INTO FlightAssignment (EmpID, FlightNo, HoursPerWeek) VALUES
    (100305, 100, 10),
    (100305, 200, 10),
    (100305, 300, 10),
    (100420, 100, 40),
    (100512, 400, 15),
    (100512, 700, 15),
    (100512, 300, 10),
    (100825, 400, 20),
    (100305, 500, 10),
    (100825, 700, 7),
    (100825, 300, 10),
    (100714, 500, 10),
    (100714, 600, 25),
    (100936, 500, 10),
    (100936, 600, 20),
    (100936, 300, 6),
    (100936, 400, 4);

-- ---------------------------------------------------------------------
-- 2.6 Crew family members (core: 8 rows, explicit IDs 1-8)
-- ---------------------------------------------------------------------
INSERT INTO CrewFamilyMember (FamilyMemberID, EmpID, MemberName, Sex, BDate) VALUES
    (1, 100420, 'Nourhan Adel Younis',   'F', '1995-02-05'),
    (2, 100305, 'Ahmed Mostafa Hassan',  'M', '2005-03-27'),
    (3, 100305, 'Laila Mostafa Hassan',  'F', '2008-04-25'),
    (4, 100633, 'Youssef Ramy Adel',     'M', '2015-01-26'),
    (5, 100633, 'Ali Ramy Adel',         'M', '2018-03-30'),
    (6, 100633, 'Salwa Adel Kamal',      'F', '1990-05-16'),
    (7, 100714, 'Nada Sherif Naguib',    'F', '2010-09-15'),
    (8, 100714, 'Kareem Sherif Naguib',  'M', '2012-06-22');

-- =====================================================================
-- SECTION 3: EXTENDED DATA
-- (Additional departments, employees, flights, flight assignments, and
--  family members, added to give students a realistically sized
--  database. New employees use the 101xxx ID range, new flights use
--  FlightNo 800+ with destinations that do not appear in the core
--  dataset, so none of the counts documented for the core dataset
--  change.)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 3.1 Extended departments (5 more: Flight Crew, Cargo Operations,
-- IT and Systems, Finance, Safety and Compliance)
-- ---------------------------------------------------------------------
INSERT INTO Department (DeptID, DeptName, MgrEmpID, MgrStartDate) VALUES
    (50, 'Flight Crew',            NULL, NULL),
    (60, 'Cargo Operations',       NULL, NULL),
    (70, 'IT and Systems',         NULL, NULL),
    (80, 'Finance',                NULL, NULL),
    (90, 'Safety and Compliance',  NULL, NULL);

-- ---------------------------------------------------------------------
-- 3.2 Extended employees (40 more, 8 per department except 5 in
-- Finance and 5 in Safety and Compliance). Each department's manager
-- reports to the general manager (100201) and is inserted first.
-- ---------------------------------------------------------------------

-- Flight Crew (DeptID 50)
INSERT INTO Employee (EmpID, FName, LName, BDate, Address, Sex, Salary, SuperEmpID, DeptID) VALUES
    (101001, 'Amira',   'Fathallah', '1978-03-12', '8 Ramses St, Cairo',              'F', 3000.00, 100201, 50),
    (101002, 'Omar',    'Sabry',     '1985-06-23', '14 Horreya Ave, Alexandria',      'M', 2000.00, 101001, 50),
    (101003, 'Nourane', 'Adly',      '1990-09-05', '22 Corniche Rd, Hurghada',        'F', 1900.00, 101001, 50),
    (101004, 'Karim',   'Fawzy',     '1987-01-15', '5 El Geish St, Ismailia',         'M', 2050.00, 101001, 50),
    (101005, 'Salma',   'Rushdy',    '1993-11-30', '9 Talaat Harb St, Cairo',         'F', 1850.00, 101001, 50),
    (101006, 'Hossam',  'Barakat',   '1982-04-19', '18 Al Nasr Rd, Mansoura',         'M', 2100.00, 101001, 50),
    (101007, 'Yasmin',  'Adly',      '1995-07-08', '3 El Thawra St, Tanta',           'F', 1750.00, 101001, 50),
    (101008, 'Ayman',   'Zaki',      '1980-12-02', '27 Souq El Khamis, Aswan',        'M', 2200.00, 101001, 50),
    (101009, 'Rana',    'Hosny',     '1991-02-27', '11 El Gomhouria St, Port Said',   'F', 1800.00, 101001, 50),
    (101010, 'Bassem',  'Younis',    '1989-08-14', '6 Safaga Rd, Hurghada',           'M', 1950.00, 101001, 50);

-- Cargo Operations (DeptID 60)
INSERT INTO Employee (EmpID, FName, LName, BDate, Address, Sex, Salary, SuperEmpID, DeptID) VALUES
    (101101, 'Khaled',  'Mansour', '1976-05-21', '2 El Corniche, Suez',           'M', 2900.00, 100201, 60),
    (101102, 'Dina',    'Aziz',    '1988-10-11', '19 El Nasr St, Cairo',          'F', 2000.00, 101101, 60),
    (101103, 'Fady',    'Nassif',  '1983-03-03', '7 El Horreya St, Alexandria',   'M', 2050.00, 101101, 60),
    (101104, 'Marwa',   'Selim',   '1992-06-17', '15 El Salam St, Zagazig',       'F', 1800.00, 101101, 60),
    (101105, 'Amr',     'Deif',    '1986-09-29', '4 El Gomhouria St, Damietta',   'M', 2150.00, 101101, 60),
    (101106, 'Nada',    'Kassem',  '1994-01-05', '30 El Nasr Rd, Cairo',          'F', 1750.00, 101101, 60),
    (101107, 'Sameh',   'Roushdy', '1979-11-24', '12 Safaga Rd, Hurghada',        'M', 2250.00, 101101, 60),
    (101108, 'Ghada',   'Talaat',  '1990-04-08', '8 El Thawra St, Minya',         'F', 1900.00, 101101, 60),
    (101109, 'Wael',    'Shaker',  '1984-07-19', '21 El Geish St, Beni Suef',     'M', 2000.00, 101101, 60),
    (101110, 'Mariam',  'Adel',    '1993-12-30', '5 El Corniche, Aswan',          'F', 1850.00, 101101, 60);

-- IT and Systems (DeptID 70)
INSERT INTO Employee (EmpID, FName, LName, BDate, Address, Sex, Salary, SuperEmpID, DeptID) VALUES
    (101201, 'Nourhan', 'Sabry',    '1981-02-14', '17 Talaat Harb St, Cairo',        'F', 3100.00, 100201, 70),
    (101202, 'Tamer',   'Elshamy',  '1990-05-06', '9 El Nasr St, Giza',              'M', 2200.00, 101201, 70),
    (101203, 'Aya',     'Mostafa',  '1993-08-22', '3 El Horreya Ave, Alexandria',    'F', 2050.00, 101201, 70),
    (101204, 'Hazem',   'Farag',    '1987-11-11', '25 El Gomhouria St, Mansoura',    'M', 2150.00, 101201, 70),
    (101205, 'Rania',   'Gabr',     '1995-03-27', '14 El Salam St, Tanta',           'F', 1950.00, 101201, 70),
    (101206, 'Mohab',   'Zidan',    '1983-06-09', '6 Souq El Khamis, Luxor',         'M', 2250.00, 101201, 70),
    (101207, 'Doaa',    'Ramadan',  '1991-09-16', '2 El Nasr Rd, Cairo',             'F', 2000.00, 101201, 70),
    (101208, 'Sherif',  'Wahba',    '1985-12-25', '11 El Thawra St, Ismailia',       'M', 2300.00, 101201, 70),
    (101209, 'Lobna',   'Hamdy',    '1994-04-02', '19 El Geish St, Port Said',       'F', 1900.00, 101201, 70),
    (101210, 'Ahmed',   'Farid',    '1988-07-13', '7 El Corniche, Hurghada',         'M', 2100.00, 101201, 70);

-- Finance (DeptID 80)
INSERT INTO Employee (EmpID, FName, LName, BDate, Address, Sex, Salary, SuperEmpID, DeptID) VALUES
    (101301, 'Waleed',  'Fahmy',      '1974-01-08', '4 El Nasr St, Cairo',           'M', 3300.00, 100201, 80),
    (101302, 'Iman',    'Sedky',      '1986-05-19', '13 El Horreya Ave, Alexandria', 'F', 2400.00, 101301, 80),
    (101303, 'Adham',   'Kotb',       '1990-10-02', '8 El Gomhouria St, Giza',       'M', 2100.00, 101301, 80),
    (101304, 'Yara',    'Nabil',      '1992-02-24', '22 El Salam St, Mansoura',      'F', 2000.00, 101301, 80),
    (101305, 'Karim',   'Aboulnaga',  '1983-06-30', '5 Souq El Khamis, Aswan',       'M', 2250.00, 101301, 80);

-- Safety and Compliance (DeptID 90)
INSERT INTO Employee (EmpID, FName, LName, BDate, Address, Sex, Salary, SuperEmpID, DeptID) VALUES
    (101401, 'Salma',   'Ibrahim',  '1977-09-14', '10 Talaat Harb St, Cairo',   'F', 3150.00, 100201, 90),
    (101402, 'Ziad',    'Hegazy',   '1989-12-05', '16 El Nasr Rd, Giza',        'M', 2200.00, 101401, 90),
    (101403, 'Farida',  'Anwar',    '1991-04-27', '3 El Corniche, Hurghada',    'F', 1950.00, 101401, 90),
    (101404, 'Youssef', 'Attia',    '1985-08-16', '9 El Thawra St, Suez',       'M', 2150.00, 101401, 90),
    (101405, 'Nadine',  'Fouad',    '1993-01-09', '21 El Geish St, Ismailia',   'F', 1900.00, 101401, 90);

-- ---------------------------------------------------------------------
-- 3.3 Set extended department managers now that the employees exist
-- ---------------------------------------------------------------------
UPDATE Department SET MgrEmpID = 101001, MgrStartDate = '2018-02-01' WHERE DeptID = 50;
UPDATE Department SET MgrEmpID = 101101, MgrStartDate = '2017-05-01' WHERE DeptID = 60;
UPDATE Department SET MgrEmpID = 101201, MgrStartDate = '2019-09-01' WHERE DeptID = 70;
UPDATE Department SET MgrEmpID = 101301, MgrStartDate = '2015-11-01' WHERE DeptID = 80;
UPDATE Department SET MgrEmpID = 101401, MgrStartDate = '2020-01-01' WHERE DeptID = 90;

-- ---------------------------------------------------------------------
-- 3.4 Extended flights (20 more, FlightNo 800-990)
-- New destinations only (Assiut, Sohag, Marsa Alam, Taba, Ismailia,
-- Port Said, Suez, Minya, Kharga, and regional international cities),
-- so counts for existing destinations (Luxor, Hurghada, Cairo, Aswan,
-- Marsa Matrouh, Sharm El Sheikh) used in the core exercises do not
-- change. 16 flights are assigned to Flight Crew (50) and 4 to Cargo
-- Operations (60).
-- ---------------------------------------------------------------------
INSERT INTO Flight (FlightNo, FlightName, Origin, Destination, DeptID) VALUES
    (800, 'Nubian Wing',         'Cairo',           'Assiut',       50),
    (810, 'Valley Voyager',      'Luxor',           'Sohag',        50),
    (820, 'Red Coast Express',   'Hurghada',        'Marsa Alam',   50),
    (830, 'Sinai Crossing',      'Sharm El Sheikh', 'Taba',         50),
    (840, 'Canal Link',          'Cairo',           'Ismailia',     50),
    (850, 'Mediterranean Hop',   'Alexandria',      'Port Said',    50),
    (860, 'Gulf of Suez Shuttle','Cairo',           'Suez',         50),
    (870, 'Nile Valley Express', 'Cairo',           'Minya',        50),
    (880, 'Levant Route',        'Cairo',           'Amman',        50),
    (890, 'Hejaz Connector',     'Cairo',           'Jeddah',       50),
    (900, 'Emirates Bridge',     'Cairo',           'Dubai',        50),
    (910, 'Cedar Route',         'Alexandria',      'Beirut',       50),
    (920, 'Arabian Gateway',     'Cairo',           'Riyadh',       50),
    (930, 'Gulf Pearl',          'Cairo',           'Manama',       50),
    (940, 'Doha Direct',         'Cairo',           'Doha',         50),
    (950, 'Muscat Link',         'Cairo',           'Muscat',       50),
    (960, 'Oasis Cargo Line',    'Cairo',           'Kharga',       60),
    (970, 'Red Sea Cargo Line',  'Hurghada',        'Marsa Alam',   60),
    (980, 'Delta Cargo Route',   'Alexandria',      'Port Said',    60),
    (990, 'Sinai Cargo Route',   'Suez',            'Taba',         60);

-- ---------------------------------------------------------------------
-- 3.5 Extended flight assignments (32 more, only for Flight Crew and
-- Cargo Operations staff on the new flights, so every core employee's
-- previously documented total hours are unchanged)
-- ---------------------------------------------------------------------
INSERT INTO FlightAssignment (EmpID, FlightNo, HoursPerWeek) VALUES
    (101001, 800, 10),
    (101001, 890, 8),
    (101002, 800, 12),
    (101002, 810, 10),
    (101003, 820, 9),
    (101003, 830, 11),
    (101004, 840, 10),
    (101004, 850, 9),
    (101005, 860, 8),
    (101005, 870, 10),
    (101006, 880, 12),
    (101006, 900, 9),
    (101007, 910, 10),
    (101007, 920, 8),
    (101008, 930, 9),
    (101008, 940, 11),
    (101009, 950, 10),
    (101009, 800, 6),
    (101010, 810, 9),
    (101010, 900, 7),
    (101101, 960, 12),
    (101101, 970, 10),
    (101102, 960, 9),
    (101103, 970, 11),
    (101104, 980, 10),
    (101105, 990, 9),
    (101106, 960, 8),
    (101107, 970, 12),
    (101108, 980, 9),
    (101109, 990, 10),
    (101110, 960, 7),
    (101110, 980, 6);

-- ---------------------------------------------------------------------
-- 3.6 Extended crew family members (14 more, IDs continue from 9).
-- Every new department manager (101001, 101101, 101201, 101301,
-- 101401) is deliberately given at least one family member, so the
-- documented "only Dalia Kamal has no family members among managers"
-- answer from the core dataset remains exactly true.
-- ---------------------------------------------------------------------
INSERT INTO CrewFamilyMember (FamilyMemberID, EmpID, MemberName, Sex, BDate) VALUES
    (9,  101001, 'Yara Amira Fathallah',   'F', '2010-04-02'),
    (10, 101001, 'Adam Amira Fathallah',   'M', '2013-08-19'),
    (11, 101101, 'Nour Khaled Mansour',    'F', '2008-11-05'),
    (12, 101201, 'Malak Nourhan Sabry',    'F', '2011-02-14'),
    (13, 101301, 'Habiba Waleed Fahmy',    'F', '2009-06-23'),
    (14, 101401, 'Omar Salma Ibrahim',     'M', '2012-09-30'),
    (15, 101002, 'Farida Omar Sabry',      'F', '2016-01-11'),
    (16, 101006, 'Seif Hossam Barakat',    'M', '2014-05-27'),
    (17, 101102, 'Layla Dina Aziz',        'F', '2015-03-08'),
    (18, 101107, 'Mostafa Sameh Roushdy',  'M', '2017-07-16'),
    (19, 101202, 'Jana Tamer Elshamy',     'F', '2018-10-02'),
    (20, 101208, 'Yousef Sherif Wahba',    'M', '2013-12-05'),
    (21, 101302, 'Nada Iman Sedky',        'F', '2016-08-21'),
    (22, 101402, 'Karim Ziad Hegazy',      'M', '2015-11-09');

-- =====================================================================
-- SECTION 4: VERIFICATION QUERIES (optional - run after installation)
-- Expected: Department=8, Employee=48, Flight=27, FlightAssignment=49,
--           CrewFamilyMember=22
-- =====================================================================
SELECT 'Department'       AS TableName, COUNT(*) AS RowCount FROM Department
UNION ALL
SELECT 'Employee',                       COUNT(*) FROM Employee
UNION ALL
SELECT 'Flight',                         COUNT(*) FROM Flight
UNION ALL
SELECT 'FlightAssignment',               COUNT(*) FROM FlightAssignment
UNION ALL
SELECT 'CrewFamilyMember',               COUNT(*) FROM CrewFamilyMember;

-- =====================================================================
-- End of script
-- =====================================================================
  SELECT * FROM Employee;
 INSERT  INTO Employee ( DeptID ,EmpID , SuperEmpID , FName , LName ,salary)
 VALUE ( 30 , 200100 ,100714 , "Mariem" , "Mohsen" , 3200.00);
 INSERT INTO Employee ( DeptID , EmpID , FName , LName)
 VALUE( 30 , 200200 , "Sara" , "Fathy" ) ;
 SELECT * FROM Department ;
 INSERT INTO Department ( DeptName ,DeptID , MgrEmpID , MgrStartDate)
 VALUE ( "Ground Handling" , 40 , 100305 ,  '2026-11-01' ); 
 INSERT INTO Department
(DeptName, DeptID, MgrEmpID, MgrStartDate)
VALUES('Billing', 100, 200200, '2016-12-31');
UPDATE Employee
SET DeptID = 100
WHERE EmpID = 200200;
 
UPDATE Department
SET MgrEmpID = 200100
WHERE DeptID = 10;
 
UPDATE Employee
SET DeptID = 10
WHERE EmpID = 200100;

UPDATE Department
SET MgrStartDate = '2026-12-15'
WHERE DeptID = 10; 

UPDATE Employee
SET SuperEmpID = 200100
WHERE EmpID = 200200 ;
 
 
SELECT *
FROM CrewFamilyMember
WHERE EmpID = 100305;

SELECT *
FROM Department
WHERE MgrEmpID = 100305;

UPDATE Department
SET MgrEmpID = 200100
WHERE DeptID = 40;

SELECT *
FROM Employee
WHERE SuperEmpID = 100305;

UPDATE Employee
SET SuperEmpID = 200100
WHERE EmpID = 100420;

SELECT *
FROM FlightAssignment
WHERE EmpID = 100305;

UPDATE FlightAssignment
SET EmpID = 200100
WHERE EmpID = 100305;

DELETE FROM CrewFamilyMember
WHERE EmpID = 100305;

DELETE FROM Employee
WHERE EmpID = 100305;

SELECT *
FROM Employee
WHERE EmpID = 100305;

UPDATE Employee
SET Salary = Salary * 1.15
WHERE EmpID = 200100;

SELECT * FROM Employee ;

SELECT FName , LName , salary , DeptID FROM Employee ;


 SELECT FlightName, Origin, Destination,
       (SELECT DeptName
        FROM Department
        WHERE Department.DeptID = Flight.DeptID) AS DepartmentName
FROM Flight;

SELECT
    CONCAT(FName, ' ', LName) AS FullName,
    (Salary * 12 * 0.08) AS ANNUAL_BONUS
FROM Employee;
 
 SELECT EmpID, FName, LName
FROM Employee
WHERE Salary > 1500;
 
 SELECT EmpID, FName, LName
FROM Employee
WHERE Salary * 12 > 18000;
  
  
SELECT FName, LName, Salary
FROM Employee
WHERE Sex in('F' , 'f')  ;   

SELECT DeptID, DeptName
FROM Department
WHERE MgrEmpID = 100714;
    
 SELECT FlightNo, FlightName, Destination
FROM Flight
WHERE DeptID = 10;

   
SELECT FlightName, Origin 
FROM Flight 
WHERE Destination = 'Aswan'; 

SELECT FName, LName, Address, Salary
FROM Employee
WHERE Salary > 2000;

SELECT DeptName, MgrStartDate
FROM Department
WHERE MgrStartDate >= '2016-01-01'
AND MgrStartDate < '2017-01-01';