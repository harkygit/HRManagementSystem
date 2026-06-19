/*
    hr management system - complete database script
    sql server 2019+
    run as sa or sysadmin
*/

-- ============================================================
-- 1. database creation
-- ============================================================
use master;
go

if exists (select 1 from sys.databases where name = N'hr_management_db')
begin
    alter database hr_management_db set single_user with rollback immediate;
    drop database hr_management_db;
end
go

create database hr_management_db;
go

use hr_management_db;
go

-- ============================================================
-- 2. tables (12 core entities + audit)
-- ============================================================

create table dbo.departments (
    department_id       int identity(1,1) not null,
    department_name     nvarchar(100)     not null,
    description         nvarchar(500)     null,
    location            nvarchar(200)     null,
    budget              decimal(18,2)     not null default 0,
    phone               nvarchar(20)      null,
    email               nvarchar(100)     null,
    manager_id          int               null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_departments primary key (department_id)
);
go

create table dbo.positions (
    position_id         int identity(1,1) not null,
    position_title      nvarchar(100)     not null,
    description         nvarchar(500)     null,
    department_id       int               not null,
    min_salary          decimal(18,2)     not null default 0,
    max_salary          decimal(18,2)     not null default 0,
    job_level           tinyint           not null default 1,
    required_experience int               not null default 0,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_positions primary key (position_id),
    constraint fk_positions_department foreign key (department_id)
        references dbo.departments (department_id)
);
go

create table dbo.employees (
    employee_id         int identity(1,1) not null,
    first_name          nvarchar(50)      not null,
    last_name           nvarchar(50)      not null,
    email               nvarchar(100)     not null,
    phone               nvarchar(20)      null,
    hire_date           date              not null,
    birth_date          date              null,
    department_id       int               not null,
    position_id         int               not null,
    manager_id          int               null,
    address             nvarchar(300)     null,
    emergency_contact   nvarchar(100)     null,
    employment_status   nvarchar(20)      not null default N'Active',
    gender              char(1)           null,
    national_id         nvarchar(30)      null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_employees primary key (employee_id),
    constraint uq_employees_email unique (email),
    constraint fk_employees_department foreign key (department_id)
        references dbo.departments (department_id),
    constraint fk_employees_position foreign key (position_id)
        references dbo.positions (position_id),
    constraint fk_employees_manager foreign key (manager_id)
        references dbo.employees (employee_id),
    constraint ck_employees_status check (employment_status in (N'Active', N'OnLeave', N'Terminated', N'Probation'))
);
go

alter table dbo.departments
    add constraint fk_departments_manager foreign key (manager_id)
        references dbo.employees (employee_id);
go

create table dbo.salary_grades (
    grade_id            int identity(1,1) not null,
    grade_name          nvarchar(50)      not null,
    min_amount          decimal(18,2)     not null,
    max_amount          decimal(18,2)     not null,
    description         nvarchar(300)     null,
    annual_bonus_pct    decimal(5,2)      not null default 0,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    constraint pk_salary_grades primary key (grade_id),
    constraint uq_salary_grades_name unique (grade_name),
    constraint ck_salary_grades_range check (max_amount >= min_amount)
);
go

create table dbo.employee_contracts (
    contract_id         int identity(1,1) not null,
    employee_id         int               not null,
    contract_type       nvarchar(30)      not null,
    start_date          date              not null,
    end_date            date              null,
    terms               nvarchar(max)     null,
    probation_months    int               not null default 0,
    notice_period_days  int               not null default 30,
    signed_date         date              null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_employee_contracts primary key (contract_id),
    constraint fk_contracts_employee foreign key (employee_id)
        references dbo.employees (employee_id),
    constraint ck_contracts_type check (contract_type in (N'Permanent', N'FixedTerm', N'Internship', N'Contractor'))
);
go

create table dbo.employee_salaries (
    salary_id           int identity(1,1) not null,
    employee_id         int               not null,
    grade_id            int               not null,
    amount              decimal(18,2)     not null,
    effective_date      date              not null,
    currency            char(3)           not null default 'USD',
    payment_frequency   nvarchar(20)      not null default N'Monthly',
    bonus_eligible      bit               not null default 0,
    notes               nvarchar(500)     null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_employee_salaries primary key (salary_id),
    constraint fk_salaries_employee foreign key (employee_id)
        references dbo.employees (employee_id),
    constraint fk_salaries_grade foreign key (grade_id)
        references dbo.salary_grades (grade_id),
    constraint ck_salaries_amount check (amount > 0)
);
go

create table dbo.leave_types (
    leave_type_id       int identity(1,1) not null,
    type_name           nvarchar(50)      not null,
    max_days_per_year   int               not null default 0,
    description         nvarchar(300)     null,
    is_paid             bit               not null default 1,
    requires_approval   bit               not null default 1,
    color_code          nvarchar(7)       null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    constraint pk_leave_types primary key (leave_type_id),
    constraint uq_leave_types_name unique (type_name)
);
go

create table dbo.leave_requests (
    request_id          int identity(1,1) not null,
    employee_id         int               not null,
    leave_type_id       int               not null,
    start_date          date              not null,
    end_date            date              not null,
    status              nvarchar(20)      not null default N'Pending',
    reason              nvarchar(500)     null,
    approved_by         int               null,
    approved_at         datetime2         null,
    rejection_reason    nvarchar(300)     null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_leave_requests primary key (request_id),
    constraint fk_leave_employee foreign key (employee_id)
        references dbo.employees (employee_id),
    constraint fk_leave_type foreign key (leave_type_id)
        references dbo.leave_types (leave_type_id),
    constraint fk_leave_approver foreign key (approved_by)
        references dbo.employees (employee_id),
    constraint ck_leave_dates check (end_date >= start_date),
    constraint ck_leave_status check (status in (N'Pending', N'Approved', N'Rejected', N'Cancelled'))
);
go

create table dbo.attendance_records (
    attendance_id       int identity(1,1) not null,
    employee_id         int               not null,
    work_date           date              not null,
    check_in            time              null,
    check_out           time              null,
    status              nvarchar(20)      not null default N'Present',
    overtime_hours      decimal(5,2)      not null default 0,
    notes               nvarchar(300)     null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    constraint pk_attendance_records primary key (attendance_id),
    constraint fk_attendance_employee foreign key (employee_id)
        references dbo.employees (employee_id),
    constraint uq_attendance_employee_date unique (employee_id, work_date),
    constraint ck_attendance_status check (status in (N'Present', N'Absent', N'Late', N'Remote', N'HalfDay'))
);
go

