CREATE TABLE IF NOT EXISTS warni_jobs (
  name VARCHAR(50) PRIMARY KEY,
  label VARCHAR(100) NOT NULL,
  type ENUM('basic','advanced') NOT NULL DEFAULT 'basic',
  whitelist TINYINT(1) NOT NULL DEFAULT 0,
  enabled TINYINT(1) NOT NULL DEFAULT 1
);

-- Grades
CREATE TABLE IF NOT EXISTS warni_job_grades (
  job_name VARCHAR(50) NOT NULL,
  grade INT NOT NULL,
  label VARCHAR(100) NOT NULL,
  salary INT NOT NULL DEFAULT 0,
  PRIMARY KEY (job_name, grade),
  FOREIGN KEY (job_name) REFERENCES warni_jobs(name) ON DELETE CASCADE
);