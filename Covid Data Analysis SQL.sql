/* 
==========================================================
COVID-19 DATA EXPLORATION PROJECT (MySQL Version)
Skills Used: Joins, CTEs, Window Functions, Aggregations,
             Temp Tables, Views, Data Type Conversions
==========================================================
*/

-- INSIGHT 1: Select all rows where continent is not null (actual countries only)
SELECT *
FROM CovidDeaths
WHERE continent IS NOT NULL
ORDER BY 3, 4;


-- INSIGHT 2: Starting data fields we will work with
SELECT location, date, total_cases, new_cases, total_deaths, population
FROM CovidDeaths
WHERE continent IS NOT NULL
ORDER BY location, date;


-- INSIGHT 3: Death percentage (fatality rate)
SELECT 
    location,
    date,
    total_cases,
    total_deaths,
    (total_deaths / total_cases) * 100 AS death_percentage
FROM CovidDeaths
WHERE location LIKE '%states%'
  AND continent IS NOT NULL
ORDER BY location, date;


-- INSIGHT 4: Percentage of population infected
SELECT 
    location,
    date,
    population,
    total_cases,
    (total_cases / population) * 100 AS percent_population_infected
FROM CovidDeaths
ORDER BY location, date;


-- INSIGHT 5: Countries with highest infection rate compared to population
SELECT 
    location,
    population,
    MAX(total_cases) AS highest_infection_count,
    (MAX(total_cases) / population) * 100 AS percent_population_infected
FROM CovidDeaths
GROUP BY location, population
ORDER BY percent_population_infected DESC;


-- INSIGHT 6: Countries with highest death count
SELECT 
    location,
    MAX(CAST(total_deaths AS SIGNED)) AS total_death_count
FROM CovidDeaths
WHERE continent IS NOT NULL
GROUP BY location
ORDER BY total_death_count DESC;


-- INSIGHT 7: Continents with highest total death count
SELECT 
    continent,
    MAX(CAST(total_deaths AS SIGNED)) AS total_death_count
FROM CovidDeaths
WHERE continent IS NOT NULL
GROUP BY continent
ORDER BY total_death_count DESC;


-- INSIGHT 8: Global COVID case count, death count & death percentage
SELECT 
    SUM(new_cases) AS total_cases,
    SUM(CAST(new_deaths AS SIGNED)) AS total_deaths,
    (SUM(CAST(new_deaths AS SIGNED)) / SUM(new_cases)) * 100 AS death_percentage
FROM CovidDeaths
WHERE continent IS NOT NULL;


-- INSIGHT 9: Rolling number of vaccinations per country
SELECT 
    d.continent,
    d.location,
    d.date,
    d.population,
    v.new_vaccinations,
    SUM(CAST(v.new_vaccinations AS SIGNED)) 
        OVER (PARTITION BY d.location ORDER BY d.date) AS rolling_people_vaccinated
FROM CovidDeaths d
JOIN CovidVaccinations v
      ON d.location = v.location
     AND d.date = v.date
WHERE d.continent IS NOT NULL
ORDER BY d.location, d.date;


-- INSIGHT 10: Using a CTE to calculate percent vaccinated
WITH PopVsVac AS (
    SELECT 
        d.continent,
        d.location,
        d.date,
        d.population,
        v.new_vaccinations,
        SUM(CAST(v.new_vaccinations AS SIGNED)) 
            OVER (PARTITION BY d.location ORDER BY d.date) AS rolling_people_vaccinated
    FROM CovidDeaths d
    JOIN CovidVaccinations v
          ON d.location = v.location
         AND d.date = v.date
    WHERE d.continent IS NOT NULL
)
SELECT *,
       (rolling_people_vaccinated / population) * 100 AS percent_population_vaccinated
FROM PopVsVac;


-- INSIGHT 11: Creating a temporary table to store rolling vaccination results
DROP TEMPORARY TABLE IF EXISTS PercentPopulationVaccinated;

CREATE TEMPORARY TABLE PercentPopulationVaccinated (
    continent VARCHAR(255),
    location VARCHAR(255),
    date DATE,
    population BIGINT,
    new_vaccinations BIGINT,
    rolling_people_vaccinated BIGINT
);

INSERT INTO PercentPopulationVaccinated
SELECT 
    d.continent,
    d.location,
    d.date,
    d.population,
    v.new_vaccinations,
    SUM(CAST(v.new_vaccinations AS SIGNED)) 
        OVER (PARTITION BY d.location ORDER BY d.date)
FROM CovidDeaths d
JOIN CovidVaccinations v
      ON d.location = v.location
     AND d.date = v.date;

-- View data with % vaccinated
SELECT *,
       (rolling_people_vaccinated / population) * 100 AS percent_population_vaccinated
FROM PercentPopulationVaccinated;


-- INSIGHT 12: Creating a reusable view for dashboards (Tableau, PowerBI, etc.)
CREATE OR REPLACE VIEW PercentPopulationVaccinated AS
SELECT 
    d.continent,
    d.location,
    d.date,
    d.population,
    v.new_vaccinations,
    SUM(CAST(v.new_vaccinations AS SIGNED)) 
        OVER (PARTITION BY d.location ORDER BY d.date) AS rolling_people_vaccinated
FROM CovidDeaths d
JOIN CovidVaccinations v
      ON d.location = v.location
     AND d.date = v.date
WHERE d.continent IS NOT NULL;