create table dbo.performance_reviews (
    review_id           int identity(1,1) not null,
    employee_id         int               not null,
    reviewer_id         int               not null,
    review_date         date              not null,
    rating              decimal(3,1)      not null,
    comments            nvarchar(max)     null,
    goals               nvarchar(max)     null,
    next_review_date    date              null,
    review_period       nvarchar(20)      null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_performance_reviews primary key (review_id),
    constraint fk_review_employee foreign key (employee_id)
        references dbo.employees (employee_id),
    constraint fk_review_reviewer foreign key (reviewer_id)
        references dbo.employees (employee_id),
    constraint ck_review_rating check (rating between 1.0 and 5.0)
);
go

create table dbo.training_programs (
    program_id          int identity(1,1) not null,
    program_title       nvarchar(150)     not null,
    description         nvarchar(max)     null,
    provider            nvarchar(100)     null,
    duration_hours      int               not null default 0,
    start_date          date              null,
    end_date            date              null,
    capacity            int               not null default 20,
    cost                decimal(18,2)     not null default 0,
    location            nvarchar(200)     null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    constraint pk_training_programs primary key (program_id)
);
go

create table dbo.employee_trainings (
    training_id         int identity(1,1) not null,
    employee_id         int               not null,
    program_id          int               not null,
    enrollment_date     date              not null,
    completion_date     date              null,
    status              nvarchar(20)      not null default N'Enrolled',
    score               decimal(5,2)      null,
    certificate_number  nvarchar(50)      null,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    updated_at          datetime2         null,
    constraint pk_employee_trainings primary key (training_id),
    constraint fk_training_employee foreign key (employee_id)
        references dbo.employees (employee_id),
    constraint fk_training_program foreign key (program_id)
        references dbo.training_programs (program_id),
    constraint ck_training_status check (status in (N'Enrolled', N'InProgress', N'Completed', N'Failed', N'Cancelled'))
);
go

create table dbo.app_users (
    user_id             int identity(1,1) not null,
    username            nvarchar(50)      not null,
    password_hash       nvarchar(256)     not null,
    role_name           nvarchar(30)      not null,
    employee_id         int               null,
    last_login          datetime2         null,
    failed_attempts     int               not null default 0,
    is_active           bit               not null default 1,
    is_deleted          bit               not null default 0,
    created_at          datetime2         not null default sysutcdatetime(),
    constraint pk_app_users primary key (user_id),
    constraint uq_app_users_username unique (username),
    constraint fk_users_employee foreign key (employee_id)
        references dbo.employees (employee_id),
    constraint ck_users_role check (role_name in (N'Administrator', N'Manager', N'Employee', N'Guest'))
);
go

create table dbo.audit_log (
    log_id              bigint identity(1,1) not null,
    table_name          nvarchar(100)     not null,
    record_id           int               not null,
    action_type         char(1)           not null,
    old_values          nvarchar(max)     null,
    new_values          nvarchar(max)     null,
    changed_by          nvarchar(100)     not null default suser_sname(),
    changed_at          datetime2         not null default sysutcdatetime(),
    constraint pk_audit_log primary key (log_id),
    constraint ck_audit_action check (action_type in ('I', 'U', 'D'))
);
go

-- ============================================================
-- 3. indexes
-- ============================================================
create index ix_employees_department on dbo.employees (department_id) where is_deleted = 0;
create index ix_employees_position on dbo.employees (position_id) where is_deleted = 0;
create index ix_leave_requests_employee on dbo.leave_requests (employee_id, status);
create index ix_attendance_employee_date on dbo.attendance_records (employee_id, work_date);
create index ix_audit_log_table on dbo.audit_log (table_name, changed_at desc);
go

-- ============================================================
-- 4. views
-- ============================================================
create or alter view dbo.vw_employee_details
as
select
    e.employee_id,
    e.first_name + N' ' + e.last_name as full_name,
    e.email,
    e.phone,
    e.hire_date,
    e.employment_status,
    d.department_name,
    p.position_title,
    m.first_name + N' ' + m.last_name as manager_name,
    e.is_active
from dbo.employees e
    inner join dbo.departments d on e.department_id = d.department_id
    inner join dbo.positions p on e.position_id = p.position_id
    left join dbo.employees m on e.manager_id = m.employee_id
where e.is_deleted = 0;
go

create or alter view dbo.vw_department_summary
as
select
    d.department_id,
    d.department_name,
    d.location,
    d.budget,
    count(e.employee_id) as employee_count,
    avg(es.amount) as avg_salary,
    sum(es.amount) as total_payroll
from dbo.departments d
    left join dbo.employees e on d.department_id = e.department_id and e.is_deleted = 0 and e.is_active = 1
    left join dbo.employee_salaries es on e.employee_id = es.employee_id and es.is_deleted = 0 and es.is_active = 1
where d.is_deleted = 0
group by d.department_id, d.department_name, d.location, d.budget;
go

create or alter view dbo.vw_leave_balance
as
select
    e.employee_id,
    e.first_name + N' ' + e.last_name as full_name,
    lt.type_name,
    lt.max_days_per_year,
    isnull(sum(datediff(day, lr.start_date, lr.end_date) + 1), 0) as days_used,
    lt.max_days_per_year - isnull(sum(datediff(day, lr.start_date, lr.end_date) + 1), 0) as days_remaining
from dbo.employees e
    cross join dbo.leave_types lt
    left join dbo.leave_requests lr
        on e.employee_id = lr.employee_id
        and lr.leave_type_id = lt.leave_type_id
        and lr.status = N'Approved'
        and lr.is_deleted = 0
        and year(lr.start_date) = year(getdate())
where e.is_deleted = 0 and e.is_active = 1 and lt.is_deleted = 0
group by e.employee_id, e.first_name, e.last_name, lt.type_name, lt.max_days_per_year;
go

create or alter view dbo.vw_salary_overview
as
select
    e.employee_id,
    e.first_name + N' ' + e.last_name as full_name,
    d.department_name,
    p.position_title,
    sg.grade_name,
    es.amount,
    es.currency,
    es.payment_frequency,
    es.effective_date,
    es.bonus_eligible
from dbo.employee_salaries es
    inner join dbo.employees e on es.employee_id = e.employee_id
    inner join dbo.departments d on e.department_id = d.department_id
    inner join dbo.positions p on e.position_id = p.position_id
    inner join dbo.salary_grades sg on es.grade_id = sg.grade_id
where es.is_deleted = 0 and es.is_active = 1 and e.is_deleted = 0;
go

