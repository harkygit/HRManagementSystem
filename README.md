# HR Management System

A full-stack HR (Human Resources) management solution consisting of a **SQL Server database** and a **C# console application** built with ADO.NET (.NET 8).

## Project Structure

```
HR_Management_System/
├── database/
│   └── hr_management_system.sql    # Complete DB script (single file)
├── src/
│   └── HRManagementSystem/
│       ├── appsettings.json        # Configurable connection string
│       ├── Program.cs
│       ├── Configuration/
│       ├── Helpers/                # DatabaseHelper, ConsoleHelper
│       ├── Models/
│       ├── Repositories/           # CRUD for all entities
│       ├── Services/               # Reports & analytics
│       └── Menus/                  # Hierarchical console menu
└── README.md
```

## Features

### Database (SQL Server)
- **14 related entities** with primary keys and foreign key constraints
- **Soft delete** via `is_active` and `is_deleted` columns on all main tables
- **4 database roles**: `hr_admin_role`, `hr_manager_role`, `hr_employee_role`, `hr_guest_role`
- **GRANT/REVOKE** permissions per role
- **4 views**: employee details, department summary, leave balance, salary overview
- **4 triggers**: employee audit, salary audit, leave validation, salary range validation
- **4 stored procedures** with TRY/CATCH and explicit COMMIT/ROLLBACK
- **Audit log** table for tracking changes to critical data
- **Test data**: 30 employees, 25 leave requests, 300+ attendance records, and more

### Console Application (C#)
- Full **CRUD** for all 14 entities
- **ADO.NET** data access (`ExecuteReader`, `ExecuteNonQuery`, stored procedures)
- **Configurable connection string** via `appsettings.json`
- **Hierarchical menu** with search and filter
- **6 analytical reports** (department summary, employee details, leave balance, salary overview, payroll, attendance stats)
- **Stored procedure integration** (hire, transfer, approve leave, payroll)

---

## Prerequisites

| Component | Version |
|-----------|---------|
| SQL Server | 2019 or later (Express is fine) |
| .NET SDK | 8.0 or later |
| SSMS or sqlcmd | For running the database script |

---

## Installation & Setup

### Step 1: Create the Database

Open **SQL Server Management Studio (SSMS)** or use **sqlcmd**:

```powershell
# Using sqlcmd (adjust server name if needed)
sqlcmd -S localhost -E -i database\hr_management_system.sql
```

Or in SSMS:
1. Connect to your SQL Server instance
2. Open `database/hr_management_system.sql`
3. Execute the entire script (F5)

The script will:
- Drop and recreate `hr_management_db` if it exists
- Create all tables, views, triggers, procedures, roles, and test data

### Step 2: Configure Connection String

Edit `src/HRManagementSystem/appsettings.json`:

**Windows Authentication (default):**
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=localhost;Database=hr_management_db;Trusted_Connection=True;TrustServerCertificate=True;"
  }
}
```

**SQL Server Authentication:**
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=localhost;Database=hr_management_db;User Id=sa;Password=YourPassword;TrustServerCertificate=True;"
  }
}
```

**Named instance (e.g. SQLEXPRESS):**
```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Server=localhost\\SQLEXPRESS;Database=hr_management_db;Trusted_Connection=True;TrustServerCertificate=True;"
  }
}
```

### Step 3: Build and Run

```powershell
cd src\HRManagementSystem
dotnet restore
dotnet build
dotnet run
```

---

## Database Schema

### Entity Relationship Overview

```
departments ──┬── positions
              └── employees ──┬── employee_contracts
                              ├── employee_salaries ── salary_grades
                              ├── leave_requests ── leave_types
                              ├── attendance_records
                              ├── performance_reviews
                              └── employee_trainings ── training_programs

app_users ── employees (optional link)
audit_log (standalone audit trail)
```

### Tables (14 entities)

| Table | Description | Key Fields |
|-------|-------------|------------|
| `departments` | Organizational units | name, location, budget, manager_id |
| `positions` | Job titles per department | title, min/max salary, job_level |
| `employees` | Core employee records | name, email, hire_date, department_id, position_id |
| `salary_grades` | Pay grade definitions | grade_name, min_amount, max_amount |
| `employee_contracts` | Employment contracts | contract_type, start/end dates |
| `employee_salaries` | Current salary records | amount, grade_id, effective_date |
| `leave_types` | Leave categories | type_name, max_days_per_year, is_paid |
| `leave_requests` | Leave applications | start/end dates, status, approved_by |
| `attendance_records` | Daily attendance | work_date, check_in/out, status |
| `performance_reviews` | Performance evaluations | rating, comments, goals |
| `training_programs` | Training catalog | title, provider, duration, cost |
| `employee_trainings` | Training enrollments | status, score, certificate_number |
| `app_users` | Application users | username, role_name, employee_id |
| `audit_log` | Change audit trail | table_name, action_type, old/new values |

