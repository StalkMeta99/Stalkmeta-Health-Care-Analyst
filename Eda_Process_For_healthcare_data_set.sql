
-- 1 Average length of stay per department; longest stays --
WITH los AS (
SELECT department,
	DATEDIFF(discharge_date, admission_date) AS los_days
FROM admissions
)
SELECT department,
	AVG(los_days) AS avg_los_days
FROM los
GROUP BY department
ORDER BY avg_los_days DESC;

-- 2 Distribution of patient ages by department --

SELECT a.department,
	AVG(p.age) AS avg_age,
	STDDEV_SAMP(p.age) AS sd_age,
	MIN(p.age) AS min_age,
	MAX(p.age) AS max_age,
	COUNT(*) AS admissions
FROM admissions a
JOIN patients p 
ON p.patient_id = a.patient_id
GROUP BY a.department
ORDER BY avg_age DESC;

-- 3 Top 10 doctors by total number of admissions --

SELECT a.doctor_id, d.name AS doctor_name, d.specialty,
	COUNT(*) AS admissions_count
FROM admissions a
JOIN doctors d 
ON d.doctor_id = a.doctor_id
GROUP BY a.doctor_id, d.name, d.specialty
ORDER BY admissions_count DESC
LIMIT 10;

-- 4 Treatments with highest revenue per admission --

WITH treat_adms AS (
SELECT DISTINCT t.treatment_type, t.admission_id
FROM treatments t
),
revenue_per_ttype AS (
SELECT ta.treatment_type,
	COUNT(DISTINCT ta.admission_id) AS admissions_with_type,
	SUM(b.total_amount) AS total_revenue_for_type
FROM treat_adms ta
JOIN billing b ON b.admission_id = ta.admission_id
GROUP BY ta.treatment_type
)
SELECT treatment_type,
	admissions_with_type,
	total_revenue_for_type,
	total_revenue_for_type / NULLIF(admissions_with_type,0) AS revenue_per_admission
FROM revenue_per_ttype
ORDER BY revenue_per_admission DESC;

-- (or) simply solve using group by --

With cte_1 as
(SElECT treatment_type,count(admission_id)
FROM (SELECT admission_id,sum(total_amount)as tt,treatment_type
FROM(SELECT a.admission_id,total_amount,treatment_type
FROM billing b
JOIN admissions a
On b.admission_id=a.admission_id
JOIN treatments t
ON t.admission_id= a.admission_id) as tns
Group by admission_id,treatment_type) as nnt
Group by treatment_type),
cte_2 as
(select treatment_type,sum(total_amount)
FROM (SELECT distinct(t.admission_id),total_amount,treatment_type
FROM treatments t
JOIN billing b
on t.admission_id=b.admission_id) as tns
group by treatment_type)
SElect *
from cte_1 c1
JOIN cte_2 c2
ON c1.treatment_type=c2.treatment_type;

-- 5 Compare treatment costs between departments; highest average --

SELECT a.department,
	AVG(t.cost) AS avg_treatment_cost,
	STDDEV_SAMP(t.cost) AS sd_treatment_cost,
	COUNT(*) AS treatment_rows
FROM treatments t
JOIN admissions a 
ON a.admission_id = t.admission_id
GROUP BY a.department
ORDER BY avg_treatment_cost DESC;

-- 6 Patients with multiple admissions & readmission patterns --

-- Count admissions per patient --

WITH per_patient AS (
SELECT patient_id,
	COUNT(*) AS adm_count,
	MIN(admission_date) AS first_adm,
	MAX(discharge_date) AS last_discharge
FROM admissions
GROUP BY patient_id
),
-- 30-day readmissions: find next admission within 30 days after a discharge
nexts AS (
SELECT a1.patient_id, a1.admission_id,
	a1.discharge_date,
	MIN(a2.admission_date) AS next_adm_date
FROM admissions a1
LEFT JOIN admissions a2
ON a2.patient_id = a1.patient_id
AND a2.admission_date > a1.discharge_date
GROUP BY a1.patient_id, a1.admission_id, a1.discharge_date
)
SELECT p.patient_id,
	pp.adm_count,
	SUM(CASE WHEN DATEDIFF(n.next_adm_date, n.discharge_date) <= 30 THEN 1 ELSE 0 END) AS readmit_30d_events