-- ============================================================
-- 5. triggers
-- ============================================================

-- audit trigger for employees
create or alter trigger dbo.trg_employees_audit
on dbo.employees
after insert, update, delete
as
begin
    set nocount on;

    insert into dbo.audit_log (table_name, record_id, action_type, old_values, new_values, changed_by)
    select N'employees', d.employee_id, 'D',
        (select d.* for json auto, without_array_wrapper), null, suser_sname()
    from deleted d
    where not exists (select 1 from inserted);

    insert into dbo.audit_log (table_name, record_id, action_type, old_values, new_values, changed_by)
    select N'employees', i.employee_id,
        case when d.employee_id is null then 'I' else 'U' end,
        (select d.* for json auto, without_array_wrapper),
        (select i.* for json auto, without_array_wrapper),
        suser_sname()
    from inserted i
    left join deleted d on i.employee_id = d.employee_id;
end;
go

-- business rule: validate leave request dates and overlap
create or alter trigger dbo.trg_leave_requests_validate
on dbo.leave_requests
after insert, update
as
begin
    set nocount on;

    if exists (
        select 1 from inserted i
        where i.end_date < i.start_date
    )
    begin
        raiserror(N'leave end date cannot be before start date.', 16, 1);
        rollback transaction;
        return;
    end

    if exists (
        select 1 from inserted i
        inner join dbo.leave_requests lr
            on i.employee_id = lr.employee_id
            and lr.request_id <> i.request_id
            and lr.is_deleted = 0
            and lr.status in (N'Pending', N'Approved')
            and i.start_date <= lr.end_date
            and i.end_date >= lr.start_date
    )
    begin
        raiserror(N'leave request overlaps with an existing request.', 16, 1);
        rollback transaction;
        return;
    end
end;
go

-- audit trigger for salaries
create or alter trigger dbo.trg_employee_salaries_audit
on dbo.employee_salaries
after insert, update, delete
as
begin
    set nocount on;

    insert into dbo.audit_log (table_name, record_id, action_type, old_values, new_values, changed_by)
    select N'employee_salaries', d.salary_id, 'D',
        (select d.* for json auto, without_array_wrapper), null, suser_sname()
    from deleted d
    where not exists (select 1 from inserted);

    insert into dbo.audit_log (table_name, record_id, action_type, old_values, new_values, changed_by)
    select N'employee_salaries', i.salary_id,
        case when d.salary_id is null then 'I' else 'U' end,
        (select d.* for json auto, without_array_wrapper),
        (select i.* for json auto, without_array_wrapper),
        suser_sname()
    from inserted i
    left join deleted d on i.salary_id = d.salary_id;
end;
go

-- business rule: salary must fit grade range
create or alter trigger dbo.trg_employee_salaries_validate
on dbo.employee_salaries
after insert, update
as
begin
    set nocount on;

    if exists (
        select 1
        from inserted i
        inner join dbo.salary_grades sg on i.grade_id = sg.grade_id
        where i.amount < sg.min_amount or i.amount > sg.max_amount
    )
    begin
        raiserror(N'salary amount must be within the grade min/max range.', 16, 1);
        rollback transaction;
        return;
    end
end;
go

-- ============================================================
-- 6. stored procedures
-- ============================================================

-- sp: hire new employee (transaction)
create or alter procedure dbo.sp_hire_employee
    @first_name         nvarchar(50),
    @last_name          nvarchar(50),
    @email              nvarchar(100),
    @phone              nvarchar(20) = null,
    @hire_date          date,
    @department_id      int,
    @position_id        int,
    @manager_id         int = null,
    @grade_id           int,
    @salary_amount      decimal(18,2),
    @contract_type      nvarchar(30) = N'Permanent',
    @new_employee_id    int output
as
begin
    set nocount on;
    set xact_abort on;

    begin try
        begin transaction;

        insert into dbo.employees (
            first_name, last_name, email, phone, hire_date,
            department_id, position_id, manager_id, employment_status
        )
        values (
            @first_name, @last_name, @email, @phone, @hire_date,
            @department_id, @position_id, @manager_id, N'Active'
        );

        set @new_employee_id = scope_identity();

        insert into dbo.employee_contracts (
            employee_id, contract_type, start_date, signed_date
        )
        values (
            @new_employee_id, @contract_type, @hire_date, @hire_date
        );

        insert into dbo.employee_salaries (
            employee_id, grade_id, amount, effective_date
        )
        values (
            @new_employee_id, @grade_id, @salary_amount, @hire_date
        );

        commit transaction;
    end try
    begin catch
        if @@trancount > 0
            rollback transaction;

        declare @err_msg nvarchar(4000) = error_message();
        raiserror(N'sp_hire_employee failed: %s', 16, 1, @err_msg);
    end catch
end;
go

-- sp: approve leave request
create or alter procedure dbo.sp_approve_leave_request
    @request_id     int,
    @approver_id    int,
    @approve        bit = 1,
    @reject_reason  nvarchar(300) = null
as
begin
    set nocount on;
    set xact_abort on;

    begin try
        begin transaction;

        if not exists (
            select 1 from dbo.leave_requests
            where request_id = @request_id and status = N'Pending' and is_deleted = 0
        )
        begin
            raiserror(N'leave request not found or not pending.', 16, 1);
            rollback transaction;
            return;
        end

        if @approve = 1
        begin
            update dbo.leave_requests
            set status = N'Approved',
                approved_by = @approver_id,
                approved_at = sysutcdatetime(),
                updated_at = sysutcdatetime()
            where request_id = @request_id;
        end
        else
        begin
            update dbo.leave_requests
            set status = N'Rejected',
                approved_by = @approver_id,
                approved_at = sysutcdatetime(),
                rejection_reason = @reject_reason,
                updated_at = sysutcdatetime()
            where request_id = @request_id;
        end

        commit transaction;
    end try
    begin catch
        if @@trancount > 0
            rollback transaction;

        declare @err_msg nvarchar(4000) = error_message();
        raiserror(N'sp_approve_leave_request failed: %s', 16, 1, @err_msg);
    end catch
end;
go

-- sp: transfer employee to another department/position
create or alter procedure dbo.sp_transfer_employee
    @employee_id        int,
    @new_department_id  int,
    @new_position_id    int,
    @new_manager_id     int = null,
    @effective_date     date = null
