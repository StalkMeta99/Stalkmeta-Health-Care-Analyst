-- First create data base and import a lot of Data using Local Infile For faster import --

Create DATABASE healthcare_data;
USE healthcare_data;
CREATE TABLE patients
(patient_id INT,
name TEXT,
age  INT,
gender  TEXT,
contact  TEXT,
city TEXT
);
CREATE TABLE doctors
(doctor_id INT,
name TEXT,
specialty TEXT,
years_experience INT
);
CREATE TABLE treatments
(treatment_id INT,
admission_id INT,
treatment_type TEXT,
medication  TEXT,
dosage  TEXT,
cost DECIMAL(15,2)
);
CREATE TABLE departments
(department_id INT,
name TEXT,
floor INT,
head_doctor INT
);
CREATE TABLE billing
(bill_id INT,
admission_id INT,
total_amount DECIMAL(15,2),
insurance_covered DECIMAL(15,2),
out_of_pocket DECIMAL(15,2)
);
CREATE TABLE admissions
(admission_id INT,
patient_id INT,
admission_date Datetime,
discharge_date Datetime,
department TEXT,
doctor_id INT
);

SET GLOBAL LOCAL_INFILE=ON;
Show variables Like "Local_INfile";
LOAD DATA LOCAL INFILE 'C:/patients.csv' INTO TABLE patients
FIELDS terminated by ','
enclosed by '"'
Lines terminated by '\n'
Ignore 1 lines;

LOAD DATA LOCAL INFILE 'C:/doctors.csv' INTO TABLE doctors
FIELDS terminated by ','
enclosed by '"'
Lines terminated by '\n'
Ignore 1 lines;

LOAD DATA LOCAL INFILE 'C:/treatments.csv' INTO TABLE treatments
FIELDS terminated by ','
enclosed by '"'
Lines terminated by '\n'
Ignore 1 lines;

LOAD DATA LOCAL INFILE 'C:/departments.csv' INTO TABLE departments
FIELDS terminated by ','
enclosed by '"'
Lines terminated by '\n'
Ignore 1 lines;

LOAD DATA LOCAL INFILE 'C:/billing.csv' INTO TABLE billing
FIELDS terminated by ','
enclosed by '"'
Lines terminated by '\n'
Ignore 1 lines;

LOAD DATA LOCAL INFILE 'C:/admissions.csv' INTO TABLE admissions
FIELDS terminated by ','
enclosed by '"'
Lines terminated by '\n'
Ignore 1 lines;