FROM per_patient pp
JOIN patients p 
ON p.patient_id = pp.patient_id
JOIN nexts n 
ON n.patient_id = p.patient_id
WHERE pp.adm_count >= 2
GROUP BY p.patient_id, pp.adm_count
ORDER BY pp.adm_count DESC, readmit_30d_events DESC;

-- 7 Insurance coverage ratio per department --

SELECT a.department,
	SUM(b.insurance_covered) / NULLIF(SUM(b.total_amount),0) AS insurance_coverage_ratio,
	SUM(b.total_amount) AS total_billed,
	SUM(b.insurance_covered) AS total_insurance
FROM admissions a
JOIN billing b 
ON b.admission_id = a.admission_id
GROUP BY a.department
ORDER BY insurance_coverage_ratio DESC;

-- 8 Correlation between patient age and treatment cost --

WITH joined AS (
SELECT p.age, t.cost
FROM treatments t
JOIN admissions a 
ON a.admission_id = t.admission_id
JOIN patients p 
ON p.patient_id = a.patient_id
)
SELECT (AVG(age * cost) - AVG(age)*AVG(cost)) / (STDDEV_SAMP(age) * STDDEV_SAMP(cost)) AS pearson_corr_age_cost,
AVG(age) AS avg_age, AVG(cost) AS avg_cost,
COUNT(*) AS rows_used
FROM joined;

-- 9 Seasonal patterns in admissions (last 3 years) --

WITH maxd AS (SELECT MAX(admission_date) AS max_dt FROM admissions)
SELECT DATE_FORMAT(a.admission_date, '%Y-%m') AS ym,
	COUNT(*) AS admissions
FROM admissions a, maxd
WHERE a.admission_date >= DATE_SUB(maxd.max_dt, INTERVAL 3 YEAR)
GROUP BY ym
ORDER BY ym;

-- 10 Distribution of treatment types by age group --

SELECT
CASE
	WHEN p.age < 18 THEN '<18'
    WHEN p.age BETWEEN 18 AND 24 THEN '18-24'
    WHEN p.age BETWEEN 25 AND 34 THEN '25-34'
    WHEN p.age BETWEEN 35 AND 44 THEN '35-44'
    WHEN p.age BETWEEN 45 AND 54 THEN '45-54'
    WHEN p.age BETWEEN 55 AND 64 THEN '55-64'
ELSE '65+'
END AS age_band,
t.treatment_type,
COUNT(*) AS treatments
FROM treatments t
JOIN admissions a 
ON a.admission_id = t.admission_id
JOIN patients p 
ON p.patient_id = a.patient_id
GROUP BY age_band, t.treatment_type
ORDER BY age_band, treatments DESC;

-- 11 Top 5 cities by total billing amount --

SELECT p.city,
	SUM(b.total_amount) AS total_billing
FROM admissions a
JOIN patients p 
ON p.patient_id = a.patient_id
JOIN billing b 
ON b.admission_id = a.admission_id
GROUP BY p.city
ORDER BY total_billing DESC
LIMIT 5;

-- 12) Are certain doctors associated with higher treatment costs?

SELECT a.doctor_id, d.name AS doctor_name, d.specialty,
	AVG(t.cost) AS avg_treatment_cost,
	STDDEV_SAMP(t.cost) AS sd_treatment_cost,
	COUNT(*) AS treatment_rows
FROM treatments t
JOIN admissions a 
ON a.admission_id = t.admission_id
JOIN doctors d 
ON d.doctor_id = a.doctor_id
GROUP BY a.doctor_id, d.name, d.specialty
ORDER BY avg_treatment_cost DESC;

-- 13 Out-of-pocket expenses by department

SELECT a.department,
	AVG(b.out_of_pocket) AS avg_oop,
	SUM(b.out_of_pocket) AS total_oop