as
begin
    set nocount on;
    set xact_abort on;

    if @effective_date is null
        set @effective_date = cast(getdate() as date);

    begin try
        begin transaction;

        if not exists (
            select 1 from dbo.employees
            where employee_id = @employee_id and is_deleted = 0 and is_active = 1
        )
        begin
            raiserror(N'employee not found or inactive.', 16, 1);
            rollback transaction;
            return;
        end

        update dbo.employees
        set department_id = @new_department_id,
            position_id = @new_position_id,
            manager_id = @new_manager_id,
            updated_at = sysutcdatetime()
        where employee_id = @employee_id;

        commit transaction;
    end try
    begin catch
        if @@trancount > 0
            rollback transaction;

        declare @err_msg nvarchar(4000) = error_message();
        raiserror(N'sp_transfer_employee failed: %s', 16, 1, @err_msg);
    end catch
end;
go

-- sp: monthly payroll summary
create or alter procedure dbo.sp_process_monthly_payroll
    @payroll_month  date,
    @total_amount   decimal(18,2) output,
    @employee_count int output
as
begin
    set nocount on;
    set xact_abort on;

    begin try
        begin transaction;

        select
            @total_amount = isnull(sum(es.amount), 0),
            @employee_count = count(distinct e.employee_id)
        from dbo.employees e
            inner join dbo.employee_salaries es
                on e.employee_id = es.employee_id
                and es.is_active = 1
                and es.is_deleted = 0
                and es.effective_date <= eomonth(@payroll_month)
        where e.is_active = 1
            and e.is_deleted = 0
            and e.employment_status = N'Active';

        insert into dbo.audit_log (table_name, record_id, action_type, new_values, changed_by)
        values (
            N'payroll',
            0,
            'I',
            N'{"month":"' + convert(nvarchar(10), @payroll_month, 120)
                + N'","total":' + cast(@total_amount as nvarchar(20))
                + N',"count":' + cast(@employee_count as nvarchar(10)) + N'}',
            suser_sname()
        );

        commit transaction;
    end try
    begin catch
        if @@trancount > 0
            rollback transaction;

        declare @err_msg nvarchar(4000) = error_message();
        raiserror(N'sp_process_monthly_payroll failed: %s', 16, 1, @err_msg);
    end catch
end;
go

-- ============================================================
-- 7. database roles and permissions
-- ============================================================

if not exists (select 1 from sys.database_principals where name = N'hr_admin_role')
    create role hr_admin_role;
if not exists (select 1 from sys.database_principals where name = N'hr_manager_role')
    create role hr_manager_role;
if not exists (select 1 from sys.database_principals where name = N'hr_employee_role')
    create role hr_employee_role;
if not exists (select 1 from sys.database_principals where name = N'hr_guest_role')
    create role hr_guest_role;
go

-- admin: full access
grant select, insert, update, delete on schema::dbo to hr_admin_role;
grant execute on schema::dbo to hr_admin_role;

-- manager: read/write operational tables, no user management
grant select, insert, update on dbo.departments to hr_manager_role;
grant select, insert, update on dbo.positions to hr_manager_role;
grant select, insert, update on dbo.employees to hr_manager_role;
grant select, insert, update on dbo.employee_contracts to hr_manager_role;
grant select, insert, update on dbo.employee_salaries to hr_manager_role;
grant select on dbo.salary_grades to hr_manager_role;
grant select, insert, update on dbo.leave_types to hr_manager_role;
grant select, insert, update on dbo.leave_requests to hr_manager_role;
grant select, insert, update on dbo.attendance_records to hr_manager_role;
grant select, insert, update on dbo.performance_reviews to hr_manager_role;
grant select, insert, update on dbo.training_programs to hr_manager_role;
grant select, insert, update on dbo.employee_trainings to hr_manager_role;
grant select on dbo.audit_log to hr_manager_role;
grant select on dbo.vw_employee_details to hr_manager_role;
grant select on dbo.vw_department_summary to hr_manager_role;
grant select on dbo.vw_leave_balance to hr_manager_role;
grant select on dbo.vw_salary_overview to hr_manager_role;
grant execute on dbo.sp_hire_employee to hr_manager_role;
grant execute on dbo.sp_approve_leave_request to hr_manager_role;
grant execute on dbo.sp_transfer_employee to hr_manager_role;
grant execute on dbo.sp_process_monthly_payroll to hr_manager_role;
deny select, insert, update, delete on dbo.app_users to hr_manager_role;

-- employee: limited read + own leave/attendance
grant select on dbo.vw_employee_details to hr_employee_role;
grant select on dbo.vw_leave_balance to hr_employee_role;
grant select on dbo.leave_types to hr_employee_role;
grant select, insert on dbo.leave_requests to hr_employee_role;
grant select on dbo.attendance_records to hr_employee_role;
grant select on dbo.training_programs to hr_employee_role;
grant select on dbo.employee_trainings to hr_employee_role;
grant select on dbo.performance_reviews to hr_employee_role;
deny select on dbo.employee_salaries to hr_employee_role;
deny select on dbo.vw_salary_overview to hr_employee_role;
deny select on dbo.app_users to hr_employee_role;

-- guest: read-only via views
grant select on dbo.vw_employee_details to hr_guest_role;
grant select on dbo.vw_department_summary to hr_guest_role;
grant select on dbo.training_programs to hr_guest_role;
deny select on dbo.employee_salaries to hr_guest_role;
deny select on dbo.app_users to hr_guest_role;
deny select on dbo.audit_log to hr_guest_role;
go

-- create login users for demo (optional - skip if using windows auth only)
-- uncomment if needed:
/*
if not exists (select 1 from sys.server_principals where name = N'hr_app_user')
    create login hr_app_user with password = N'HrApp@2024!';
if not exists (select 1 from sys.database_principals where name = N'hr_app_user')
    create user hr_app_user for login hr_app_user;
alter role hr_admin_role add member hr_app_user;
*/

-- ============================================================
-- 8. test data
-- ============================================================

set identity_insert dbo.departments on;
insert into dbo.departments (department_id, department_name, description, location, budget, phone, email, is_active, is_deleted)
values
    (1, N'Human Resources', N'HR and people operations', N'Building A, Floor 2', 500000.00, N'+1-555-0101', N'hr@company.com', 1, 0),
    (2, N'Information Technology', N'Software and infrastructure', N'Building B, Floor 3', 1200000.00, N'+1-555-0102', N'it@company.com', 1, 0),
    (3, N'Finance', N'Accounting and financial planning', N'Building A, Floor 1', 800000.00, N'+1-555-0103', N'finance@company.com', 1, 0),
    (4, N'Marketing', N'Brand and digital marketing', N'Building C, Floor 1', 600000.00, N'+1-555-0104', N'marketing@company.com', 1, 0),
    (5, N'Operations', N'Business operations and logistics', N'Building D, Floor 1', 900000.00, N'+1-555-0105', N'ops@company.com', 1, 0),
    (6, N'Legal', N'Legal compliance and contracts', N'Building A, Floor 3', 400000.00, N'+1-555-0106', N'legal@company.com', 1, 0);
