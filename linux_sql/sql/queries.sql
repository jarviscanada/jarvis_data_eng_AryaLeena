-- Display the latest 5 host usage records
SELECT *
FROM host_usage
ORDER BY "timestamp" DESC
    LIMIT 5;

--Identify servers with high CPU usage
SELECT h.hostname,u.cpu_idle,100 - u.cpu_idle AS cpu_usage,u."timestamp"
FROM host_info h JOIN host_usage u
ON h.id = u.host_id
WHERE (100 - u.cpu_idle) > 20
ORDER BY u."timestamp" DESC;

-- Find duplicate host usage records
SELECT host_id,
       "timestamp",
       COUNT(*) AS duplicate_count
FROM host_usage
GROUP BY host_id, "timestamp"
HAVING COUNT(*) > 1;

--Optional part
-- Group hosts by CPU number and memory size
SELECT cpu_number, id AS host_id, total_mem
FROM host_info
ORDER BY cpu_number ASC, total_mem DESC;

-- Create a function to group timestamps every 5 minutes
CREATE OR REPLACE FUNCTION round5(ts timestamp)
RETURNS timestamp AS
$$
BEGIN
RETURN date_trunc('hour', ts)
    + date_part('minute', ts)::int / 5 * interval '5 min';
END;
$$
LANGUAGE PLPGSQL;

-- Average memory usage every 5 minutes
SELECT
    u.host_id,
    round5(u."timestamp") AS ts,
    ROUND(
            AVG(
                    ((h.total_mem / 1024.0) - u.memory_free)
                        * 100.0 / (h.total_mem / 1024.0)
            )::numeric, 2
    ) AS avg_used_mem_percentage
FROM host_usage u
         JOIN host_info h
              ON u.host_id = h.id
GROUP BY u.host_id,round5(u."timestamp")
ORDER BY u.host_id, ts;

-- Question 3: Detect host failure
SELECT
    host_id,
    round5("timestamp") AS ts,
    COUNT(*) AS num_data_points
FROM host_usage
GROUP BY host_id, round5("timestamp")
HAVING COUNT(*) < 3
ORDER BY host_id, ts;