### Additional Attributes (beyond basic fields)

Each entity includes extended attributes such as:
- `phone`, `email`, `national_id`, `gender`, `emergency_contact` (employees)
- `annual_bonus_pct` (salary_grades)
- `probation_months`, `notice_period_days` (contracts)
- `bonus_eligible`, `payment_frequency` (salaries)
- `color_code`, `requires_approval` (leave_types)
- `overtime_hours` (attendance)
- `certificate_number` (trainings)
- `is_active`, `is_deleted`, `created_at`, `updated_at` (soft delete & timestamps)

### Database Roles & Permissions

| Role | Access Level |
|------|-------------|
| `hr_admin_role` | Full SELECT/INSERT/UPDATE/DELETE on all objects |
| `hr_manager_role` | Read/write operational tables; no user management |
| `hr_employee_role` | Read own data via views; create leave requests |
| `hr_guest_role` | Read-only via public views |

### Views

```sql
-- Employee full details with department and position
select * from vw_employee_details;

-- Department headcount and payroll summary
select * from vw_department_summary;

-- Leave balance per employee and leave type
select * from vw_leave_balance;

-- Salary overview with grades
select * from vw_salary_overview;
```

### Stored Procedures

```sql
-- Hire new employee (creates employee + contract + salary in one transaction)
declare @new_id int;
exec sp_hire_employee
    @first_name = N'John', @last_name = N'Doe', @email = N'john.doe@company.com',
    @hire_date = '2024-01-15', @department_id = 2, @position_id = 4,
    @grade_id = 3, @salary_amount = 75000, @new_employee_id = @new_id output;

-- Approve or reject leave request
exec sp_approve_leave_request @request_id = 8, @approver_id = 1, @approve = 1;

-- Transfer employee to new department/position
exec sp_transfer_employee @employee_id = 5, @new_department_id = 3, @new_position_id = 7;

-- Calculate monthly payroll
declare @total decimal(18,2), @count int;
exec sp_process_monthly_payroll @payroll_month = '2024-06-01', @total_amount = @total output, @employee_count = @count output;
```

### Example Queries

```sql
-- Active employees by department
select d.department_name, count(*) as headcount
from employees e
    join departments d on e.department_id = d.department_id
where e.is_deleted = 0 and e.employment_status = N'Active'
group by d.department_name;

-- Pending leave requests
select lr.request_id, e.first_name + N' ' + e.last_name as employee, lt.type_name, lr.start_date, lr.end_date
from leave_requests lr
    join employees e on lr.employee_id = e.employee_id
    join leave_types lt on lr.leave_type_id = lt.leave_type_id
where lr.status = N'Pending' and lr.is_deleted = 0;

-- Audit trail for employees
select * from audit_log where table_name = N'employees' order by changed_at desc;

-- Average performance rating by department
select d.department_name, avg(pr.rating) as avg_rating
from performance_reviews pr
    join employees e on pr.employee_id = e.employee_id
    join departments d on e.department_id = d.department_id
where pr.is_deleted = 0
group by d.department_name;
```

---

## Console Application Usage

After running `dotnet run`, use the hierarchical menu:

```
HR Management System - Main Menu
  1. Organization (Departments, Positions)
  2. Employees & Contracts
  3. Compensation (Grades, Salaries)
  4. Leave Management
  5. Attendance & Performance
  6. Training Programs
  7. System (Users, Audit Log)
  8. Reports & Analytics
  9. Stored Procedures
  10. Test Database Connection
  0. Back / Exit
```

Each entity submenu supports:
- **List all** records
- **View by ID**
- **Create** new record
- **Update** existing record
- **Soft delete** (sets `is_deleted = 1`)
- **Search / Filter** (where applicable)

### Reports Available

1. **Department Summary** — headcount, average salary, total payroll per department
2. **Employee Details** — filterable employee list from view
3. **Leave Balance** — remaining leave days per employee
4. **Salary Overview** — all active salaries with grades
5. **Monthly Payroll** — runs `sp_process_monthly_payroll`
6. **Attendance Statistics** — present/late/absent counts by department

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Connection failed | Verify SQL Server is running; check server name in connection string |
| Login failed | Use Windows Auth or correct SQL credentials |
| Database not found | Run `database/hr_management_system.sql` first |
| Trigger error on salary | Ensure amount is within grade min/max range |
| Leave overlap error | Trigger prevents overlapping approved/pending leave |

---

## Technology Stack

- **Database**: Microsoft SQL Server 2019+
- **Application**: C# .NET 8 Console App
- **Data Access**: ADO.NET (`Microsoft.Data.SqlClient`)
- **Configuration**: `Microsoft.Extensions.Configuration.Json`

---

## License

Educational project — free to use and modify.