set identity_insert dbo.departments off;
go

insert into dbo.positions (position_title, description, department_id, min_salary, max_salary, job_level, required_experience)
values
    (N'HR Director', N'Leads HR department', 1, 90000, 130000, 5, 10),
    (N'HR Specialist', N'Recruitment and onboarding', 1, 45000, 65000, 3, 3),
    (N'IT Director', N'Leads technology strategy', 2, 100000, 150000, 5, 12),
    (N'Software Engineer', N'Application development', 2, 70000, 110000, 3, 2),
    (N'DevOps Engineer', N'Infrastructure and CI/CD', 2, 75000, 115000, 3, 4),
    (N'CFO', N'Chief Financial Officer', 3, 120000, 180000, 5, 15),
    (N'Accountant', N'Financial reporting', 3, 50000, 75000, 2, 3),
    (N'Marketing Manager', N'Campaign management', 4, 65000, 95000, 4, 6),
    (N'Content Specialist', N'Content creation', 4, 40000, 60000, 2, 2),
    (N'Operations Manager', N'Process optimization', 5, 70000, 100000, 4, 7),
    (N'Logistics Coordinator', N'Supply chain coordination', 5, 40000, 55000, 2, 2),
    (N'Legal Counsel', N'Corporate legal affairs', 6, 90000, 140000, 5, 8),
    (N'Paralegal', N'Legal support', 6, 40000, 58000, 2, 2),
    (N'QA Engineer', N'Quality assurance', 2, 55000, 85000, 2, 2),
    (N'Financial Analyst', N'Budget analysis', 3, 55000, 80000, 3, 4);
go

insert into dbo.salary_grades (grade_name, min_amount, max_amount, description, annual_bonus_pct)
values
    (N'Grade A - Executive', 100000, 200000, N'C-level and directors', 20.00),
    (N'Grade B - Senior', 70000, 120000, N'Senior managers and leads', 15.00),
    (N'Grade C - Mid', 45000, 80000, N'Mid-level professionals', 10.00),
    (N'Grade D - Junior', 30000, 55000, N'Entry and junior staff', 5.00),
    (N'Grade E - Intern', 20000, 35000, N'Interns and trainees', 0.00);
go

insert into dbo.leave_types (type_name, max_days_per_year, description, is_paid, requires_approval, color_code)
values
    (N'Annual Leave', 20, N'Paid vacation days', 1, 1, N'#4CAF50'),
    (N'Sick Leave', 10, N'Medical leave with certificate', 1, 1, N'#FF9800'),
    (N'Personal Leave', 5, N'Personal matters', 0, 1, N'#2196F3'),
    (N'Parental Leave', 90, N'Childbirth and childcare', 1, 1, N'#9C27B0'),
    (N'Unpaid Leave', 30, N'Extended unpaid absence', 0, 1, N'#607D8B'),
    (N'Bereavement', 5, N'Family loss', 1, 0, N'#795548');
go

insert into dbo.training_programs (program_title, description, provider, duration_hours, start_date, end_date, capacity, cost, location)
values
    (N'Leadership Excellence', N'Management skills for team leads', N'Internal Academy', 40, '2024-03-01', '2024-03-15', 20, 0, N'Conference Room A'),
    (N'Azure Cloud Fundamentals', N'Microsoft Azure basics', N'Microsoft Learn', 24, '2024-04-01', '2024-04-30', 30, 500, N'Online'),
    (N'Agile Scrum Master', N'Scrum methodology certification', N'Scrum Alliance', 16, '2024-05-10', '2024-05-12', 15, 1200, N'Hotel Grand'),
    (N'Financial Compliance 2024', N'Regulatory updates for finance', N'Finance Institute', 8, '2024-06-01', '2024-06-02', 25, 800, N'Building A'),
    (N'Diversity & Inclusion Workshop', N'Workplace culture training', N'HR Partners', 4, '2024-07-15', '2024-07-15', 50, 0, N'Auditorium'),
    (N'Cybersecurity Awareness', N'Security best practices', N'InfoSec Corp', 6, '2024-08-01', '2024-08-01', 100, 200, N'Online'),
    (N'Project Management PMP Prep', N'PMP exam preparation', N'PMI Academy', 35, '2024-09-01', '2024-10-15', 12, 2500, N'Online'),
    (N'Effective Communication', N'Soft skills for all staff', N'Internal Academy', 8, '2024-11-01', '2024-11-02', 40, 0, N'Room B201');
go