FROM admissions a
JOIN billing b 
ON b.admission_id = a.admission_id
GROUP BY a.department
ORDER BY avg_oop DESC;

-- 14 Proportion of admissions per department by gender

WITH base AS (
SELECT a.department, p.gender, COUNT(*) AS cnt
FROM admissions a
JOIN patients p 
ON p.patient_id = a.patient_id
GROUP BY a.department, p.gender
),
dept_tot AS (
SELECT department, SUM(cnt) AS dept_total
FROM base GROUP BY department
)
SELECT b.department, b.gender, b.cnt,
	b.cnt / dt.dept_total AS proportion
FROM base b
JOIN dept_tot dt USING (department)
ORDER BY b.department, b.gender;

-- 15 Cost variation for the same treatment type across doctors

SELECT t.treatment_type,
	a.doctor_id, d.name AS doctor_name,
	AVG(t.cost) AS avg_cost,
	STDDEV_SAMP(t.cost) AS sd_cost,
	COUNT(*) AS n
FROM treatments t
JOIN admissions a 
ON a.admission_id = t.admission_id
JOIN doctors d 
ON d.doctor_id = a.doctor_id
GROUP BY t.treatment_type, a.doctor_id, d.name
ORDER BY t.treatment_type, avg_cost DESC;

-- 16 Top 5 most common medications and their total cost

SELECT medication,
	COUNT(*) AS times_used,
	SUM(cost) AS total_cost
FROM treatments
GROUP BY medication
ORDER BY times_used DESC
LIMIT 5;

-- 17 Revenue from surgeries vs therapies

SELECT t.treatment_type,
	COUNT(DISTINCT t.admission_id) AS admissions_with_type,
	SUM(b.total_amount) AS total_revenue
FROM treatments t
JOIN billing b 
ON b.admission_id = t.admission_id
WHERE t.treatment_type IN ('Surgery','Therapy')
GROUP BY t.treatment_type
ORDER BY total_revenue DESC;

-- 18 Patients who had treatments but no billing record 

SELECT DISTINCT t.admission_id, a.patient_id, p.name AS patient_name, a.department,
	a.admission_date, a.discharge_date
FROM treatments t
JOIN admissions a 
ON a.admission_id = t.admission_id
LEFT JOIN billing b 
ON b.admission_id = t.admission_id
JOIN patients p 
ON p.patient_id = a.patient_id
WHERE b.admission_id IS NULL
ORDER BY a.admission_date;

-- 19 Doctor experience vs patient outcomes 

WITH los AS (
SELECT a.admission_id, a.doctor_id,
	DATEDIFF(a.discharge_date, a.admission_date) AS los_days
FROM admissions a
),
joined AS (
SELECT l.los_days, d.years_experience
FROM los l
JOIN doctors d 
ON d.doctor_id = l.doctor_id
)
SELECT
  AVG(los_days) AS avg_los,
  AVG(years_experience) AS avg_exp,
  (AVG(los_days * years_experience) - AVG(los_days)*AVG(years_experience)) /
  (STDDEV_SAMP(los_days) * STDDEV_SAMP(years_experience)) AS pearson_corr_exp_los
FROM joined;

-- 20 Proportion readmitted within 30 days of discharge
WITH nexts AS (
SELECT a1.patient_id, a1.admission_id,
         a1.discharge_date,
         MIN(a2.admission_date) AS next_adm_date
FROM admissions a1
LEFT JOIN admissions a2
ON a2.patient_id = a1.patient_id
AND a2.admission_date > a1.discharge_date
GROUP BY a1.patient_id, a1.admission_id, a1.discharge_date
)
SELECT
  SUM(CASE WHEN DATEDIFF(next_adm_date, discharge_date) <= 30 THEN 1 ELSE 0 END) /
  COUNT(*) AS prop_readmit_30d,
  SUM(CASE WHEN DATEDIFF(next_adm_date, discharge_date) <= 30 THEN 1 ELSE 0 END) AS readmit_30d_events,
  COUNT(*) AS index_admissions
FROM nexts;
