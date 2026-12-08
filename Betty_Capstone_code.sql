-- Check original postings count
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT job_id) AS distinct_jobs
FROM postings;


DROP VIEW IF EXISTS v_data_jobs_clean;

CREATE VIEW v_data_jobs_clean AS
SELECT
    f.job_id,
    f.title AS original_title,
    f.Role_Category,
    f.company_id,
    COALESCE(c.name, f.company_name) AS company_name,
    f.location,
    f.formatted_experience_level AS experience_level,

    CASE
        WHEN f.remote_allowed = 1
          OR f.remote_allowed = '1.0'
          OR f.remote_allowed = '1'
        THEN 'Remote'
        ELSE 'Not Remote'
    END AS Work_Type,

    f.pay_period,
    f.currency,
    f.views,
    f.applies,

    DATE(
        COALESCE(f.original_listed_time, f.listed_time) / 1000,
        'unixepoch'
    ) AS posting_date,

    CASE
        WHEN f.base_salary IS NULL THEN NULL
        WHEN UPPER(f.pay_period) = 'HOURLY'
            THEN f.base_salary * 2080
        WHEN UPPER(f.pay_period) = 'MONTHLY'
            THEN f.base_salary * 12
        WHEN UPPER(f.pay_period) = 'YEARLY'
            THEN f.base_salary
        ELSE NULL
    END AS Annualized_Salary

FROM (
    SELECT
        *,

        NULLIF(
            COALESCE(
                med_salary,
                (min_salary + max_salary) / 2.0
            ),
            0
        ) AS base_salary,

        ROW_NUMBER() OVER (
            PARTITION BY job_id
            ORDER BY listed_time DESC
        ) AS rn,

        CASE

            -- Data Analytics
            WHEN (
                (t LIKE '% data %' AND t LIKE '%analyst%')
                OR title LIKE '%bi analyst%'
                OR title LIKE '%business intelligence analyst%'
                OR title LIKE '%reporting analyst%'
                -- Core analysis
                OR (
                   (
                   t LIKE '%data analy%'
                OR t LIKE '%analytics analyst%'
                OR t LIKE '%insights analyst%'
                OR t LIKE '%decision support analyst%'
                -- Business intelligence
                OR t LIKE '%business intelligence developer%'
                OR t LIKE '% bi developer%'
                OR t LIKE '%tableau analyst%'
                -- Analytics leadership
                OR t LIKE '%analytics manager%'
                OR t LIKE '%manager of analytics%'
                OR t LIKE '%manager analytics%'
                OR t LIKE '%analytics lead%'
                OR t LIKE '%head of analytics%'
                OR t LIKE '%director of analytics%'
                OR t LIKE '%director analytics%'
                -- Specialized
                OR t LIKE '%product analyst%'
                OR t LIKE '%marketing analyst%'
                OR t LIKE '%operations analyst%'
                OR t LIKE '%fraud analyst%'
                OR t LIKE '%pricing analyst%'
                OR t LIKE '%web analyst%'
                OR t LIKE '%digital analyst%'
                   )
                   -- keeps engineers / scientists / architects in their own category
                   AND t NOT LIKE '%engineer%'
                   AND t NOT LIKE '%scientist%'
                   AND t NOT LIKE '%architect%'
                )
            )
            THEN 'Data Analytics'

            -- Data Engineering
            WHEN (
                (t LIKE '% data %' AND t LIKE '%engineer%')
                OR title LIKE '%analytics engineer%'
                OR (t LIKE '% data %' AND t LIKE '%architect%')
                OR t LIKE '%data engineer%'
                OR t LIKE '%data pipeline%engineer%'
                OR t LIKE '%data integration%engineer%'
                OR t LIKE '%data warehous%engineer%'
                OR t LIKE '% etl engineer%'
                OR t LIKE '% etl developer%'
                OR t LIKE '%data architect%'
                OR t LIKE '%analytics architect%'
                OR t LIKE '%data warehouse architect%'
            )
            THEN 'Data Engineering'

            -- Data Science
            WHEN (
                (t LIKE '% data %' AND t LIKE '%scientist%')
                OR title LIKE '%machine learning engineer%'
                OR t LIKE '%data scien%'
                OR t LIKE '%decision scientist%'
                OR t LIKE '%applied scientist%'
                OR t LIKE '%machine learning scientist%'
                OR t LIKE '%statistical scientist%'
            )
            THEN 'Data Science'

        END AS Role_Category

    FROM (
        -- t = the title with punctuation turned into spaces
        SELECT
            *,
            REPLACE(REPLACE(
                ' ' || REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                    LOWER(title),
                    ',', ' '), '-', ' '), '/', ' '), '(', ' '), ')', ' '), '|', ' '), ':', ' '), '.', ' ') || ' ',
            '  ', ' '), '  ', ' ') AS t
        FROM postings
    ) p

    WHERE job_id IS NOT NULL
      AND title NOT LIKE '%data entry%'
      AND title NOT LIKE '%data center%'

) f

LEFT JOIN companies c
    ON f.company_id = c.company_id

WHERE f.Role_Category IS NOT NULL
  AND f.rn = 1;


-- Check total jobs
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT job_id) AS distinct_jobs
FROM v_data_jobs_clean;


-- Work Type Distribution
SELECT
    Work_Type,
    COUNT(*) AS cnt
FROM v_data_jobs_clean
GROUP BY Work_Type;


-- Role Category Distribution
SELECT
    Role_Category,
    COUNT(*) AS cnt
FROM v_data_jobs_clean
GROUP BY Role_Category;


-- Jobs With Salary
SELECT
    COUNT(*) AS with_salary
FROM v_data_jobs_clean
WHERE Annualized_Salary IS NOT NULL;


-- Zero Salaries
SELECT
    COUNT(*) AS zero_salaries
FROM v_data_jobs_clean
WHERE Annualized_Salary = 0;