-- employees (30 records)
insert into dbo.employees (first_name, last_name, email, phone, hire_date, birth_date, department_id, position_id, manager_id, address, emergency_contact, employment_status, gender, national_id)
values
    (N'Alice', N'Johnson', N'alice.johnson@company.com', N'+1-555-1001', '2018-01-15', '1985-03-20', 1, 1, null, N'123 Oak St', N'Bob Johnson +1-555-9001', N'Active', 'F', N'ID-100001'),
    (N'Bob', N'Smith', N'bob.smith@company.com', N'+1-555-1002', '2019-06-01', '1990-07-12', 1, 2, 1, N'456 Pine Ave', N'Jane Smith +1-555-9002', N'Active', 'M', N'ID-100002'),
    (N'Carol', N'Williams', N'carol.williams@company.com', N'+1-555-1003', '2017-03-10', '1982-11-05', 2, 3, null, N'789 Elm Rd', N'Dave Williams +1-555-9003', N'Active', 'F', N'ID-100003'),
    (N'David', N'Brown', N'david.brown@company.com', N'+1-555-1004', '2020-02-20', '1993-01-28', 2, 4, 3, N'321 Maple Dr', N'Lisa Brown +1-555-9004', N'Active', 'M', N'ID-100004'),
    (N'Emma', N'Davis', N'emma.davis@company.com', N'+1-555-1005', '2021-08-15', '1995-09-14', 2, 4, 3, N'654 Cedar Ln', N'Tom Davis +1-555-9005', N'Active', 'F', N'ID-100005'),
    (N'Frank', N'Miller', N'frank.miller@company.com', N'+1-555-1006', '2019-11-01', '1988-04-22', 2, 5, 3, N'987 Birch Way', N'Ann Miller +1-555-9006', N'Active', 'M', N'ID-100006'),
    (N'Grace', N'Wilson', N'grace.wilson@company.com', N'+1-555-1007', '2016-05-20', '1980-12-30', 3, 6, null, N'147 Spruce Ct', N'Paul Wilson +1-555-9007', N'Active', 'F', N'ID-100007'),
    (N'Henry', N'Moore', N'henry.moore@company.com', N'+1-555-1008', '2020-09-10', '1991-06-18', 3, 7, 7, N'258 Willow Pl', N'Kate Moore +1-555-9008', N'Active', 'M', N'ID-100008'),
    (N'Ivy', N'Taylor', N'ivy.taylor@company.com', N'+1-555-1009', '2022-01-05', '1994-02-25', 3, 15, 7, N'369 Ash Blvd', N'Mark Taylor +1-555-9009', N'Active', 'F', N'ID-100009'),
    (N'Jack', N'Anderson', N'jack.anderson@company.com', N'+1-555-1010', '2018-07-22', '1987-08-09', 4, 8, null, N'741 Poplar St', N'Sara Anderson +1-555-9010', N'Active', 'M', N'ID-100010'),
    (N'Karen', N'Thomas', N'karen.thomas@company.com', N'+1-555-1011', '2021-04-12', '1996-03-17', 4, 9, 10, N'852 Hickory Ave', N'Jim Thomas +1-555-9011', N'Active', 'F', N'ID-100011'),
    (N'Leo', N'Jackson', N'leo.jackson@company.com', N'+1-555-1012', '2019-02-28', '1989-10-03', 5, 10, null, N'963 Sycamore Rd', N'Nina Jackson +1-555-9012', N'Active', 'M', N'ID-100012'),
    (N'Mia', N'White', N'mia.white@company.com', N'+1-555-1013', '2020-11-15', '1992-05-21', 5, 11, 12, N'159 Dogwood Dr', N'Chris White +1-555-9013', N'Active', 'F', N'ID-100013'),
    (N'Noah', N'Harris', N'noah.harris@company.com', N'+1-555-1014', '2017-09-01', '1983-07-07', 6, 12, null, N'357 Magnolia Ln', N'Ella Harris +1-555-9014', N'Active', 'M', N'ID-100014'),
    (N'Olivia', N'Martin', N'olivia.martin@company.com', N'+1-555-1015', '2022-06-20', '1997-11-11', 6, 13, 14, N'468 Redwood Way', N'Ben Martin +1-555-9015', N'Active', 'F', N'ID-100015'),
    (N'Peter', N'Garcia', N'peter.garcia@company.com', N'+1-555-1016', '2023-01-10', '1998-04-04', 2, 14, 3, N'579 Cypress Ct', N'Ana Garcia +1-555-9016', N'Probation', 'M', N'ID-100016'),
    (N'Quinn', N'Rodriguez', N'quinn.rodriguez@company.com', N'+1-555-1017', '2023-03-15', '1999-08-19', 2, 4, 3, N'680 Juniper Pl', N'Luis Rodriguez +1-555-9017', N'Probation', 'F', N'ID-100017'),
    (N'Rachel', N'Lee', N'rachel.lee@company.com', N'+1-555-1018', '2021-10-01', '1993-12-28', 1, 2, 1, N'791 Fir Blvd', N'Kevin Lee +1-555-9018', N'Active', 'F', N'ID-100018'),
    (N'Samuel', N'Walker', N'samuel.walker@company.com', N'+1-555-1019', '2020-05-18', '1990-01-15', 3, 7, 7, N'802 Hemlock St', N'Laura Walker +1-555-9019', N'Active', 'M', N'ID-100019'),
    (N'Tina', N'Hall', N'tina.hall@company.com', N'+1-555-1020', '2022-08-22', '1995-06-30', 4, 9, 10, N'913 Alder Ave', N'Rick Hall +1-555-9020', N'Active', 'F', N'ID-100020'),
    (N'Uma', N'Allen', N'uma.allen@company.com', N'+1-555-1021', '2019-12-05', '1986-09-23', 5, 11, 12, N'024 Beech Rd', N'Steve Allen +1-555-9021', N'Active', 'F', N'ID-100021'),
    (N'Victor', N'Young', N'victor.young@company.com', N'+1-555-1022', '2018-04-18', '1984-02-14', 2, 5, 3, N'135 Chestnut Dr', N'Mary Young +1-555-9022', N'Active', 'M', N'ID-100022'),
    (N'Wendy', N'King', N'wendy.king@company.com', N'+1-555-1023', '2021-07-07', '1994-10-08', 3, 15, 7, N'246 Walnut Ln', N'John King +1-555-9023', N'Active', 'F', N'ID-100023'),
    (N'Xavier', N'Wright', N'xavier.wright@company.com', N'+1-555-1024', '2020-03-25', '1991-03-31', 4, 8, 10, N'357 Pecan Way', N'Helen Wright +1-555-9024', N'OnLeave', 'M', N'ID-100024'),
    (N'Yara', N'Lopez', N'yara.lopez@company.com', N'+1-555-1025', '2022-11-14', '1996-07-16', 6, 13, 14, N'468 Palm Ct', N'Carlos Lopez +1-555-9025', N'Active', 'F', N'ID-100025'),
    (N'Zach', N'Hill', N'zach.hill@company.com', N'+1-555-1026', '2023-06-01', '2000-05-05', 2, 4, 3, N'579 Olive Pl', N'Diana Hill +1-555-9026', N'Probation', 'M', N'ID-100026'),
    (N'Amy', N'Scott', N'amy.scott@company.com', N'+1-555-1027', '2017-08-30', '1981-11-27', 1, 2, 1, N'680 Laurel Blvd', N'George Scott +1-555-9027', N'Active', 'F', N'ID-100027'),
    (N'Brian', N'Green', N'brian.green@company.com', N'+1-555-1028', '2019-05-12', '1988-12-03', 5, 10, 12, N'791 Ivy St', N'Patricia Green +1-555-9028', N'Active', 'M', N'ID-100028'),
    (N'Claire', N'Adams', N'claire.adams@company.com', N'+1-555-1029', '2021-02-28', '1993-04-18', 4, 9, 10, N'802 Fern Ave', N'Michael Adams +1-555-9029', N'Terminated', 'F', N'ID-100029'),
    (N'Daniel', N'Baker', N'daniel.baker@company.com', N'+1-555-1030', '2020-10-20', '1992-08-22', 3, 7, 7, N'913 Moss Rd', N'Susan Baker +1-555-9030', N'Active', 'M', N'ID-100030');
