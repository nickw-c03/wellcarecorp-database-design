# WellCareCorp Enterprise Database Design

**MIS 531: Enterprise Data Management, University of Arizona (Fall 2026)**. 5-person team project.

An end-to-end relational database for **WellCareCorp**, a fictional healthcare-products manufacturer operating in 40 states. The project goes from business requirements to a working **Oracle** database: an ER model, the conversion to a relational schema, 38 tables with constraints and triggers, data loading, analytical SQL, and a cloud implementation plan.

## My role
- **Built the full physical database:** wrote and ran the DDL that created all **38 tables** in the team's Oracle account, including primary and foreign keys, `CHECK` constraints, `ON DELETE CASCADE` rules, a sequence and triggers ([`schema.sql`](schema.sql))
- Wrote the data manipulation (INSERT / UPDATE / DELETE) for the `CLIENT` table
- Co-designed the client-interaction part of the ER model: clients, client sites, orders, incident reports, teams and feedback

## ER diagram

![WellCareCorp ER diagram](wellcarecorp_er_diagram.png)

The model covers employees and their subtypes (managers, client-service reps, functional staff), the branch and region hierarchy, training courses, the product catalog (groups, lines, brands, products), state-level pricing and promotions, client teams, orders, feedback and incident reports.

**Modeling techniques used:** superclass/subclass specialization (disjoint and overlapping), weak entities (`COURSE_COMPLETION`, `CLIENT_SITE`, `ORDER_DETAILS`, `PRICE`), aggregation (`REGION`), and many-to-many associative tables (`COVERS`, `SPECIALTY_OF`, `PART_OF`, `DIRECTS`, `RUNS_IN`, `ABOUT`).

## Files

| File | Contents |
|---|---|
| [`schema.sql`](schema.sql) | Oracle DDL for all 38 tables, in dependency order, plus a sequence and three triggers |
| [`queries.sql`](queries.sql) | 10 analytical business queries, each with an explanation |
| `wellcarecorp_er_diagram.png` | The full conceptual ER diagram |

## Data integrity built into the schema
- **Primary and foreign keys** on every table, with composite keys for weak entities and associative tables
- **CHECK constraints** for business rules, for example employees must be 18 or older, pay rates must be positive, a ship date can't come before its order date, and order status must be one of `Fulfilled` / `Cancelled` / `Unfulfilled`
- **Sequence + trigger** that generates feedback IDs automatically (`F00001`, `F00002`, ...)
- **Triggers** that reject future dates of birth and future feedback dates

## Analytical queries
1. Teams serving more clients than the average team
2. Duplicate client records (data-quality check)
3. Salaried employees paid above the company average
4. Employees overdue for annual training
5. Highest-cost product in each product line
6. Brands sold across more than one product line
7. Order fulfillment and rush-order activity by team
8. Fulfilled orders shipped faster than their team's average (correlated subquery)
9. Clients with above-average feedback volume
10. Feedback sentiment by product line manager

**SQL techniques:** multi-table joins, nested and correlated subqueries, CTEs (`WITH`), `GROUP BY` / `HAVING`, `CASE` inside aggregates, and date arithmetic.

## Implementation plan (summary)
The report proposes running the database on **Amazon RDS for Oracle** (Multi-AZ, us-east-1) with separate test and production environments. The rollout takes about 30 weeks and 3,480 person-hours, with an estimated cost of about $453K plus about $75.5K per year to operate.

## Tech
Oracle SQL · PL/SQL (triggers, sequences) · ER modeling (Visio) · normalization · AWS RDS planning