go

-- update department managers
update dbo.departments set manager_id = 1 where department_id = 1;
update dbo.departments set manager_id = 3 where department_id = 2;
update dbo.departments set manager_id = 7 where department_id = 3;
update dbo.departments set manager_id = 10 where department_id = 4;
update dbo.departments set manager_id = 12 where department_id = 5;
update dbo.departments set manager_id = 14 where department_id = 6;
go

-- contracts
insert into dbo.employee_contracts (employee_id, contract_type, start_date, end_date, probation_months, notice_period_days, signed_date)
select employee_id, N'Permanent', hire_date, null, 3, 30, hire_date
from dbo.employees where employee_id <= 15;

insert into dbo.employee_contracts (employee_id, contract_type, start_date, end_date, probation_months, notice_period_days, signed_date)
select employee_id, N'FixedTerm', hire_date, dateadd(year, 1, hire_date), 6, 14, hire_date
from dbo.employees where employee_id between 16 and 26;

insert into dbo.employee_contracts (employee_id, contract_type, start_date, end_date, probation_months, notice_period_days, signed_date)
select employee_id, N'Permanent', hire_date, null, 3, 30, hire_date
from dbo.employees where employee_id >= 27;
go

-- salaries
insert into dbo.employee_salaries (employee_id, grade_id, amount, effective_date, currency, payment_frequency, bonus_eligible)
values
    (1, 2, 115000, '2018-01-15', 'USD', N'Monthly', 1),
    (2, 3, 52000, '2019-06-01', 'USD', N'Monthly', 1),
    (3, 2, 125000, '2017-03-10', 'USD', N'Monthly', 1),
    (4, 3, 85000, '2020-02-20', 'USD', N'Monthly', 1),
    (5, 3, 78000, '2021-08-15', 'USD', N'Monthly', 1),
    (6, 3, 92000, '2019-11-01', 'USD', N'Monthly', 1),
    (7, 1, 155000, '2016-05-20', 'USD', N'Monthly', 1),
    (8, 3, 62000, '2020-09-10', 'USD', N'Monthly', 1),
    (9, 3, 68000, '2022-01-05', 'USD', N'Monthly', 1),
    (10, 2, 88000, '2018-07-22', 'USD', N'Monthly', 1),
    (11, 4, 48000, '2021-04-12', 'USD', N'Monthly', 0),
    (12, 2, 95000, '2019-02-28', 'USD', N'Monthly', 1),
    (13, 4, 46000, '2020-11-15', 'USD', N'Monthly', 0),
    (14, 2, 118000, '2017-09-01', 'USD', N'Monthly', 1),
    (15, 4, 44000, '2022-06-20', 'USD', N'Monthly', 0),
    (16, 4, 58000, '2023-01-10', 'USD', N'Monthly', 0),
    (17, 4, 55000, '2023-03-15', 'USD', N'Monthly', 0),
    (18, 3, 54000, '2021-10-01', 'USD', N'Monthly', 1),
    (19, 3, 60000, '2020-05-18', 'USD', N'Monthly', 1),
    (20, 4, 47000, '2022-08-22', 'USD', N'Monthly', 0),
    (21, 4, 45000, '2019-12-05', 'USD', N'Monthly', 0),
    (22, 3, 98000, '2018-04-18', 'USD', N'Monthly', 1),
    (23, 3, 72000, '2021-07-07', 'USD', N'Monthly', 1),
    (24, 2, 82000, '2020-03-25', 'USD', N'Monthly', 1),
    (25, 4, 42000, '2022-11-14', 'USD', N'Monthly', 0),
    (26, 5, 32000, '2023-06-01', 'USD', N'Monthly', 0),
    (27, 3, 56000, '2017-08-30', 'USD', N'Monthly', 1),
    (28, 2, 92000, '2019-05-12', 'USD', N'Monthly', 1),
    (29, 4, 45000, '2021-02-28', 'USD', N'Monthly', 0),
    (30, 3, 64000, '2020-10-20', 'USD', N'Monthly', 1);
go

-- leave requests (25 records)
insert into dbo.leave_requests (employee_id, leave_type_id, start_date, end_date, status, reason, approved_by, approved_at)
values
    (2, 1, '2024-07-01', '2024-07-10', N'Approved', N'Summer vacation', 1, '2024-06-15'),
    (4, 1, '2024-08-05', '2024-08-12', N'Approved', N'Family trip', 3, '2024-07-20'),
    (5, 2, '2024-06-10', '2024-06-12', N'Approved', N'Flu recovery', 3, '2024-06-09'),
    (8, 1, '2024-09-01', '2024-09-07', N'Pending', N'Holiday', null, null),
    (11, 3, '2024-07-20', '2024-07-20', N'Approved', N'Personal errand', 10, '2024-07-18'),
    (13, 1, '2024-10-01', '2024-10-05', N'Pending', N'Rest', null, null),
    (18, 1, '2024-08-15', '2024-08-20', N'Approved', N'Travel', 1, '2024-08-01'),
    (20, 2, '2024-06-25', '2024-06-26', N'Approved', N'Medical appointment', 10, '2024-06-24'),
    (24, 1, '2024-11-01', '2024-11-15', N'Approved', N'Extended vacation', 10, '2024-10-15'),
    (1, 1, '2024-12-20', '2024-12-31', N'Pending', N'Year-end break', null, null),
    (6, 1, '2024-07-22', '2024-07-26', N'Approved', N'Week off', 3, '2024-07-10'),
    (9, 3, '2024-08-01', '2024-08-01', N'Approved', N'Personal', 7, '2024-07-28'),
    (15, 1, '2024-09-10', '2024-09-14', N'Rejected', N'Too many pending', 14, '2024-09-05'),
    (17, 2, '2024-06-05', '2024-06-06', N'Approved', N'Sick day', 3, '2024-06-04'),
    (19, 1, '2024-08-20', '2024-08-25', N'Approved', N'Vacation', 7, '2024-08-10'),
    (21, 1, '2024-07-08', '2024-07-12', N'Approved', N'Family visit', 12, '2024-07-01'),
    (23, 2, '2024-06-15', '2024-06-17', N'Approved', N'Illness', 7, '2024-06-14'),
    (25, 1, '2024-10-15', '2024-10-18', N'Pending', N'Short break', null, null),
    (27, 1, '2024-08-01', '2024-08-08', N'Approved', N'Vacation', 1, '2024-07-25'),
    (28, 1, '2024-09-20', '2024-09-27', N'Pending', N'Holiday', null, null),
    (30, 3, '2024-07-05', '2024-07-05', N'Approved', N'Personal day', 7, '2024-07-03'),
    (3, 1, '2024-12-01', '2024-12-05', N'Pending', N'Conference prep', null, null),
    (7, 1, '2024-08-10', '2024-08-17', N'Approved', N'Vacation', null, '2024-08-01'),
    (10, 2, '2024-06-20', '2024-06-21', N'Approved', N'Medical', null, '2024-06-19'),
    (12, 1, '2024-11-10', '2024-11-20', N'Pending', N'Long vacation', null, null);
go

-- attendance (sample for 30 days x subset of employees)
declare @d date = '2024-06-01';
while @d <= '2024-06-20'
begin
    insert into dbo.attendance_records (employee_id, work_date, check_in, check_out, status, overtime_hours)
    select e.employee_id, @d,
        cast('09:00' as time) + cast(floor(rand(checksum(newid())) * 30) as int) * cast('00:01' as time),
        cast('17:30' as time) + cast(floor(rand(checksum(newid())) * 60) as int) * cast('00:01' as time),
        case when rand(checksum(newid())) > 0.95 then N'Late' when rand(checksum(newid())) > 0.98 then N'Remote' else N'Present' end,
        case when rand(checksum(newid())) > 0.85 then 1.5 else 0 end
    from dbo.employees e
    where e.is_deleted = 0 and e.employment_status = N'Active' and e.employee_id <= 15;

    set @d = dateadd(day, 1, @d);
end
go

-- performance reviews
insert into dbo.performance_reviews (employee_id, reviewer_id, review_date, rating, comments, goals, next_review_date, review_period)
values
    (2, 1, '2024-01-15', 4.2, N'Strong recruitment results', N'Improve onboarding process', '2024-07-15', N'H1 2024'),
    (4, 3, '2024-02-01', 4.5, N'Excellent code quality', N'Lead a microservices project', '2024-08-01', N'H1 2024'),
    (5, 3, '2024-02-01', 3.8, N'Good progress, needs mentoring', N'Complete Azure certification', '2024-08-01', N'H1 2024'),
    (8, 7, '2024-03-10', 4.0, N'Reliable and accurate', N'Automate monthly reports', '2024-09-10', N'H1 2024'),
    (11, 10, '2024-03-20', 3.5, N'Creative content, meet deadlines', N'Increase social engagement 20%', '2024-09-20', N'H1 2024'),
    (13, 12, '2024-04-05', 3.9, N'Efficient logistics coordination', N'Reduce delivery times', '2024-10-05', N'H1 2024'),
    (18, 1, '2024-04-15', 4.1, N'Proactive HR support', N'Mentor new hires', '2024-10-15', N'H1 2024'),
    (19, 7, '2024-05-01', 4.3, N'Strong analytical skills', N'Lead budget forecast', '2024-11-01', N'H1 2024'),
    (22, 3, '2024-05-15', 4.6, N'Infrastructure reliability improved', N'Implement zero-downtime deploys', '2024-11-15', N'H1 2024'),
    (27, 1, '2024-06-01', 4.0, N'Consistent HR operations', N'Digitalize employee files', '2024-12-01', N'H1 2024');
go

-- employee trainings
insert into dbo.employee_trainings (employee_id, program_id, enrollment_date, completion_date, status, score, certificate_number)
values
    (1, 1, '2024-03-01', '2024-03-15', N'Completed', 92.5, N'CERT-LE-001'),
    (3, 2, '2024-04-01', '2024-04-30', N'Completed', 88.0, N'CERT-AZ-003'),
    (4, 2, '2024-04-01', '2024-04-30', N'Completed', 95.0, N'CERT-AZ-004'),
    (5, 6, '2024-08-01', null, N'InProgress', null, null),
    (6, 3, '2024-05-10', '2024-05-12', N'Completed', 90.0, N'CERT-SM-006'),
    (7, 4, '2024-06-01', '2024-06-02', N'Completed', 85.0, N'CERT-FC-007'),
    (8, 4, '2024-06-01', '2024-06-02', N'Completed', 87.5, N'CERT-FC-008'),
    (10, 5, '2024-07-15', '2024-07-15', N'Completed', 100.0, N'CERT-DI-010'),
    (11, 8, '2024-11-01', null, N'Enrolled', null, null),
    (12, 1, '2024-03-01', '2024-03-15', N'Completed', 91.0, N'CERT-LE-012'),
    (14, 7, '2024-09-01', null, N'InProgress', null, null),
    (16, 2, '2024-04-01', null, N'Failed', 55.0, null),
    (17, 6, '2024-08-01', '2024-08-01', N'Completed', 78.0, N'CERT-CS-017'),
    (18, 5, '2024-07-15', '2024-07-15', N'Completed', 96.0, N'CERT-DI-018'),
    (22, 3, '2024-05-10', '2024-05-12', N'Completed', 93.0, N'CERT-SM-022'),
    (24, 8, '2024-11-01', null, N'Enrolled', null, null),
    (27, 8, '2024-11-01', null, N'Enrolled', null, null),
    (28, 1, '2024-03-01', '2024-03-15', N'Completed', 89.0, N'CERT-LE-028'),
    (3, 6, '2024-08-01', '2024-08-01', N'Completed', 94.0, N'CERT-CS-003'),
    (4, 3, '2024-05-10', null, N'InProgress', null, null);
go

-- app users
insert into dbo.app_users (username, password_hash, role_name, employee_id, last_login)
values
    (N'admin', N'$2a$10$placeholder_hash_admin', N'Administrator', 1, sysutcdatetime()),
    (N'manager.it', N'$2a$10$placeholder_hash_manager', N'Manager', 3, sysutcdatetime()),
    (N'manager.hr', N'$2a$10$placeholder_hash_hr', N'Manager', 1, dateadd(day, -1, sysutcdatetime())),
    (N'employee.dev', N'$2a$10$placeholder_hash_emp', N'Employee', 4, dateadd(day, -2, sysutcdatetime())),
    (N'employee.finance', N'$2a$10$placeholder_hash_fin', N'Employee', 8, dateadd(day, -3, sysutcdatetime())),
    (N'guest.viewer', N'$2a$10$placeholder_hash_guest', N'Guest', null, dateadd(day, -5, sysutcdatetime()));
go

print N'hr_management_db created successfully with test data.';
go
